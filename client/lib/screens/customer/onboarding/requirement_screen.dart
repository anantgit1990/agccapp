import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/case.dart';
import '../../../state/auth_state.dart';
import '../../../state/customer_draft.dart';
import '../../../theme.dart';
import '../../../widgets/common.dart';
import '../../../widgets/requirement_selector.dart';
import 'business_details_screen.dart';
import 'flow.dart';
import 'requirement_flow.dart';
import 'registration_screen.dart';
import '../../../widgets/responsive.dart';

/// Customer screen 3: "What are you looking for?"
class RequirementScreen extends StatefulWidget {
  const RequirementScreen({super.key, required this.steps});

  final FlowSteps steps;

  @override
  State<RequirementScreen> createState() => _RequirementScreenState();
}

class _RequirementScreenState extends State<RequirementScreen> {
  String? _selected;
  bool _busy = false;

  Future<void> _continue() async {
    final requirement = _selected!;
    if (context.read<AuthState>().user == null) {
      context.read<CustomerDraft>().requirement = requirement;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              RegistrationScreen(requirement: requirement, steps: widget.steps),
        ),
      );
      return;
    }
    // Signed in already: business applicants confirm business details, others go to funding.
    setState(() => _busy = true);
    try {
      final profile = CustomerProfile.fromJson(
        await context.read<ApiClient>().get('/api/customer/profile'),
      );
      if (!mounted) return;
      final steps = widget.steps.forApplicant(isBusiness: profile.isBusiness);
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => profile.isBusiness
              ? BusinessDetailsScreen(
                  requirement: requirement,
                  steps: steps,
                  profile: profile,
                )
              : requirementDetail(
                  requirement: requirement,
                  steps: steps,
                  businessType: profile.businessType,
                  onSubmit: customerRequirementSubmit(steps),
                  submitLabel: customerSubmitLabel(
                    AppLocalizations.of(context),
                    requirement,
                  ),
                ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: PageWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      Text(
                        l.lookingForTitle,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.lookingForSubtitle,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 16),
                      RequirementSelector(
                        selected: _selected,
                        onChanged: (v) => setState(() => _selected = v),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: BusyButton(
                    label: l.continueLabel,
                    busy: _busy,
                    onPressed: _selected == null ? null : _continue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/requirement_selector.dart';
import '../customer/cibil_score_screen.dart';
import '../customer/lead_checks.dart';
import '../customer/onboarding/requirement_flow.dart';
import 'onboarding/validators.dart';

/// Lead intake: who the customer is and what they are looking for. After "Continue" it
/// opens the same requirement-detail flow the customer sees (branded product screen or
/// generic finance screen), which submits the lead. Once submitted, this screen is replaced
/// by the lead's CIBIL check and then its bank balance check (each skippable), so going back
/// never returns to a form that would submit the lead twice. The caller gets true at once.
///
/// Used by an approved agent (`/api/agent/leads`) and by staff (`/api/team/leads`).
class AgentLeadScreen extends StatefulWidget {
  const AgentLeadScreen({
    super.key,
    this.endpoint = '/api/agent/leads',
    this.checks = LeadChecks.agent,
    this.title,
  });

  /// API path the lead is posted to.
  final String endpoint;

  /// The new lead's CIBIL / bank balance checks endpoint, offered right after submitting.
  final LeadChecks Function(String caseId) checks;

  /// App-bar title; defaults to "Submit a new lead" when null.
  final String? title;

  @override
  State<AgentLeadScreen> createState() => _AgentLeadScreenState();
}

class _AgentLeadScreenState extends State<AgentLeadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  String? _requirement;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _continue() async {
    final l = AppLocalizations.of(context);
    final formOk = _formKey.currentState!.validate();
    if (_requirement == null) {
      setState(() => _error = l.selectOption);
      return;
    }
    if (!formOk) return;
    final caseId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => requirementDetail(
          requirement: _requirement!,
          submitLabel: l.submitLead,
          consentNote: l.leadConsentNote,
          onSubmit: leadRequirementSubmit(
            endpoint: widget.endpoint,
            customerName: _name.text.trim(),
            customerPhone: _phone.text,
            city: _city.text.trim(),
          ),
        ),
      ),
    );
    if (caseId == null || !mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => CibilScoreScreen(
          lead: widget.checks(caseId),
          continueToBankBalance: true,
        ),
      ),
      result: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? l.submitNewLead)),
      body: SafeArea(
        child: PageWidth(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(labelText: l.customerFullName),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? l.requiredField : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phone,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    decoration: InputDecoration(
                      labelText: l.customerMobile,
                      prefixText: '+91  ',
                      helperText: l.customerCanTrack,
                    ),
                    validator: (v) =>
                        isValidMobile(v ?? '') ? null : l.mobileNumberError,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _city,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(labelText: l.cityLabel),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l.clientLookingForTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.navyDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  RequirementSelector(
                    selected: _requirement,
                    onChanged: (v) => setState(() {
                      _requirement = v;
                      _error = null;
                    }),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  BusyButton(
                    label: '${l.continueLabel}  →',
                    busy: false,
                    onPressed: _continue,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

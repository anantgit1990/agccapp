import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/labels.dart';
import '../../../models/case.dart';
import '../../../theme.dart';
import '../../../utils/format.dart';
import '../../../widgets/common.dart';
import 'flow.dart';
import 'requirement_flow.dart';
import '../../../widgets/responsive.dart';

const industries = [
  'manufacturing',
  'trading',
  'retail',
  'services',
  'it_software',
  'healthcare',
  'education',
  'construction',
  'hospitality',
  'logistics',
  'agriculture',
  'textiles',
  'food_processing',
  'other',
];
const businessTypes = [
  'proprietorship',
  'partnership',
  'llp',
  'private_limited',
  'public_limited',
  'other',
];

/// Customer screen 5: "Tell us about your business".
class BusinessDetailsScreen extends StatefulWidget {
  const BusinessDetailsScreen({
    super.key,
    required this.requirement,
    required this.steps,
    this.profile,
  });

  final String requirement;
  final FlowSteps steps;
  final CustomerProfile? profile;

  @override
  State<BusinessDetailsScreen> createState() => _BusinessDetailsScreenState();
}

class _BusinessDetailsScreenState extends State<BusinessDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.profile?.businessName ?? '',
  );
  late final _year = TextEditingController(
    text: widget.profile?.yearEstablished?.toString() ?? '',
  );
  late final _turnover = TextEditingController(
    text: widget.profile?.annualTurnover == null
        ? ''
        : groupedAmount(widget.profile!.annualTurnover!),
  );
  late String? _type = widget.profile?.businessType;
  late String? _industry = industries.contains(widget.profile?.industry)
      ? widget.profile?.industry
      : null;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    _turnover.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<ApiClient>().put('/api/customer/profile', {
        'business_name': _name.text.trim(),
        'business_type': _type,
        'industry': _industry,
        'year_established': int.parse(_year.text),
        'annual_turnover': parseAmount(_turnover.text),
      });
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => requirementDetail(
            requirement: widget.requirement,
            steps: widget.steps,
            businessType: _type,
            onSubmit: customerRequirementSubmit(widget.steps),
            submitLabel: customerSubmitLabel(
              AppLocalizations.of(context),
              widget.requirement,
            ),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final thisYear = DateTime.now().year;

    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: PageWidth(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    widget.steps.header(context, 'business'),
                    const SizedBox(height: 18),
                    Text(
                      l.businessDetailsTitle,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.businessDetailsSubtitle,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(labelText: l.businessName),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? l.requiredField : null,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _type,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l.businessTypeLabel,
                      ),
                      items: [
                        for (final t in businessTypes)
                          DropdownMenuItem(
                            value: t,
                            child: Text(l.businessType(t)),
                          ),
                      ],
                      onChanged: (v) => _type = v,
                      validator: (v) => v == null ? l.selectOption : null,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _industry,
                      isExpanded: true,
                      menuMaxHeight: 400,
                      decoration: InputDecoration(labelText: l.industry),
                      items: [
                        for (final i in industries)
                          DropdownMenuItem(
                            value: i,
                            child: Text(l.industryName(i)),
                          ),
                      ],
                      onChanged: (v) => _industry = v,
                      validator: (v) => v == null ? l.selectOption : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _year,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: InputDecoration(
                        labelText: l.yearEstablished,
                        hintText: 'e.g. 2015',
                      ),
                      validator: (v) {
                        final y = int.tryParse(v ?? '');
                        return y != null && y >= 1900 && y <= thisYear
                            ? null
                            : l.yearInvalid(thisYear);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _turnover,
                      keyboardType: TextInputType.number,
                      inputFormatters: [IndianAmountFormatter()],
                      decoration: InputDecoration(
                        labelText: l.annualTurnover,
                        prefixText: '₹ ',
                        hintText: '10,00,000',
                      ),
                      validator: (v) => (parseAmount(v ?? '') ?? 0) > 0
                          ? null
                          : l.requiredField,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    BusyButton(label: l.next, busy: _busy, onPressed: _next),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

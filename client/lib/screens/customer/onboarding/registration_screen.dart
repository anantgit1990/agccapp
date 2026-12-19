import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/labels.dart';
import '../../../state/auth_state.dart';
import '../../../state/customer_draft.dart';
import '../../../theme.dart';
import '../../../widgets/common.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/otp_sheet.dart';
import '../../agent/onboarding/validators.dart';
import 'flow.dart';

const indianCities = [
  'Ahmedabad',
  'Bengaluru',
  'Bhopal',
  'Bhubaneswar',
  'Chandigarh',
  'Chennai',
  'Coimbatore',
  'Delhi',
  'Guwahati',
  'Gurugram',
  'Hyderabad',
  'Indore',
  'Jaipur',
  'Kanpur',
  'Kochi',
  'Kolkata',
  'Lucknow',
  'Ludhiana',
  'Madurai',
  'Mumbai',
  'Mysuru',
  'Nagpur',
  'Nashik',
  'Noida',
  'Patna',
  'Pune',
  'Raipur',
  'Rajkot',
  'Ranchi',
  'Surat',
  'Thane',
  'Thiruvananthapuram',
  'Vadodara',
  'Varanasi',
  'Vijayawada',
  'Visakhapatnam',
];

/// Customer screen 4: "Create your account" (step 1). "Next" verifies the mobile number by OTP;
/// signing in then hands over to the customer home, which continues the flow from the draft.
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({
    super.key,
    required this.requirement,
    required this.steps,
  });

  final String requirement;
  final FlowSteps steps;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _city = TextEditingController();
  final _cityFocus = FocusNode();
  String? _applicantType;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _city]) {
      c.dispose();
    }
    _cityFocus.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthState>();
    final draft = context.read<CustomerDraft>()
      ..requirement = widget.requirement
      ..fullName = _name.text.trim()
      ..email = _email.text.trim()
      ..city = _city.text.trim()
      ..applicantType = _applicantType;
    final phone = _phone.text;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.requestOtp(phone, 'customer');
      if (!mounted) return;
      await showOtpSheet<void>(
        context,
        destination: '+91 $phone',
        onVerify: (code) =>
            auth.verifyOtp(phone, 'customer', code, fullName: draft.fullName),
        onResend: () => auth.requestOtp(phone, 'customer'),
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
    const types = ['individual', 'business', 'professional', 'company'];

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
                    widget.steps.header(context, 'registration'),
                    const SizedBox(height: 18),
                    Text(
                      l.createAccountTitle,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: InputDecoration(labelText: l.fullName),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? l.requiredField : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phone,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [
                        AutofillHints.telephoneNumberNational,
                      ],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: InputDecoration(
                        labelText: l.mobileNumberLabel,
                        prefixText: '+91  ',
                      ),
                      validator: (v) =>
                          isValidMobile(v ?? '') ? null : l.mobileNumberError,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(labelText: l.emailLabel),
                      validator: (v) =>
                          isValidEmail(v ?? '') ? null : l.emailInvalid,
                    ),
                    const SizedBox(height: 14),
                    RawAutocomplete<String>(
                      textEditingController: _city,
                      focusNode: _cityFocus,
                      optionsBuilder: (value) {
                        final q = value.text.trim().toLowerCase();
                        return q.isEmpty
                            ? const []
                            : indianCities.where(
                                (c) => c.toLowerCase().startsWith(q),
                              );
                      },
                      fieldViewBuilder:
                          (context, controller, focus, onSubmit) =>
                              TextFormField(
                                controller: controller,
                                focusNode: focus,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: l.cityLabel,
                                  suffixIcon: const Icon(Icons.location_city),
                                ),
                                validator: (v) => (v ?? '').trim().isEmpty
                                    ? l.requiredField
                                    : null,
                              ),
                      optionsViewBuilder: (context, onSelected, options) =>
                          Align(
                            alignment: Alignment.topLeft,
                            child: Material(
                              elevation: 4,
                              borderRadius: BorderRadius.circular(12),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 240,
                                  maxWidth: 400,
                                ),
                                child: ListView(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  children: [
                                    for (final c in options)
                                      ListTile(
                                        title: Text(c),
                                        onTap: () => onSelected(c),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l.applicantTypeLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    FormField<String>(
                      validator: (_) =>
                          _applicantType == null ? l.selectOption : null,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ResponsiveGrid(
                            minTileWidth: 140,
                            maxColumns: 3,
                            children: [
                              for (final t in types)
                                _ChoiceTile(
                                  label: l.applicantType(t),
                                  selected: _applicantType == t,
                                  onTap: () {
                                    setState(() => _applicantType = t);
                                    field.didChange(t);
                                  },
                                ),
                            ],
                          ),
                          if (field.hasError)
                            Padding(
                              padding: const EdgeInsets.only(top: 6, left: 4),
                              child: Text(
                                field.errorText!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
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
                    const SizedBox(height: 8),
                    Text(
                      l.otpWillBeSent,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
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

/// Selectable option card used for applicant type.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? AppColors.goldLight : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.gold : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          // A comfortable touch target that still grows with larger text.
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const SizedBox(width: 10),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 20,
                  color: selected ? AppColors.navy : AppColors.muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/kyc.dart';
import '../../../utils/format.dart';
import 'onboarding_form.dart';
import 'selfie_capture.dart';
import 'validators.dart';

// ---- building blocks ----

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.number,
    required this.title,
    required this.children,
  });

  final int number;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: scheme.primaryContainer,
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (final child in children) ...[
              child,
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
    this.maxLines = 1,
  });

  final String label;
  final String value;
  final int maxLines;

  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: value,
    readOnly: true,
    maxLines: maxLines,
    minLines: 1,
    decoration: InputDecoration(
      labelText: label,
      fillColor: const Color(0xFFF1EFF5),
      suffixIcon: const Icon(Icons.lock_outline, size: 18),
    ),
  );
}

/// Letters and digits only, upper-cased, with a maximum length. For PAN, IFSC, GSTIN, referral.
class UpperAlnumFormatter extends TextInputFormatter {
  UpperAlnumFormatter(this.maxLength, {this.allowDash = false});

  final int maxLength;
  final bool allowDash;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text.toUpperCase().replaceAll(
      RegExp(allowDash ? r'[^A-Z0-9-]' : r'[^A-Z0-9]'),
      '',
    );
    if (text.length > maxLength) text = text.substring(0, maxLength);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

Widget _dropdown({
  required OnboardingForm form,
  required String fieldKey,
  required String label,
  required String? value,
  required List<(String, String)> options,
  required ValueChanged<String?> onChanged,
  required String errorText,
}) => DropdownButtonFormField<String>(
  initialValue: value,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [
    for (final (v, label) in options)
      DropdownMenuItem(value: v, child: Text(label)),
  ],
  onChanged: (v) {
    form.serverErrors.remove(fieldKey);
    onChanged(v);
  },
  validator: form.validator(fieldKey, (v) => v == null ? errorText : null),
);

// ---- Section 1: details as per Aadhaar ----

class AadhaarDetailsSection extends StatelessWidget {
  const AadhaarDetailsSection({super.key, required this.form});

  final OnboardingForm form;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final kyc = form.kyc;
    String? requiredText(String? v) =>
        (v ?? '').trim().isEmpty ? l.requiredField : null;

    return ListenableBuilder(
      listenable: form,
      builder: (context, _) => SectionCard(
        number: 1,
        title: l.sectionAadhaar,
        children: [
          _ReadOnlyField(label: l.nameLabel, value: kyc.name),
          _ReadOnlyField(label: l.dobLabel, value: formatDob(kyc.dateOfBirth)),
          _ReadOnlyField(
            label: l.addressLabel,
            value: kyc.address,
            maxLines: 3,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l.commSameAsAadhaar,
              style: const TextStyle(fontSize: 14.5),
            ),
            value: form.commSameAsAadhaar,
            onChanged: (v) => form.commSameAsAadhaar = v,
          ),
          if (!form.commSameAsAadhaar) ...[
            TextFormField(
              controller: form.line1,
              onChanged: (_) => form.serverErrors.remove('comm_address.line1'),
              decoration: InputDecoration(labelText: l.addressLine1),
              validator: form.validator('comm_address.line1', requiredText),
            ),
            TextFormField(
              controller: form.line2,
              onChanged: (_) => form.serverErrors.remove('comm_address.line2'),
              decoration: InputDecoration(labelText: l.addressLine2),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: form.city,
                    onChanged: (_) =>
                        form.serverErrors.remove('comm_address.city'),
                    decoration: InputDecoration(labelText: l.cityLabel),
                    validator: form.validator(
                      'comm_address.city',
                      requiredText,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: form.pincode,
                    onChanged: (_) =>
                        form.serverErrors.remove('comm_address.pincode'),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: InputDecoration(labelText: l.pincodeLabel),
                    validator: form.validator(
                      'comm_address.pincode',
                      (v) => isValidPincode(v ?? '') ? null : l.pincodeInvalid,
                    ),
                  ),
                ),
              ],
            ),
            TextFormField(
              controller: form.state,
              onChanged: (_) => form.serverErrors.remove('comm_address.state'),
              decoration: InputDecoration(labelText: l.stateLabel),
              validator: form.validator('comm_address.state', requiredText),
            ),
          ],
        ],
      ),
    );
  }
}

// ---- Section 2: professional details ----

class ProfessionalSection extends StatelessWidget {
  const ProfessionalSection({super.key, required this.form});

  final OnboardingForm form;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SectionCard(
      number: 2,
      title: l.sectionProfessional,
      children: [
        TextFormField(
          controller: form.email,
          onChanged: (_) => form.serverErrors.remove('email'),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(labelText: l.emailLabel),
          validator: form.validator(
            'email',
            (v) => isValidEmail(v ?? '') ? null : l.emailInvalid,
          ),
        ),
        _dropdown(
          form: form,
          fieldKey: 'nature_of_business',
          label: l.natureOfBusiness,
          value: form.natureOfBusiness,
          options: natureOfBusinessOptions(l),
          onChanged: (v) => form.natureOfBusiness = v,
          errorText: l.selectOption,
        ),
      ],
    );
  }
}

// ---- Section 3: PAN ----

class PanSection extends StatelessWidget {
  const PanSection({super.key, required this.form});

  final OnboardingForm form;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SectionCard(
      number: 3,
      title: l.sectionPan,
      children: [
        TextFormField(
          controller: form.pan,
          onChanged: (_) => form.serverErrors.remove('pan'),
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [UpperAlnumFormatter(10)],
          style: const TextStyle(letterSpacing: 1.2),
          decoration: InputDecoration(
            labelText: l.panNumber,
            hintText: 'ABCDE1234F',
          ),
          validator: form.validator(
            'pan',
            (v) => isValidPan(v ?? '') ? null : l.panInvalid,
          ),
        ),
        TextFormField(
          controller: form.panName,
          onChanged: (_) => form.serverErrors.remove('pan_name'),
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: l.panName,
            helperText: l.panNameHelper,
          ),
          validator: form.validator(
            'pan_name',
            (v) => (v ?? '').trim().isEmpty ? l.requiredField : null,
          ),
        ),
      ],
    );
  }
}

// ---- Section 4: entity and GST ----

class EntitySection extends StatelessWidget {
  const EntitySection({super.key, required this.form});

  final OnboardingForm form;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) => SectionCard(
        number: 4,
        title: l.sectionEntity,
        children: [
          _dropdown(
            form: form,
            fieldKey: 'entity_type',
            label: l.entityType,
            value: form.entityType,
            options: entityTypeOptions(l),
            onChanged: (v) => form.entityType = v,
            errorText: l.selectOption,
          ),
          if (form.needsEntityName)
            TextFormField(
              controller: form.entityName,
              onChanged: (_) => form.serverErrors.remove('entity_name'),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.entityName),
              validator: form.validator(
                'entity_name',
                (v) => (v ?? '').trim().isEmpty ? l.requiredField : null,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  l.gstRegistered,
                  style: const TextStyle(fontSize: 14.5),
                ),
              ),
              Text(
                form.gstRegistered ? l.yes : l.no,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 8),
              Switch(
                value: form.gstRegistered,
                onChanged: (v) => form.gstRegistered = v,
              ),
            ],
          ),
          if (form.gstRegistered)
            TextFormField(
              controller: form.gstin,
              onChanged: (_) => form.serverErrors.remove('gstin'),
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [UpperAlnumFormatter(15)],
              style: const TextStyle(letterSpacing: 1.2),
              decoration: InputDecoration(
                labelText: l.gstNumber,
                hintText: '27ABCDE1234F1Z5',
              ),
              validator: form.validator(
                'gstin',
                (v) => isValidGstin(v ?? '') ? null : l.gstInvalid,
              ),
            ),
        ],
      ),
    );
  }
}

// ---- Section 5: bank details ----

class BankSection extends StatefulWidget {
  const BankSection({super.key, required this.form});

  final OnboardingForm form;

  @override
  State<BankSection> createState() => _BankSectionState();
}

class _BankSectionState extends State<BankSection> {
  final _banks = [...commonBanks];
  bool _looking = false;
  String? _lookupError;
  String _lastLookedUp = '';
  bool _obscureAccount = true;

  OnboardingForm get form => widget.form;

  @override
  void initState() {
    super.initState();
    form.ifsc.addListener(_onIfscChanged);
  }

  @override
  void dispose() {
    form.ifsc.removeListener(_onIfscChanged);
    super.dispose();
  }

  void _onIfscChanged() {
    final code = form.ifsc.text;
    if (code == _lastLookedUp) return;
    if (form.ifscDetails != null || _lookupError != null) {
      setState(() {
        form.ifscDetails = null;
        _lookupError = null;
      });
    }
    if (isValidIfsc(code)) _lookup();
  }

  Future<void> _lookup() async {
    final code = form.ifsc.text;
    if (!isValidIfsc(code) || _looking) return;
    setState(() {
      _looking = true;
      _lookupError = null;
      _lastLookedUp = code;
    });
    try {
      final d = IfscDetails.fromJson(
        await context.read<ApiClient>().get('/api/ifsc/$code'),
      );
      if (!mounted || form.ifsc.text != code) return;
      setState(() {
        form.ifscDetails = d;
        if (d.bank.isNotEmpty) {
          if (!_banks.contains(d.bank)) _banks.insert(0, d.bank);
          form.bankName = d.bank;
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _lookupError = e.message);
    } finally {
      if (mounted) setState(() => _looking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final d = form.ifscDetails;

    return SectionCard(
      number: 5,
      title: l.sectionBank,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3D6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline,
                size: 18,
                color: Color(0xFF8A5A00),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.bankOwnNote,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF5C3D00),
                  ),
                ),
              ),
            ],
          ),
        ),
        TextFormField(
          controller: form.account,
          onChanged: (_) => form.serverErrors.remove('bank_account'),
          obscureText: _obscureAccount,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(18),
          ],
          decoration: InputDecoration(
            labelText: l.accountNumber,
            suffixIcon: IconButton(
              icon: Icon(
                _obscureAccount ? Icons.visibility : Icons.visibility_off,
              ),
              onPressed: () =>
                  setState(() => _obscureAccount = !_obscureAccount),
            ),
          ),
          validator: form.validator(
            'bank_account',
            (v) => isValidAccount(v ?? '') ? null : l.accountInvalid,
          ),
        ),
        TextFormField(
          controller: form.accountConfirm,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(18),
          ],
          // Block paste so the number is genuinely typed twice.
          enableInteractiveSelection: false,
          decoration: InputDecoration(labelText: l.reAccountNumber),
          validator: (v) => v == form.account.text && (v ?? '').isNotEmpty
              ? null
              : l.accountMismatch,
        ),
        TextFormField(
          controller: form.ifsc,
          onChanged: (_) => form.serverErrors.remove('ifsc'),
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [UpperAlnumFormatter(11)],
          style: const TextStyle(letterSpacing: 1.2),
          decoration: InputDecoration(
            labelText: l.ifscLabel,
            hintText: 'HDFC0001234',
            helperText: d != null
                ? [d.branch, d.city].where((s) => s.isNotEmpty).join(', ')
                : _lookupError ?? l.ifscHelper,
            helperStyle: TextStyle(
              color: d != null
                  ? const Color(0xFF1E7B45)
                  : (_lookupError != null ? scheme.error : null),
            ),
            suffixIcon: _looking
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : d != null
                ? const Icon(Icons.verified, color: Color(0xFF1E7B45))
                : IconButton(
                    tooltip: l.verify,
                    icon: const Icon(Icons.search),
                    onPressed: _lookup,
                  ),
          ),
          validator: form.validator(
            'ifsc',
            (v) => isValidIfsc(v ?? '') ? null : l.ifscInvalid,
          ),
        ),
        DropdownButtonFormField<String>(
          // Rebuilt when the lookup picks a bank, so the field shows it.
          key: ValueKey(form.bankName),
          initialValue: form.bankName,
          isExpanded: true,
          menuMaxHeight: 400,
          decoration: InputDecoration(labelText: l.bankName),
          items: [
            for (final b in _banks) DropdownMenuItem(value: b, child: Text(b)),
          ],
          onChanged: (v) {
            form.serverErrors.remove('bank_name');
            form.bankName = v;
          },
          validator: form.validator(
            'bank_name',
            (v) => v == null ? l.selectOption : null,
          ),
        ),
      ],
    );
  }
}

// ---- Section 6: sourcing products and verification ----

class SourcingSection extends StatefulWidget {
  const SourcingSection({super.key, required this.form});

  final OnboardingForm form;

  @override
  State<SourcingSection> createState() => _SourcingSectionState();
}

class _SourcingSectionState extends State<SourcingSection> {
  late final _tncTap = TapGestureRecognizer()..onTap = _showTerms;

  @override
  void dispose() {
    _tncTap.dispose();
    super.dispose();
  }

  void _showTerms() {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              l.tncTitle,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(l.tncBody, style: const TextStyle(height: 1.45)),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.okGotIt),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final form = widget.form;
    final scheme = Theme.of(context).colorScheme;

    return SectionCard(
      number: 6,
      title: l.sectionSourcing,
      children: [
        _dropdown(
          form: form,
          fieldKey: 'primary_product',
          label: l.primaryProduct,
          value: form.primaryProduct,
          options: sourcingProductOptions(l),
          onChanged: (v) => form.primaryProduct = v,
          errorText: l.selectOption,
        ),
        TextFormField(
          controller: form.referral,
          onChanged: (_) => form.serverErrors.remove('referral_code'),
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [UpperAlnumFormatter(20, allowDash: true)],
          decoration: InputDecoration(labelText: l.referralCode),
          validator: form.validator(
            'referral_code',
            (v) => (v ?? '').isEmpty || isValidReferral(v!)
                ? null
                : l.referralInvalid,
          ),
        ),
        SelfieFormField(
          initialValue: form.selfie,
          onSaved: (bytes) => form.selfie = bytes,
          onChanged: (bytes) => form.selfie = bytes,
          validator: (bytes) => bytes == null ? l.selfieRequired : null,
        ),
        FormField<bool>(
          initialValue: form.tncAccepted,
          validator: (v) => v == true ? null : l.tncRequired,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: field.value ?? false,
                    onChanged: (v) {
                      field.didChange(v);
                      form.tncAccepted = v ?? false;
                    },
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text.rich(
                        TextSpan(
                          text: l.tncPrefix,
                          children: [
                            TextSpan(
                              text: l.tncLink,
                              style: TextStyle(
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                              recognizer: _tncTap,
                            ),
                            TextSpan(text: l.tncSuffix),
                          ],
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
              if (field.hasError)
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    field.errorText!,
                    style: TextStyle(color: scheme.error, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

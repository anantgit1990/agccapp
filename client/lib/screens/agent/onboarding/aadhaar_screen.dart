import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/kyc.dart';
import '../../../widgets/otp_sheet.dart';
import 'details_screen.dart';
import 'validators.dart';
import '../../../widgets/responsive.dart';

/// Screen 4: Aadhaar / VID entry with consent, then Aadhaar OTP, then the details form.
class AadhaarScreen extends StatefulWidget {
  const AadhaarScreen({super.key});

  @override
  State<AadhaarScreen> createState() => _AadhaarScreenState();
}

class _AadhaarScreenState extends State<AadhaarScreen> {
  final _number = TextEditingController();
  late final _consentTap = TapGestureRecognizer()..onTap = _showConsent;
  bool _consent = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _number.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _number.dispose();
    _consentTap.dispose();
    super.dispose();
  }

  bool get _valid => isValidAadhaarOrVid(_number.text);

  Future<Map<String, dynamic>> _requestOtp() async =>
      await context.read<ApiClient>().post('/api/agent/kyc/aadhaar/otp', {
        'aadhaar_or_vid': digitsOnly(_number.text),
        'consent': _consent,
      }) as Map<String, dynamic>;

  Future<void> _verify() async {
    final l = AppLocalizations.of(context);
    final api = context.read<ApiClient>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      var otp = await _requestOtp();
      if (!mounted) return;
      final kyc = await showOtpSheet<KycDetails>(
        context,
        destination: l.aadhaarLinkedMobile(otp['masked_mobile']),
        note: otp['provider'] == 'sandbox' ? l.sandboxNotice : null,
        onResend: () async => otp = await _requestOtp(),
        onVerify: (code) async => KycDetails.fromJson(
          await api.post('/api/agent/kyc/aadhaar/verify', {
            'session_id': otp['session_id'],
            'otp': code,
          }),
        ),
      );
      if (kyc != null && mounted) {
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => DetailsScreen(kyc: kyc)));
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showConsent() {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Text(
                l.aadhaarConsentTitle,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(l.aadhaarConsentBody, style: const TextStyle(height: 1.45)),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.okGotIt),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final digits = digitsOnly(_number.text);
    final showInvalid = (digits.length == 12 || digits.length == 16) && !_valid;

    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(title: Text(l.empanelmentTitle)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Icon(
                    Icons.fingerprint_rounded,
                    size: 56,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.aadhaarIntro,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _number,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    inputFormatters: [GroupedDigitsFormatter(maxDigits: 16)],
                    style: const TextStyle(fontSize: 18, letterSpacing: 1.5),
                    decoration: InputDecoration(
                      labelText: l.aadhaarLabel,
                      helperText: l.aadhaarHelper,
                      errorText: showInvalid ? l.aadhaarInvalid : null,
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              text: '${l.aadhaarConsent}. ',
                              children: [
                                TextSpan(
                                  text: l.viewConsent,
                                  style: TextStyle(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: _consentTap,
                                ),
                              ],
                            ),
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                        Switch(
                          value: _consent,
                          onChanged: _busy
                              ? null
                              : (v) => setState(() => _consent = v),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!, style: TextStyle(color: scheme.error)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _consent && _valid && !_busy ? _verify : null,
                    child: _busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l.verify),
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

/// Keeps digits only and shows them in groups of four: "1234 5678 9012".
class GroupedDigitsFormatter extends TextInputFormatter {
  GroupedDigitsFormatter({required this.maxDigits});

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = digitsOnly(newValue.text);
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

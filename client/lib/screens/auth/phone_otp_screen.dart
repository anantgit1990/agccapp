import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../state/auth_state.dart';
import '../../theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/otp_sheet.dart';
import '../agent/language_sheet.dart';
import '../agent/onboarding/validators.dart';
import '../../widgets/responsive.dart';

/// Mobile number, then the OTP sheet. Signing in swaps the app to that module's home.
/// Used for customer login and agent sign-up.
class PhoneOtpScreen extends StatefulWidget {
  const PhoneOtpScreen({
    super.key,
    required this.role,
    required this.title,
    required this.subtitle,
  });

  final String role; // customer | agent
  final String title;
  final String subtitle;

  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  final _phone = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phone.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final auth = context.read<AuthState>();
    final phone = _phone.text;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.requestOtp(phone, widget.role);
      if (!mounted) return;
      await showOtpSheet<void>(
        context,
        destination: '+91 $phone',
        onVerify: (code) => auth.verifyOtp(phone, widget.role, code),
        onResend: () => auth.requestOtp(phone, widget.role),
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
    final valid = isValidMobile(_phone.text);

    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(
          actions: [
            LanguageButton(
              label: l.changeLanguage,
              onPressed: () => showLanguageSheet(context),
            ),
          ],
        ),
        body: SafeArea(
          child: PageWidth(
            maxWidth: 480,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                const Center(child: AgLogo(size: 44, light: false)),
                const SizedBox(height: 22),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _phone,
                  enabled: !_busy,
                  autofocus: true,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumberNational],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: InputDecoration(
                    labelText: l.mobileNumberLabel,
                    prefixText: '+91  ',
                    errorText: _phone.text.length == 10 && !valid
                        ? l.mobileNumberError
                        : _error,
                  ),
                  onSubmitted: (_) => valid && !_busy ? _next() : null,
                ),
                const SizedBox(height: 24),
                BusyButton(
                  label: l.next,
                  busy: _busy,
                  onPressed: valid ? _next : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../auth/phone_otp_screen.dart';

/// Screen 3 of agent onboarding: "Join the community", mobile number and OTP.
class AgentJoinScreen extends StatelessWidget {
  const AgentJoinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PhoneOtpScreen(
      role: 'agent',
      title: l.joinTitle,
      subtitle: l.joinSubtitle,
    );
  }
}

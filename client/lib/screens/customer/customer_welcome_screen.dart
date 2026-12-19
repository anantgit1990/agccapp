import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/responsive.dart';
import '../auth/phone_otp_screen.dart';
import 'onboarding/flow.dart';
import 'onboarding/requirement_screen.dart';

/// Customer screen 2: "Financial Solutions. Smarter. Simpler. Connected." with Get Started / Login.
/// Stacked on phones; brand on the left and actions on the right on wide or landscape screens.
class CustomerWelcomeScreen extends StatelessWidget {
  const CustomerWelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final sideBySide =
        size.width >= Breakpoints.expanded ||
        (size.width > size.height && size.width >= 640);
    final headlineSize = context.isCompact ? 28.0 : 34.0;

    final brand = Column(
      crossAxisAlignment: sideBySide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(child: AgLogo(size: size.height < 500 ? 48 : 64)),
        const SizedBox(height: 32),
        Text(
          l.welcomeHeadline,
          style: TextStyle(
            color: Colors.white,
            fontSize: headlineSize,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l.welcomeBody,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ],
    );

    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton(
          style: goldButtonStyle,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  const RequirementScreen(steps: FlowSteps.newCustomer),
            ),
          ),
          child: Text(l.getStarted),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white54),
            minimumSize: const Size.fromHeight(50),
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PhoneOtpScreen(
                role: 'customer',
                title: l.customerLoginTitle,
                subtitle: l.customerLoginSubtitle,
              ),
            ),
          ),
          child: Text(l.login),
        ),
        const SizedBox(height: 22),
        Text(
          l.trustLine,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white54, fontSize: 12.5),
        ),
      ],
    );

    return Scaffold(
      body: NavyBackground(
        child: SafeArea(
          child: Stack(
            children: [
              FillScroll(
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: sideBySide ? 1000 : 480,
                    ),
                    child: sideBySide
                        ? Row(
                            children: [
                              Expanded(flex: 5, child: brand),
                              const SizedBox(width: 48),
                              Expanded(flex: 4, child: actions),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Spacer(flex: 2),
                              brand,
                              const Spacer(flex: 3),
                              const SizedBox(height: 32),
                              actions,
                            ],
                          ),
                  ),
                ),
              ),
              Positioned(
                left: 4,
                top: 4,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  color: Colors.white,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

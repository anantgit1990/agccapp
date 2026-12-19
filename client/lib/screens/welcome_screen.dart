import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/responsive.dart';
import 'agent/agent_join_screen.dart';
import 'agent/language_sheet.dart';
import 'customer/customer_welcome_screen.dart';
import 'team/team_login_screen.dart';

/// First screen: "Welcome to AG Capital Connect — Onboard as" Customer / Agent / Staff.
/// Every module starts with the language picker.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _open(BuildContext context, Widget screen) async {
    if (await showLanguageSheet(context) && context.mounted) {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => screen));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            // One column on phones; the three cards side by side on wide screens.
            constraints: BoxConstraints(
              maxWidth: context.screenWidth >= 760 ? 1100 : 480,
            ),
            child: CenteredScroll(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AgLogo(size: 46, light: false)),
                  const SizedBox(height: 18),
                  Text(
                    l.welcomeTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.onboardAs,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 20),
                  ResponsiveGrid(
                    minTileWidth: 280,
                    maxColumns: 3,
                    spacing: 14,
                    children: [
                      RoleCard(
                        title: l.roleCustomer,
                        subtitle: l.roleCustomerSubtitle,
                        gradient: const [AppColors.navyLight, AppColors.navy],
                        artIcons: const [
                          Icons.payments_outlined,
                          Icons.groups_rounded,
                          Icons.trending_up,
                        ],
                        backgroundIcons: const [
                          Icons.home_outlined,
                          Icons.directions_car_outlined,
                          Icons.storefront_outlined,
                          Icons.account_balance_outlined,
                        ],
                        onTap: () =>
                            _open(context, const CustomerWelcomeScreen()),
                      ),
                      RoleCard(
                        title: l.roleAgent,
                        subtitle: l.roleAgentSubtitle,
                        gradient: const [Color(0xFF2B4C7E), Color(0xFF14325C)],
                        artIcons: const [
                          Icons.qr_code_2_rounded,
                          Icons.storefront_rounded,
                          Icons.smartphone_rounded,
                        ],
                        backgroundIcons: const [
                          Icons.store_outlined,
                          Icons.qr_code_scanner_rounded,
                          Icons.handshake_outlined,
                          Icons.storefront_outlined,
                        ],
                        onTap: () => _open(context, const AgentJoinScreen()),
                      ),
                      RoleCard(
                        title: l.roleStaff,
                        subtitle: l.roleStaffSubtitle,
                        gradient: const [AppColors.navy, AppColors.navyDark],
                        artIcons: const [
                          Icons.fact_check_rounded,
                          Icons.badge_rounded,
                          Icons.verified_user_rounded,
                        ],
                        backgroundIcons: const [
                          Icons.apartment_outlined,
                          Icons.description_outlined,
                          Icons.insights_outlined,
                          Icons.account_balance_outlined,
                        ],
                        onTap: () => _open(context, const TeamLoginScreen()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    l.trustLine,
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
    );
  }
}

class RoleCard extends StatelessWidget {
  const RoleCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.artIcons,
    required this.backgroundIcons,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final List<Color> gradient;

  /// Three icons: small, large (centre), small.
  final List<IconData> artIcons;

  /// Four faint icons scattered in the banner corners.
  final List<IconData> backgroundIcons;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final faint = Colors.white.withValues(alpha: 0.16);
    const corners = [
      (top: 14.0, left: 18.0, right: null, bottom: null),
      (top: null, left: 54.0, right: null, bottom: 12.0),
      (top: 16.0, left: null, right: 20.0, bottom: null),
      (top: null, left: null, right: 56.0, bottom: 10.0),
    ];

    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Material(
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        elevation: 2,
        shadowColor: AppColors.navy.withValues(alpha: 0.3),
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient,
              ),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 104,
                  child: Stack(
                    children: [
                      for (
                        var i = 0;
                        i < corners.length && i < backgroundIcons.length;
                        i++
                      )
                        Positioned(
                          top: corners[i].top,
                          left: corners[i].left,
                          right: corners[i].right,
                          bottom: corners[i].bottom,
                          child: Icon(
                            backgroundIcons[i],
                            color: faint,
                            size: 26,
                          ),
                        ),
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Icon(
                              artIcons[0],
                              color: AppColors.gold.withValues(alpha: 0.85),
                              size: 28,
                            ),
                            const SizedBox(width: 10),
                            Icon(artIcons[1], color: AppColors.gold, size: 64),
                            const SizedBox(width: 10),
                            Icon(
                              artIcons[2],
                              color: AppColors.gold.withValues(alpha: 0.85),
                              size: 28,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.goldLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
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

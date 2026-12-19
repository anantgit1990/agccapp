import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../state/auth_state.dart';
import '../../state/customer_draft.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/responsive.dart';
import '../agent/language_sheet.dart';
import 'application_tracker_screen.dart';
import 'credit_readiness_screen.dart';
import 'document_checklist_screen.dart';
import 'onboarding/business_details_screen.dart';
import 'onboarding/flow.dart';
import 'onboarding/requirement_flow.dart';
import 'onboarding/requirement_screen.dart';
import 'verification_centre_screen.dart';

/// Customer screen 11: home dashboard. Right after registration it also finishes onboarding:
/// saves the registration details and continues with business details / funding.
class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  late Future<CustomerDashboard> _future = _load();

  @override
  void initState() {
    super.initState();
    final draft = context.read<CustomerDraft>();
    if (draft.hasRegistration) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _continueOnboarding(draft),
      );
    }
  }

  Future<CustomerDashboard> _load() async => CustomerDashboard.fromJson(
    await context.read<ApiClient>().get('/api/customer/dashboard'),
  );

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    try {
      await _future;
    } catch (_) {}
  }

  Future<void> _continueOnboarding(CustomerDraft draft) async {
    final api = context.read<ApiClient>();
    final requirement = draft.requirement!;
    final isBusiness =
        draft.applicantType == 'business' || draft.applicantType == 'company';
    try {
      await api.put('/api/customer/profile', {
        'full_name': draft.fullName,
        'email': draft.email,
        'city': draft.city,
        'applicant_type': draft.applicantType,
      });
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
    draft.clear();
    if (!mounted) return;
    final steps = FlowSteps.newCustomer.forApplicant(isBusiness: isBusiness);
    await _push(
      isBusiness
          ? BusinessDetailsScreen(requirement: requirement, steps: steps)
          : requirementDetail(
              requirement: requirement,
              steps: steps,
              onSubmit: customerRequirementSubmit(steps),
              submitLabel: customerSubmitLabel(
                AppLocalizations.of(context),
                requirement,
              ),
            ),
    );
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = context.read<AuthState>();
    return Scaffold(
      body: FutureView<CustomerDashboard>(
        future: _future,
        onRetry: _reload,
        onRefresh: _reload,
        builder: (context, d) => ListView(
          padding: EdgeInsets.zero,
          children: [
            _Header(
              name: d.fullName,
              onLanguage: () => showLanguageSheet(context),
              onLogout: auth.logout,
              onRefresh: isDesktopPlatform ? _reload : null,
            ),
            // The navy header continues behind the top of the application card.
            Stack(
              children: [
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 56,
                  child: ColoredBox(color: AppColors.navy),
                ),
                PageWidth(
                  maxWidth: 1100,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _ApplicationCard(
                      latest: d.latestCase,
                      onTrack: () => _push(
                        ApplicationTrackerScreen(caseId: d.latestCase?.id),
                      ),
                      onStart: () => _push(
                        const RequirementScreen(steps: FlowSteps.returning),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            PageWidth(
              maxWidth: 1100,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final main = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionHeader(l.quickActions),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _QuickAction(
                              Icons.route_outlined,
                              l.trackApplication,
                              () => _push(
                                ApplicationTrackerScreen(
                                  caseId: d.latestCase?.id,
                                ),
                              ),
                            ),
                            _QuickAction(
                              Icons.upload_file_outlined,
                              l.uploadDocuments,
                              () => _push(const DocumentChecklistScreen()),
                            ),
                            _QuickAction(
                              Icons.speed_outlined,
                              l.creditScore,
                              () => _push(const CreditReadinessScreen()),
                            ),
                            _QuickAction(
                              Icons.support_agent_outlined,
                              l.talkToUs,
                              () => showTalkToUs(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.verified_user_outlined,
                              color: AppColors.navy,
                            ),
                            title: Text(
                              l.verificationCentre,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              l.percentComplete(d.verificationPercent),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () =>
                                _push(const VerificationCentreScreen()),
                          ),
                        ),
                        if (d.latestCase != null) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => _push(
                              const RequirementScreen(
                                steps: FlowSteps.returning,
                              ),
                            ),
                            icon: const Icon(Icons.add),
                            label: Text(l.newRequirement),
                          ),
                        ],
                      ],
                    );
                    final activity = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionHeader(l.recentActivity),
                        if (d.activity.isEmpty)
                          EmptyState(
                            icon: Icons.history,
                            message: l.noActivityYet,
                          )
                        else
                          Card(
                            child: Column(
                              children: [
                                for (final a in d.activity)
                                  ListTile(
                                    leading: Icon(
                                      a.kind == 'document'
                                          ? Icons.description_outlined
                                          : Icons.flag_outlined,
                                      color: AppColors.navy,
                                    ),
                                    title: Text(
                                      l.activity(a.textKey, a.value),
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    subtitle: Text(l.timeAgo(a.createdAt)),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    );
                    // Wide screens: activity in its own column instead of below everything.
                    if (constraints.maxWidth >= 760) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: main),
                          const SizedBox(width: 24),
                          Expanded(flex: 2, child: activity),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [main, activity],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.onLanguage,
    required this.onLogout,
    this.onRefresh,
  });

  final String name;
  final VoidCallback onLanguage;
  final VoidCallback onLogout;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? l.goodMorning
        : hour < 17
        ? l.goodAfternoon
        : l.goodEvening;
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 16,
        8,
        20,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.navyLight, AppColors.navy],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: PageWidth(
        maxWidth: 1100,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$greeting,',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  Text(
                    name.isEmpty ? l.there : name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            InitialsAvatar(name),
            if (onRefresh != null)
              IconButton(
                tooltip: l.refresh,
                color: Colors.white,
                icon: const Icon(Icons.refresh),
                onPressed: onRefresh,
              ),
            PopupMenuButton<String>(
              iconColor: Colors.white,
              onSelected: (v) => v == 'lang' ? onLanguage() : onLogout(),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'lang', child: Text(l.changeLanguage)),
                PopupMenuItem(value: 'logout', child: Text(l.signOut)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({
    required this.latest,
    required this.onTrack,
    required this.onStart,
  });

  final CustomerCase? latest;
  final VoidCallback onTrack;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = latest;
    return Card(
      elevation: 3,
      shadowColor: AppColors.navy.withValues(alpha: 0.15),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: c == null ? onStart : onTrack,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: c == null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.noApplicationTitle,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.noApplicationBody,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      style: goldButtonStyle,
                      onPressed: onStart,
                      child: Text(l.getStarted),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.yourApplication,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ),
                        Text(
                          c.caseNumber,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.amount == null
                          ? l.requirement(c.requirement)
                          : inr(c.sanctionedAmount ?? c.amount!),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                    if (c.amount != null)
                      Text(
                        l.requirement(c.requirement),
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.progress.closed != null
                                ? l.stage(c.progress.closed!)
                                : l.customerStep(
                                    c.progress.current?.key ?? 'disbursement',
                                  ),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${c.progress.percent}%',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: c.progress.percent / 100,
                        minHeight: 8,
                        backgroundColor: AppColors.border,
                        color: c.progress.closed == 'rejected'
                            ? AppColors.danger
                            : AppColors.gold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, color: AppColors.navy),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

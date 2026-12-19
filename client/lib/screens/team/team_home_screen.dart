import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../state/auth_state.dart';
import '../../theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/responsive.dart';
import '../agent/agent_lead_screen.dart';
import '../agent/language_sheet.dart';
import '../customer/lead_checks.dart';
import 'agents_tab.dart';
import 'configuration/configuration_screen.dart';
import 'lead_inbox.dart';

/// AG Team app shell: Dashboard, Leads, Agents.
class TeamHomeScreen extends StatefulWidget {
  const TeamHomeScreen({super.key});

  @override
  State<TeamHomeScreen> createState() => _TeamHomeScreenState();
}

class _TeamHomeScreenState extends State<TeamHomeScreen> {
  int _tab = 0;
  final _inboxKey = GlobalKey<LeadInboxState>();

  void _openInbox(InboxFilter filter) {
    setState(() => _tab = 1);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _inboxKey.currentState?.applyFilter(filter),
    );
  }

  /// Opens the lead intake form for staff. "Create Lead" is an action, not a tab, so it
  /// pushes a screen and leaves the selected tab unchanged.
  Future<void> _openCreateLead() async {
    final l = AppLocalizations.of(context);
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AgentLeadScreen(
          endpoint: '/api/team/leads',
          checks: LeadChecks.team,
          title: l.createLead,
        ),
      ),
    );
    if (created == true && mounted) {
      showSnack(context, l.leadSubmitted);
      setState(() => _tab = 1);
    }
  }

  /// Opens the admin master-data configuration. An action (like Create Lead), so it pushes a
  /// screen and leaves the selected tab unchanged.
  void _openConfiguration() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ConfigurationScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pages = IndexedStack(
      index: _tab,
      children: [
        _DashboardTab(
          onOpenInbox: _openInbox,
          onOpenAgents: () => setState(() => _tab = 2),
        ),
        LeadInbox(key: _inboxKey),
        const AgentsTab(),
      ],
    );
    // Configuration (master data) is admin-only; it is shown to management staff.
    final isAdmin = context.watch<AuthState>().user?.staffRole == 'management';
    final destinations = [
      (Icons.dashboard_outlined, Icons.dashboard, l.dashboard),
      (Icons.inbox_outlined, Icons.inbox, l.leadInbox),
      (Icons.badge_outlined, Icons.badge, l.agents),
      (Icons.note_add_outlined, Icons.note_add, l.createLead),
      if (isAdmin) (Icons.settings_outlined, Icons.settings, l.configuration),
    ];
    // The pages IndexedStack has three entries (0–2). "Create Lead" and "Configuration" are
    // actions that push a screen instead of switching tabs.
    const createLeadIndex = 3;
    final configIndex = isAdmin ? 4 : -1;
    void onNavSelected(int i) {
      if (i == createLeadIndex) {
        _openCreateLead();
      } else if (i == configIndex) {
        _openConfiguration();
      } else {
        setState(() => _tab = i);
      }
    }

    // Phones: bottom navigation bar. Tablets and desktop: a side rail, so content keeps the height.
    if (!context.isCompact) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: false,
              // Scrollable so the rail never overflows when it is short on height (e.g.
              // phone landscape with large text) or gains the admin Configuration item.
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: NavigationRail(
                        selectedIndex: _tab,
                        onDestinationSelected: onNavSelected,
                        labelType: context.isExpanded
                            ? NavigationRailLabelType.all
                            : NavigationRailLabelType.selected,
                        leading: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: AgLogo(size: 30, showName: false),
                        ),
                        indicatorColor: AppColors.goldLight,
                        destinations: [
                          for (final (icon, selected, label) in destinations)
                            NavigationRailDestination(
                              icon: Icon(icon),
                              selectedIcon: Icon(selected),
                              label: Text(label),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: pages),
          ],
        ),
      );
    }
    return Scaffold(
      body: pages,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: onNavSelected,
        destinations: [
          for (final (icon, selected, label) in destinations)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selected),
              label: label,
            ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatefulWidget {
  const _DashboardTab({required this.onOpenInbox, required this.onOpenAgents});

  final ValueChanged<InboxFilter> onOpenInbox;
  final VoidCallback onOpenAgents;

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  late Future<TeamDashboard> _future = _load();

  Future<TeamDashboard> _load() async => TeamDashboard.fromJson(
    await context.read<ApiClient>().get('/api/team/dashboard'),
  );

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    try {
      await _future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = context.watch<AuthState>();
    final user = auth.user!;

    final tiles = [
      (l.newLeads, 'new_leads', Icons.fiber_new_outlined),
      (l.underAssessment, 'under_assessment', Icons.speed_outlined),
      (
        l.verificationPending,
        'verification_pending',
        Icons.fact_check_outlined,
      ),
      (l.submittedToLenders, 'submitted', Icons.send_outlined),
      (l.approved, 'approved', Icons.thumb_up_alt_outlined),
      (l.disbursed, 'disbursed', Icons.account_balance_wallet_outlined),
    ];

    return SafeArea(
      child: FutureView<TeamDashboard>(
        future: _future,
        onRetry: _reload,
        onRefresh: _reload,
        builder: (context, d) {
          final operations = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(l.operationsDashboard),
              ResponsiveGrid(
                minTileWidth: 150,
                children: [
                  for (final (label, key, icon) in tiles)
                    _StatTile(
                      label: label,
                      value: d[key],
                      icon: icon,
                      onTap: () => widget.onOpenInbox(
                        InboxFilter(bucket: key, label: label),
                      ),
                    ),
                ],
              ),
            ],
          );
          final priority = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(l.priorityCases),
              Card(
                child: Column(
                  children: [
                    for (final (state, key) in [
                      ('breached', 'sla_breached'),
                      ('due_today', 'due_today'),
                      ('on_track', 'on_track'),
                    ])
                      ListTile(
                        leading: Icon(
                          Icons.circle,
                          size: 14,
                          color: StatusPill.colors(slaTone(state)).$2,
                        ),
                        title: Text(l.sla(state)),
                        trailing: Text(
                          '${d[key]}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        onTap: () => widget.onOpenInbox(
                          InboxFilter(sla: state, label: l.sla(state)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.assignment_ind_outlined,
                        color: AppColors.navy,
                      ),
                      title: Text(l.assignedToMe),
                      trailing: Text(
                        '${d['assigned_to_me']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      onTap: () => widget.onOpenInbox(
                        InboxFilter(mine: true, label: l.assignedToMe),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.how_to_reg_outlined,
                        color: AppColors.navy,
                      ),
                      title: Text(l.agentsAwaitingApproval),
                      trailing: Text(
                        '${d['pending_agents']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      onTap: widget.onOpenAgents,
                    ),
                  ],
                ),
              ),
            ],
          );
          return PageWidth(
            maxWidth: 1280,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(
                  children: [
                    InitialsAvatar(user.displayName),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.welcomeName(user.displayName),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          StatusPill(
                            l.staffRole(user.staffRole),
                            tone: PillTone.gold,
                          ),
                        ],
                      ),
                    ),
                    if (isDesktopPlatform)
                      IconButton(
                        tooltip: l.refresh,
                        icon: const Icon(Icons.refresh),
                        onPressed: _reload,
                      ),
                    PopupMenuButton<String>(
                      onSelected: (v) => v == 'lang'
                          ? showLanguageSheet(context)
                          : auth.logout(),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'lang',
                          child: Text(l.changeLanguage),
                        ),
                        PopupMenuItem(value: 'logout', child: Text(l.signOut)),
                      ],
                    ),
                  ],
                ),
                if (context.screenWidth >= 1100)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: operations),
                      const SizedBox(width: 24),
                      Expanded(flex: 2, child: priority),
                    ],
                  )
                else ...[
                  operations,
                  priority,
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                Icon(icon, size: 18, color: AppColors.gold),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.navyDark,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

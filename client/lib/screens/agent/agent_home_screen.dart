import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../state/auth_state.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../customer/bank_balance_screen.dart';
import '../customer/cibil_score_screen.dart';
import '../customer/lead_checks.dart';
import 'agent_lead_screen.dart';
import 'language_sheet.dart';
import 'onboarding/aadhaar_screen.dart';

class AgentHomeScreen extends StatelessWidget {
  const AgentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = context.watch<AuthState>();
    final user = auth.user!;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            InitialsAvatar(user.displayName, radius: 17),
            const SizedBox(width: 10),
            Expanded(
              child: Text(user.displayName, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) =>
                v == 'lang' ? showLanguageSheet(context) : auth.logout(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'lang', child: Text(l.changeLanguage)),
              PopupMenuItem(value: 'logout', child: Text(l.signOut)),
            ],
          ),
        ],
      ),
      body: user.isPending ? const _PendingAgent() : const _AgentDashboard(),
    );
  }
}

/// Pending agents either still have to fill the empanelment form or are waiting for staff.
class _PendingAgent extends StatefulWidget {
  const _PendingAgent();

  @override
  State<_PendingAgent> createState() => _PendingAgentState();
}

class _PendingAgentState extends State<_PendingAgent> {
  late Future<Map<String, dynamic>> _future = _load();
  bool _checking = false;

  Future<Map<String, dynamic>> _load() async =>
      await context.read<ApiClient>().get('/api/agent/onboarding')
          as Map<String, dynamic>;

  Future<void> _startOnboarding() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AadhaarScreen()));
    // Back here from the success screen, or if the user left part-way.
    if (mounted) setState(() { _future = _load(); });
  }

  Future<void> _checkApproval() async {
    final l = AppLocalizations.of(context);
    final auth = context.read<AuthState>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _checking = true);
    try {
      await auth.reloadUser();
      if (auth.user!.isPending) {
        messenger.showSnackBar(SnackBar(content: Text(l.stillUnderReview)));
      }
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _future,
    builder: (context, snap) {
      if (snap.hasError) {
        return ErrorRetry(
          message: snap.error.toString(),
          onRetry: () => setState(() { _future = _load(); }),
        );
      }
      if (!snap.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final status = snap.data!;
      return PageWidth(
        child: status['submitted'] == true
            ? _underReview(status['connector_code'] as String)
            : _startEmpanelment(),
      );
    },
  );

  Widget _startEmpanelment() {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final steps = [
      (Icons.fingerprint_rounded, l.stepAadhaar),
      (Icons.assignment_outlined, l.stepDetails),
      (Icons.face_retouching_natural, l.stepSelfie),
    ];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          l.startEmpanelmentTitle,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          l.startEmpanelmentBody,
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 20),
        for (final (i, (icon, label)) in steps.indexed)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Icon(icon),
              ),
              title: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: Text(
                '${i + 1}/${steps.length}',
                style: const TextStyle(color: Colors.black45),
              ),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _startOnboarding, child: Text(l.start)),
      ],
    );
  }

  Widget _underReview(String connectorCode) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const Icon(
          Icons.hourglass_top_rounded,
          size: 56,
          color: Colors.black38,
        ),
        const SizedBox(height: 16),
        Text(
          l.underReviewTitle,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          l.underReviewBody,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 20),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${l.connectorCodeLabel}: $connectorCode',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: OutlinedButton.icon(
            onPressed: _checking ? null : _checkApproval,
            icon: const Icon(Icons.refresh),
            label: Text(l.checkAgain),
          ),
        ),
      ],
    );
  }
}

class _AgentDashboard extends StatefulWidget {
  const _AgentDashboard();

  @override
  State<_AgentDashboard> createState() => _AgentDashboardState();
}

class _AgentDashboardState extends State<_AgentDashboard> {
  late Future<List<CustomerCase>> _future = _load();

  Future<List<CustomerCase>> _load() async {
    final data =
        await context.read<ApiClient>().get('/api/agent/leads') as List;
    return [for (final c in data) CustomerCase.fromJson(c)];
  }

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    try {
      await _future;
    } catch (_) {}
  }

  Future<void> _openCheck(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  Future<void> _newLead() async {
    final created = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const AgentLeadScreen()));
    if (created == true && mounted) {
      showSnack(context, AppLocalizations.of(context).leadSubmitted);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureView<List<CustomerCase>>(
      future: _future,
      onRetry: _reload,
      onRefresh: _reload,
      builder: (context, leads) {
        final approved = leads.where((c) => c.decision == 'approved').length;
        final disbursed = leads.where((c) => c.stage == 'disbursed').length;
        return PageWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Row(
                children: [
                  _Stat(label: l.leadsSubmitted, value: '${leads.length}'),
                  const SizedBox(width: 10),
                  _Stat(label: l.approved, value: '$approved'),
                  const SizedBox(width: 10),
                  _Stat(label: l.disbursed, value: '$disbursed'),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: goldButtonStyle,
                onPressed: _newLead,
                icon: const Icon(Icons.person_add_alt_1),
                label: Text(l.submitNewLead),
              ),
              SectionHeader(l.myLeads),
              if (leads.isEmpty)
                EmptyState(icon: Icons.people_outline, message: l.noLeadsYet)
              else
                for (final c in leads)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c.customerName ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: StatusPill(
                                    l.stage(c.stage),
                                    tone: stageTone(c.stage),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (c.amount != null) inrCompact(c.amount!),
                                l.requirement(c.requirement),
                              ].join(' · '),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${c.caseNumber} · ${formatDate(c.createdAt)}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: c.progress.percent / 100,
                                minHeight: 6,
                                backgroundColor: AppColors.border,
                                color: c.stage == 'rejected'
                                    ? AppColors.danger
                                    : AppColors.gold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _openCheck(
                                    CibilScoreScreen(
                                      lead: LeadChecks.agent(c.id),
                                    ),
                                  ),
                                  icon: const Icon(Icons.speed, size: 18),
                                  label: Text(l.cibilScore),
                                ),
                                TextButton.icon(
                                  onPressed: () => _openCheck(
                                    BankBalanceScreen(
                                      lead: LeadChecks.agent(c.id),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.account_balance_outlined,
                                    size: 18,
                                  ),
                                  label: Text(l.abbShort),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.navyDark,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
            ),
          ],
        ),
      ),
    ),
  );
}

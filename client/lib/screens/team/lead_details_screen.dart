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
import 'case_actions.dart';
import 'case_operations_screen.dart';
import 'credit_assessment_screen.dart';
import 'document_review.dart';
import 'verification_screen.dart';

/// Team screen 16: one lead with Overview, Documents, Credit and Activity tabs.
class LeadDetailsScreen extends StatefulWidget {
  const LeadDetailsScreen({
    super.key,
    required this.caseId,
    this.embedded = false,
    this.onChanged,
  });

  final String caseId;

  /// Shown beside the inbox on wide screens: no back button.
  final bool embedded;

  /// Called after the case changes, so a list beside it can refresh.
  final VoidCallback? onChanged;

  @override
  State<LeadDetailsScreen> createState() => _LeadDetailsScreenState();
}

class _LeadDetailsScreenState extends CaseScreenState<LeadDetailsScreen> {
  @override
  String get caseId => widget.caseId;

  @override
  void onCaseChanged() => widget.onChanged?.call();

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) {
      await reload();
      onCaseChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final loaded = current;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !widget.embedded,
          title: Text(
            loaded == null
                ? l.leadDetails
                : (loaded.customerName.isEmpty
                      ? (loaded.customerPhone ?? '')
                      : loaded.customerName),
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: l.caseOperations,
              icon: const Icon(Icons.timeline),
              onPressed: () => _open(CaseOperationsScreen(caseId: caseId)),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: l.overview),
              Tab(text: l.documents),
              Tab(text: l.credit),
              Tab(text: l.activityTab),
            ],
          ),
        ),
        // Docked at the bottom so it stays reachable however long the tab content is.
        bottomNavigationBar: loaded == null
            ? null
            : _PrimaryAction(c: loaded, open: _open),
        body: FutureView<CaseDetail>(
          future: future,
          onRetry: reload,
          builder: (context, c) => TabBarView(
            children: [
              _TabPage(
                c: c,
                children: [_OverviewTab(c: c, busy: busy, act: act)],
              ),
              _TabPage(
                c: c,
                children: [
                  DocumentReviewList(
                    items: c.documents,
                    canReview: c.can('verification'),
                    busy: busy,
                    onReview: (doc, status, note) async {
                      await act(
                        (api) => api.post(
                          '/api/team/documents/${doc.id}/review',
                          {'status': status, 'note': note},
                        ),
                      );
                    },
                  ),
                ],
              ),
              _TabPage(
                c: c,
                children: [_CreditTab(c: c, open: _open)],
              ),
              _TabPage(
                c: c,
                children: [_ActivityTab(c: c, busy: busy, act: act)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tab: the case summary, then the tab's content, scrolling together.
class _TabPage extends StatelessWidget {
  const _TabPage({required this.c, required this.children});

  final CaseDetail c;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => PageWidth(
    maxWidth: 820,
    // Values can be selected and copied (phone, email, PAN) without each being a tap target.
    child: SelectionArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _Header(c: c),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.c});

  final CaseDetail c;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InitialsAvatar(c.customerName, radius: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  if (c.amount != null) inr(c.amount!),
                  l.requirement(c.requirement),
                ].join(' · '),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                [c.caseNumber, ?c.city].join(' · '),
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusPill(l.stage(c.stage), tone: stageTone(c.stage)),
                  StatusPill(
                    l.sla(c.slaState),
                    tone: slaTone(c.slaState),
                    icon: Icons.schedule,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

typedef _Act = Future<bool> Function(
  Future<dynamic> Function(ApiClient api) request, {
  String? success,
});

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.c, required this.busy, required this.act});

  final CaseDetail c;
  final bool busy;
  final _Act act;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final me = context.read<AuthState>().user!;
    final p = c.profile;
    final vintage = p.yearEstablished == null
        ? null
        : DateTime.now().year - p.yearEstablished!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.customerSummary,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                InfoRow(l.applicantTypeLabel, l.applicantType(p.applicantType)),
                if (p.isBusiness) ...[
                  InfoRow(l.businessName, p.businessName ?? '—'),
                  InfoRow(l.businessTypeLabel, l.businessType(p.businessType)),
                  InfoRow(
                    l.industry,
                    p.industry == null ? '—' : l.industryName(p.industry!),
                  ),
                  InfoRow(l.vintage, vintage == null ? '—' : l.years(vintage)),
                  InfoRow(
                    l.annualTurnover,
                    p.annualTurnover == null ? '—' : inr(p.annualTurnover!),
                  ),
                ],
                if (c.purpose != null)
                  InfoRow(l.purposeOfFunding, l.purpose(c.purpose!)),
                InfoRow(l.mobileNumberLabel, c.customerPhone ?? '—'),
                InfoRow(l.emailLabel, p.email ?? '—'),
                InfoRow(
                  l.source,
                  c.agentName == null ? l.direct : l.viaAgent(c.agentName!),
                ),
                InfoRow(l.assignedTo, c.assignedName ?? l.unassigned),
                if (c.notes.isNotEmpty) InfoRow(l.customerNotes, c.notes),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (c.assignedTo != me.id)
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => act(
                    (api) => api.post('/api/team/cases/${c.id}/assign', {
                      'user_id': me.id,
                    }),
                  ),
            icon: const Icon(Icons.assignment_ind_outlined),
            label: Text(l.assignToMe),
          ),
        if (c.can('lead')) ...[
          SectionHeader(l.leadStatusTitle),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in [
                'new',
                'contacted',
                'qualified',
                'not_qualified',
              ])
                ChoiceChip(
                  label: Text(l.leadStatus(s)),
                  selected: c.leadStatus == s,
                  onSelected: busy || c.leadStatus == s
                      ? null
                      : (_) => act(
                          (api) => api.post(
                            '/api/team/cases/${c.id}/lead-status',
                            {'lead_status': s},
                          ),
                        ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CreditTab extends StatelessWidget {
  const _CreditTab({required this.c, required this.open});

  final CaseDetail c;
  final Future<void> Function(Widget screen) open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = c.readiness;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ScoreGauge(score: r.score, size: 120),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.creditReadiness,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      for (final MapEntry(key: k, value: v)
                          in r.parameters.entries)
                        Text(
                          '${l.readinessParam(k)}: $v',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ChecksCard(c: c, open: open),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.keyMetrics,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                InfoRow(
                  l.monthlyRevenue,
                  c.monthlyRevenue == null ? '—' : inr(c.monthlyRevenue!),
                ),
                InfoRow(
                  l.avgBankBalance,
                  c.avgBankBalance == null ? '—' : inr(c.avgBankBalance!),
                ),
                InfoRow(
                  l.existingEmis,
                  c.existingEmis == null ? '—' : inr(c.existingEmis!),
                ),
                if (c.riskFlags.isNotEmpty)
                  InfoRow(
                    l.riskIndicators,
                    c.riskFlags.map(l.riskFlag).join(', '),
                  ),
                if (c.creditRemarks.isNotEmpty)
                  InfoRow(l.remarks, c.creditRemarks),
                if (c.assessedAt != null)
                  InfoRow(l.assessedOn, formatDateTime(c.assessedAt!)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The customer's latest CIBIL score and bank balance, and buttons to run either check. The
/// customer consents on their phone; see CibilScoreScreen / BankBalanceScreen.
class _ChecksCard extends StatelessWidget {
  const _ChecksCard({required this.c, required this.open});

  final CaseDetail c;
  final Future<void> Function(Widget screen) open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lead = LeadChecks.team(c.id);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.customerChecks,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            InfoRow(l.cibilScore, switch (c.creditScore) {
              null => l.cibilNotFetched,
              CreditScore(score: null) => l.cibilBand('no_history'),
              final s => '${s.score} · ${formatDate(s.fetchedAt)}',
            }),
            InfoRow(l.abbShort, switch (c.bankCheck) {
              null => l.cibilNotFetched,
              BankCheck(abb: null) => l.abbUnderReview,
              final b =>
                '${inr(b.abb!)} · ${b.viaAccountAggregator ? l.abbVerifiedAa : l.abbFromStatement}',
            }),
            if (c.can('checks'))
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: () => open(CibilScoreScreen(lead: lead)),
                    icon: const Icon(Icons.speed, size: 18),
                    label: Text(l.cibilScore),
                  ),
                  TextButton.icon(
                    onPressed: () => open(BankBalanceScreen(lead: lead)),
                    icon: const Icon(Icons.account_balance_outlined, size: 18),
                    label: Text(l.abbShort),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ActivityTab extends StatefulWidget {
  const _ActivityTab({required this.c, required this.busy, required this.act});

  final CaseDetail c;
  final bool busy;
  final _Act act;

  @override
  State<_ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<_ActivityTab> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _note,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: l.addNoteHint,
            suffixIcon: IconButton(
              tooltip: l.addNote,
              icon: const Icon(Icons.send),
              onPressed: widget.busy
                  ? null
                  : () async {
                      final text = _note.text.trim();
                      if (text.isEmpty) return;
                      if (await widget.act(
                        (api) => api.post(
                          '/api/team/cases/${widget.c.id}/notes',
                          {'note': text},
                        ),
                      )) {
                        _note.clear();
                      }
                    },
            ),
          ),
        ),
        const SizedBox(height: 12),
        EventTimeline(events: widget.c.events.reversed.toList()),
      ],
    );
  }
}

/// Case history, newest first.
class EventTimeline extends StatelessWidget {
  const EventTimeline({super.key, required this.events});

  final List<CaseEvent> events;

  String _describe(AppLocalizations l, CaseEvent e) => switch (e.kind) {
    'created' => l.eventCreated,
    'stage' => l.eventStage(l.stage(e.toValue ?? '')),
    'lead_status' => l.eventLeadStatus(l.leadStatus(e.toValue ?? '')),
    'assigned' =>
      e.toValue == null ? l.eventUnassigned : l.eventAssigned(e.toValue!),
    'document' => l.eventDocument(
      l.docType(e.fromValue ?? ''),
      l.docStatus(e.toValue == 'verified' ? 'verified' : 'rejected'),
    ),
    'assessment' => l.eventAssessment,
    _ => l.eventNote,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      children: [
        for (final e in events)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(switch (e.kind) {
              'note' => Icons.sticky_note_2_outlined,
              'document' => Icons.description_outlined,
              'assessment' => Icons.speed_outlined,
              'assigned' => Icons.assignment_ind_outlined,
              _ => Icons.flag_outlined,
            }, color: AppColors.navy),
            title: Text(
              _describe(l, e),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              [
                if (e.note.isNotEmpty) e.note,
                '${e.actorName} · ${formatDateTime(e.createdAt)}',
              ].join('\n'),
            ),
          ),
      ],
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.c, required this.open});

  final CaseDetail c;
  final Future<void> Function(Widget screen) open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (String label, Widget screen) = switch (c.stage) {
      'assessment' when c.can('assessment') => (
        l.startAssessment,
        CreditAssessmentScreen(caseId: c.id),
      ),
      'verification' when c.can('verification') => (
        l.openVerification,
        VerificationScreen(caseId: c.id),
      ),
      _ => (l.caseOperations, CaseOperationsScreen(caseId: c.id)),
    };
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton(onPressed: () => open(screen), child: Text(label)),
      ),
    );
  }
}

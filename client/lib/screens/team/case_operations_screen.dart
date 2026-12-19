import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'case_actions.dart';
import 'lead_details_screen.dart';

/// Team screen 19: the case pipeline, with the actions this team member may take next.
class CaseOperationsScreen extends StatefulWidget {
  const CaseOperationsScreen({super.key, required this.caseId});

  final String caseId;

  @override
  State<CaseOperationsScreen> createState() => _CaseOperationsScreenState();
}

class _CaseOperationsScreenState extends CaseScreenState<CaseOperationsScreen> {
  @override
  String get caseId => widget.caseId;

  Future<void> _move(String to) async {
    final l = AppLocalizations.of(context);
    String? note = '';
    String? lender;
    if (to == 'rejected' || to == 'withdrawn') {
      note = await askNote(
        context,
        title: l.stage(to),
        label: l.reason,
        required: true,
      );
      if (note == null) return;
    } else if (to == 'lender_submission') {
      lender = await askNote(
        context,
        title: l.stageLenderSubmission,
        label: l.lenderName,
        required: true,
      );
      if (lender == null) return;
    }
    if (!mounted) return;
    await act(
      (api) => api.post('/api/team/cases/$caseId/stage', {
        'to': to,
        'note': note,
        'lender_name': ?lender,
      }),
      success: l.movedTo(l.stage(to)),
    );
  }

  Future<void> _decide(CaseDetail c) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _DecisionDialog(requested: c.amount),
    );
    if (result == null || !mounted) return;
    await act((api) => api.post('/api/team/cases/$caseId/decision', result));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.caseOperations)),
      body: FutureView<CaseDetail>(
        future: future,
        onRetry: reload,
        onRefresh: reload,
        builder: (context, c) {
          final closedEarly = c.stage == 'rejected' || c.stage == 'withdrawn';
          final reachedIndex = caseStages.indexOf(
            closedEarly ? (c.closedFromStage ?? 'received') : c.stage,
          );
          final forward = c.nextStages
              .where((s) => s != 'rejected' && s != 'withdrawn')
              .toList();
          return PageWidth(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Text(
                  '${c.caseNumber} · ${c.customerName}',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                for (final (i, s) in caseStages.indexed)
                  _StageRow(
                    label: l.stage(s),
                    state: c.stage == 'disbursed' || i < reachedIndex
                        ? 'done'
                        : i == reachedIndex
                        ? (closedEarly ? 'stopped' : 'current')
                        : 'upcoming',
                    detail: switch (s) {
                      'lender_submission' => c.lenderName,
                      'decision' when c.decision != null =>
                        c.decision == 'approved' && c.sanctionedAmount != null
                            ? '${l.decisionApproved} · ${inr(c.sanctionedAmount!)}'
                            : l.stage('decision_${c.decision}'),
                      _ => null,
                    },
                    isLast: i == caseStages.length - 1,
                  ),
                if (closedEarly)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      l.closedAs(l.stage(c.stage)),
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                const SizedBox(height: 12),
                if (c.stage == 'decision' &&
                    c.decision == null &&
                    c.can('decision'))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BusyButton(
                      label: l.recordDecision,
                      busy: busy,
                      onPressed: () => _decide(c),
                    ),
                  ),
                for (final s in forward)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BusyButton(
                      label: l.moveTo(l.stage(s)),
                      busy: busy,
                      onPressed: () => _move(s),
                    ),
                  ),
                if (c.nextStages.contains('rejected') ||
                    c.nextStages.contains('withdrawn'))
                  Row(
                    children: [
                      if (c.nextStages.contains('rejected'))
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                            ),
                            onPressed: busy ? null : () => _move('rejected'),
                            child: Text(l.rejectCase),
                          ),
                        ),
                      if (c.nextStages.contains('rejected') &&
                          c.nextStages.contains('withdrawn'))
                        const SizedBox(width: 10),
                      if (c.nextStages.contains('withdrawn'))
                        Expanded(
                          child: OutlinedButton(
                            onPressed: busy ? null : () => _move('withdrawn'),
                            child: Text(l.markWithdrawn),
                          ),
                        ),
                    ],
                  ),
                if (c.nextStages.isEmpty &&
                    !closedEarly &&
                    c.stage != 'disbursed' &&
                    !(c.stage == 'decision' && c.can('decision')))
                  Text(
                    l.noActionsForRole,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => DraggableScrollableSheet(
                      expand: false,
                      initialChildSize: 0.7,
                      builder: (context, controller) => ListView(
                        controller: controller,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          EventTimeline(events: c.events.reversed.toList()),
                        ],
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.history),
                  label: Text(l.viewTimeline),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.label,
    required this.state,
    required this.detail,
    required this.isLast,
  });

  final String label;
  final String state;
  final String? detail;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      'done' => AppColors.success,
      'current' => AppColors.navy,
      'stopped' => AppColors.danger,
      _ => AppColors.border,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: state == 'upcoming' ? Colors.white : color,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: state == 'done'
                    ? const Icon(Icons.check, size: 13, color: Colors.white)
                    : state == 'stopped'
                    ? const Icon(Icons.close, size: 13, color: Colors.white)
                    : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: state == 'done'
                        ? AppColors.success
                        : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 1, bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: state == 'current'
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: state == 'upcoming'
                          ? AppColors.muted
                          : AppColors.navyDark,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecisionDialog extends StatefulWidget {
  const _DecisionDialog({required this.requested});

  final int? requested;

  @override
  State<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends State<_DecisionDialog> {
  String _decision = 'approved';
  late final _amount = TextEditingController(
    text: widget.requested == null ? '' : groupedAmount(widget.requested!),
  );
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.recordDecision),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'approved', label: Text(l.approve)),
                ButtonSegment(value: 'rejected', label: Text(l.reject)),
              ],
              selected: {_decision},
              onSelectionChanged: (s) => setState(() => _decision = s.first),
            ),
            const SizedBox(height: 14),
            if (_decision == 'approved')
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: [IndianAmountFormatter()],
                decoration: InputDecoration(
                  labelText: l.sanctionedAmount,
                  prefixText: '₹ ',
                ),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: _decision == 'rejected' ? l.reason : l.noteOptional,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () {
            final amount = parseAmount(_amount.text);
            if (_decision == 'approved' && (amount == null || amount <= 0)) {
              setState(() => _error = l.enterSanctionedAmount);
              return;
            }
            if (_decision == 'rejected' && _note.text.trim().isEmpty) {
              setState(() => _error = l.reasonRequired);
              return;
            }
            Navigator.pop(context, {
              'decision': _decision,
              if (_decision == 'approved') 'sanctioned_amount': amount,
              'note': _note.text.trim(),
            });
          },
          child: Text(l.confirm),
        ),
      ],
    );
  }
}

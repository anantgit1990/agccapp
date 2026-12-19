import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

/// Customer screen 12: where each application stands, step by step.
class ApplicationTrackerScreen extends StatefulWidget {
  const ApplicationTrackerScreen({super.key, this.caseId});

  /// Opens on this application; defaults to the latest.
  final String? caseId;

  @override
  State<ApplicationTrackerScreen> createState() =>
      _ApplicationTrackerScreenState();
}

class _ApplicationTrackerScreenState extends State<ApplicationTrackerScreen> {
  late Future<List<CustomerCase>> _future = _load();
  late String? _selected = widget.caseId;

  Future<List<CustomerCase>> _load() async {
    final data =
        await context.read<ApiClient>().get('/api/customer/cases') as List;
    return [for (final c in data) CustomerCase.fromJson(c)];
  }

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    try {
      await _future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.applicationProgress)),
      body: SafeArea(
        child: FutureView<List<CustomerCase>>(
          future: _future,
          onRetry: _reload,
          onRefresh: _reload,
          builder: (context, cases) {
            if (cases.isEmpty) {
              return ListView(
                children: [
                  EmptyState(
                    icon: Icons.inbox_outlined,
                    message: l.noApplicationsYet,
                  ),
                ],
              );
            }
            final c = cases.firstWhere(
              (x) => x.id == _selected,
              orElse: () => cases.first,
            );
            return PageWidth(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  if (cases.length > 1) ...[
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final x in cases)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(x.caseNumber),
                                selected: x.id == c.id,
                                onSelected: (_) =>
                                    setState(() => _selected = x.id),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.requirement(c.requirement),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${c.caseNumber} · ${formatDate(c.createdAt)}',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (c.amount != null) ...[
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                inr(c.sanctionedAmount ?? c.amount!),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navyDark,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final (i, step) in c.progress.steps.indexed)
                    _StepRow(
                      label: l.customerStep(step.key),
                      state: step.state,
                      isLast: i == c.progress.steps.length - 1,
                    ),
                  const SizedBox(height: 12),
                  if (c.progress.closed == 'rejected' ||
                      c.progress.closed == 'withdrawn')
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        c.progress.closed == 'rejected'
                            ? l.applicationNotApproved
                            : l.applicationWithdrawn,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    )
                  else if (c.progress.etaDays != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.goldLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.schedule, color: AppColors.navy),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l.estimatedTimeline(
                                c.progress.etaDays![0],
                                c.progress.etaDays![1],
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (c.stage == 'disbursed')
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        l.disbursedMessage,
                        style: const TextStyle(color: AppColors.success),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.label,
    required this.state,
    required this.isLast,
  });

  final String label;
  final String state; // done | current | upcoming | stopped
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (Color color, Widget dot) = switch (state) {
      'done' => (
        AppColors.success,
        const Icon(Icons.check, size: 14, color: Colors.white),
      ),
      'current' => (
        AppColors.navy,
        const SizedBox(
          width: 8,
          height: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
      _ => (AppColors.border, const SizedBox.shrink()),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: state == 'upcoming' || state == 'stopped'
                      ? Colors.white
                      : color,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: dot,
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
              padding: const EdgeInsets.only(top: 2, bottom: 22),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: state == 'current'
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: state == 'upcoming' || state == 'stopped'
                            ? AppColors.muted
                            : AppColors.navyDark,
                      ),
                    ),
                  ),
                  if (state == 'current')
                    StatusPill(l.inProgress, tone: PillTone.info),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

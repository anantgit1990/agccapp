import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'document_checklist_screen.dart';
import 'onboarding/flow.dart';
import '../../widgets/responsive.dart';

/// Customer screen 7: indicative credit readiness score with what drives it and how to improve.
/// [steps] is set during onboarding.
class CreditReadinessScreen extends StatefulWidget {
  const CreditReadinessScreen({super.key, this.steps});

  final FlowSteps? steps;

  @override
  State<CreditReadinessScreen> createState() => _CreditReadinessScreenState();
}

class _CreditReadinessScreenState extends State<CreditReadinessScreen> {
  late Future<Readiness> _future = _load();

  Future<Readiness> _load() async => Readiness.fromJson(
    await context.read<ApiClient>().get('/api/customer/readiness'),
  );

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    try {
      await _future;
    } catch (_) {}
  }

  Future<void> _improve() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DocumentChecklistScreen(steps: widget.steps),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(
          title: widget.steps == null ? Text(l.creditReadiness) : null,
        ),
        body: SafeArea(
          child: FutureView<Readiness>(
            future: _future,
            onRetry: _reload,
            onRefresh: _reload,
            builder: (context, r) => PageWidth(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        if (widget.steps != null) ...[
                          widget.steps!.header(context, 'readiness'),
                          const SizedBox(height: 18),
                          Text(
                            l.creditReadiness,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                            child: Column(
                              children: [
                                Text(
                                  l.yourReadinessScore,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ScoreGauge(score: r.score),
                                const SizedBox(height: 8),
                                StatusPill(
                                  l.readinessBand(r.band),
                                  tone: r.score >= 70
                                      ? PillTone.success
                                      : r.score >= 50
                                      ? PillTone.warning
                                      : PillTone.danger,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l.parameter,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      l.score,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(),
                                for (final MapEntry(key: k, value: v)
                                    in r.parameters.entries)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(l.readinessParam(k)),
                                            ),
                                            Text(
                                              '$v',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: ScoreGauge.colorFor(v),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            3,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: v / 100,
                                            minHeight: 5,
                                            backgroundColor: AppColors.border,
                                            color: ScoreGauge.colorFor(v),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (r.tips.isNotEmpty) ...[
                          SectionHeader(l.howToImprove),
                          for (final tip in r.tips)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.lightbulb_outline,
                                    size: 18,
                                    color: AppColors.gold,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(l.readinessTip(tip))),
                                ],
                              ),
                            ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          l.readinessDisclaimer,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: FilledButton(
                      onPressed: _improve,
                      child: Text(l.improveMyScore),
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

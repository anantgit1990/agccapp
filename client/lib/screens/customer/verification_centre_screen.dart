import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/responsive.dart';
import 'document_checklist_screen.dart';

/// Customer screen 10: identity, business/income, banking and address verification status.
class VerificationCentreScreen extends StatefulWidget {
  const VerificationCentreScreen({super.key});

  @override
  State<VerificationCentreScreen> createState() =>
      _VerificationCentreScreenState();
}

class _VerificationCentreScreenState extends State<VerificationCentreScreen> {
  late Future<VerificationInfo> _future = _load();

  Future<VerificationInfo> _load() async => VerificationInfo.fromJson(
    await context.read<ApiClient>().get('/api/customer/verification'),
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
    return Scaffold(
      appBar: AppBar(title: Text(l.verificationCentre)),
      body: SafeArea(
        child: FutureView<VerificationInfo>(
          future: _future,
          onRetry: _reload,
          onRefresh: _reload,
          builder: (context, v) => PageWidth(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    children: [
                      for (final c in v.categories)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: StatusTile(
                              leading: CircleAvatar(
                                backgroundColor: StatusPill.colors(
                                  categoryTone(c.status),
                                ).$1,
                                foregroundColor: StatusPill.colors(
                                  categoryTone(c.status),
                                ).$2,
                                child: Icon(categoryIcon(c.key)),
                              ),
                              title: l.category(c.key),
                              subtitle: c.docTypes.map(l.docType).join(', '),
                              status: StatusPill(
                                l.categoryStatus(c.status),
                                tone: categoryTone(c.status),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.percentComplete(v.percent),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: v.percent / 100,
                          minHeight: 8,
                          backgroundColor: AppColors.border,
                          color: AppColors.gold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l.verificationExplainer,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (v.percent < 100)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: FilledButton(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DocumentChecklistScreen(),
                          ),
                        );
                        if (mounted) _reload();
                      },
                      child: Text(l.completeVerification),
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

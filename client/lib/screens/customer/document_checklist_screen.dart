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
import 'onboarding/flow.dart';
import 'upload_document_screen.dart';

/// Customer screen 8: which documents are needed and where each one stands.
/// During onboarding ([steps] set) it ends the flow with "Go to dashboard".
class DocumentChecklistScreen extends StatefulWidget {
  const DocumentChecklistScreen({super.key, this.steps});

  final FlowSteps? steps;

  @override
  State<DocumentChecklistScreen> createState() =>
      _DocumentChecklistScreenState();
}

class _DocumentChecklistScreenState extends State<DocumentChecklistScreen> {
  late Future<List<ChecklistItem>> _future = _load();

  Future<List<ChecklistItem>> _load() async {
    final data =
        await context.read<ApiClient>().get('/api/customer/documents') as List;
    return [for (final d in data) ChecklistItem.fromJson(d)];
  }

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    await _future.catchError((_) => <ChecklistItem>[]);
  }

  Future<void> _upload(String docType) async {
    final uploaded = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => UploadDocumentScreen(docType: docType)),
    );
    if (uploaded == true && mounted) {
      showSnack(context, AppLocalizations.of(context).documentUploaded);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final onboarding = widget.steps != null;
    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(title: onboarding ? null : Text(l.documentChecklist)),
        body: SafeArea(
          child: FutureView<List<ChecklistItem>>(
            future: _future,
            onRetry: _reload,
            onRefresh: _reload,
            builder: (context, items) {
              final next = items
                  .where((i) => i.status == 'pending' || i.status == 'rejected')
                  .firstOrNull;
              return PageWidth(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          if (onboarding) ...[
                            widget.steps!.header(context, 'documents'),
                            const SizedBox(height: 18),
                            Text(
                              l.documentChecklist,
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            l.checklistSubtitle,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                          const SizedBox(height: 14),
                          for (final item in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: StatusTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.neutralBg,
                                    foregroundColor: AppColors.navy,
                                    child: Icon(
                                      docIcon(item.docType),
                                      size: 20,
                                    ),
                                  ),
                                  title: l.docType(item.docType),
                                  subtitle:
                                      item.status == 'rejected' &&
                                          item.document!.reviewNote.isNotEmpty
                                      ? item.document!.reviewNote
                                      : item.document?.filename ??
                                            l.docHint(item.docType),
                                  subtitleColor: item.status == 'rejected'
                                      ? AppColors.danger
                                      : null,
                                  status: StatusPill(
                                    l.docStatus(item.status),
                                    tone: docStatusTone(item.status),
                                  ),
                                  // Verified documents are final; anything else can be (re)uploaded.
                                  onTap: item.status == 'verified'
                                      ? null
                                      : () => _upload(item.docType),
                                ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.lock_outline,
                                size: 16,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  l.documentsSecure,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        children: [
                          if (next != null)
                            FilledButton(
                              onPressed: () => _upload(next.docType),
                              child: Text(l.uploadDocuments),
                            ),
                          if (onboarding) ...[
                            const SizedBox(height: 8),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: () =>
                                  Navigator.of(context)
                                      .popUntil((r) => r.isFirst),
                              child: Text(l.goToDashboard),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

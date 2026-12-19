import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'case_actions.dart';
import 'document_review.dart';

/// Team screen 18: verify documents by category (identity, business/income, banking, address).
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, required this.caseId});

  final String caseId;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends CaseScreenState<VerificationScreen> {
  @override
  String get caseId => widget.caseId;

  final _remarks = TextEditingController();
  bool _filled = false;

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _review(CustomerDocument doc, String status, String note) async {
    await act(
      (api) => api.post('/api/team/documents/${doc.id}/review', {
        'status': status,
        'note': note,
      }),
    );
  }

  Future<void> _complete() async {
    final l = AppLocalizations.of(context);
    final ok = await act(
      (api) => api.post('/api/team/cases/$caseId/verification', {
        'remarks': _remarks.text.trim(),
        'complete': true,
      }),
      success: l.verificationCompleted,
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureView<CaseDetail>(
      future: future,
      onRetry: reload,
      builder: (context, c) {
        if (!_filled) {
          _filled = true;
          _remarks.text = c.verificationRemarks;
        }
        final categories = c.verification.categories;
        final allVerified = c.documents
            .where((d) => d.required)
            .every((d) => d.status == 'verified');
        return DefaultTabController(
          length: categories.length,
          child: Scaffold(
            appBar: AppBar(
              title: Text(l.verification),
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  for (final cat in categories)
                    Tab(
                      child: Row(
                        children: [
                          Text(l.category(cat.key)),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.circle,
                            size: 9,
                            color: StatusPill.colors(categoryTone(cat.status))
                                .$2,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            body: PageWidth(
              child: Column(
                children: [
                  Expanded(
                    child: TabBarView(
                      children: [
                        for (final cat in categories)
                          ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              DocumentReviewList(
                                items: [
                                  for (final t in cat.docTypes)
                                    ...c.documents.where((d) => d.docType == t),
                                ],
                                canReview: c.can('verification'),
                                busy: busy,
                                onReview: _review,
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _remarks,
                                maxLines: 3,
                                minLines: 2,
                                decoration: InputDecoration(
                                  labelText: l.remarks,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (c.verifiedAt != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: StatusPill(
                        l.verificationDone,
                        tone: PillTone.success,
                        icon: Icons.check,
                      ),
                    )
                  else if (c.can('verification') && c.stage == 'verification')
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Column(
                          children: [
                            if (!allVerified)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  l.verifyAllFirst,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            BusyButton(
                              label: l.markAsComplete,
                              busy: busy,
                              onPressed: allVerified ? _complete : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

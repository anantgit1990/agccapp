import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'case_actions.dart';

/// Rows of customer documents with view, and verify / reject for verification staff.
class DocumentReviewList extends StatelessWidget {
  const DocumentReviewList({
    super.key,
    required this.items,
    required this.canReview,
    required this.busy,
    required this.onReview,
  });

  final List<ChecklistItem> items;
  final bool canReview;
  final bool busy;

  /// (document, 'verified' | 'rejected', note)
  final Future<void> Function(CustomerDocument doc, String status, String note)
  onReview;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(docIcon(item.docType), color: AppColors.navy),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: Text(
                            l.docType(item.docType),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 2,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: StatusPill(
                              l.docStatus(item.status),
                              tone: docStatusTone(item.status),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.document case final doc?) ...[
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(left: 34),
                        child: Text(
                          '${doc.filename} · ${fileSize(doc.sizeBytes)} · ${formatDateTime(doc.createdAt)}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      if (doc.reviewNote.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 34, top: 2),
                          child: Text(
                            doc.reviewNote,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      Wrap(
                        alignment: WrapAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () => openDocument(
                              context,
                              '/api/team/documents/${doc.id}/file',
                              doc.filename,
                              doc.mimeType,
                            ),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                            ),
                            label: Text(l.view),
                          ),
                          if (canReview && doc.status != 'rejected')
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.danger,
                              ),
                              onPressed: busy
                                  ? null
                                  : () async {
                                      final note = await askNote(
                                        context,
                                        title: l.rejectDocument,
                                        label: l.rejectReasonForCustomer,
                                        required: true,
                                      );
                                      if (note != null) {
                                        await onReview(doc, 'rejected', note);
                                      }
                                    },
                              child: Text(l.reject),
                            ),
                          if (canReview && doc.status != 'verified')
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => onReview(doc, 'verified', ''),
                              child: Text(l.verify),
                            ),
                        ],
                      ),
                    ] else
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 34,
                          top: 4,
                          bottom: 4,
                        ),
                        child: Text(
                          l.notUploadedYet,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

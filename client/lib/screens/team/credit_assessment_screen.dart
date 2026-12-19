import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/case.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'case_actions.dart';
import '../../widgets/responsive.dart';

/// Team screen 17: credit assessment with Profile, Banking and Financials tabs.
class CreditAssessmentScreen extends StatefulWidget {
  const CreditAssessmentScreen({super.key, required this.caseId});

  final String caseId;

  @override
  State<CreditAssessmentScreen> createState() => _CreditAssessmentScreenState();
}

class _CreditAssessmentScreenState
    extends CaseScreenState<CreditAssessmentScreen> {
  @override
  String get caseId => widget.caseId;

  final _revenue = TextEditingController();
  final _balance = TextEditingController();
  final _emis = TextEditingController();
  final _remarks = TextEditingController();
  final Set<String> _flags = {};
  bool _filled = false;

  @override
  void dispose() {
    for (final c in [_revenue, _balance, _emis, _remarks]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(CaseDetail c) {
    if (_filled) return;
    _filled = true;
    String g(int? v) => v == null ? '' : groupedAmount(v);
    _revenue.text = g(c.monthlyRevenue);
    _balance.text = g(c.avgBankBalance);
    _emis.text = g(c.existingEmis);
    _remarks.text = c.creditRemarks;
    _flags.addAll(c.riskFlags);
    for (final ctl in [_revenue, _emis]) {
      ctl.addListener(() => setState(() {}));
    }
  }

  Future<void> _save({required bool advance}) async {
    final l = AppLocalizations.of(context);
    final ok = await act(
      (api) => api.put('/api/team/cases/$caseId/assessment', {
        'monthly_revenue': parseAmount(_revenue.text),
        'avg_bank_balance': parseAmount(_balance.text),
        'existing_emis': parseAmount(_emis.text),
        'risk_flags': _flags.toList(),
        'credit_remarks': _remarks.text.trim(),
        'advance': advance,
      }),
      success: advance ? l.movedToVerification : l.saved,
    );
    if (ok && advance && mounted) Navigator.pop(context);
  }

  Widget _amountField(TextEditingController c, String label) => TextField(
    controller: c,
    keyboardType: TextInputType.number,
    inputFormatters: [IndianAmountFormatter()],
    decoration: InputDecoration(labelText: label, prefixText: '₹ '),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.creditAssessment),
          bottom: TabBar(
            tabs: [
              Tab(text: l.profile),
              Tab(text: l.banking),
              Tab(text: l.financials),
            ],
          ),
        ),
        body: FutureView<CaseDetail>(
          future: future,
          onRetry: reload,
          builder: (context, c) {
            _fill(c);
            final revenue = parseAmount(_revenue.text);
            final emis = parseAmount(_emis.text);
            final foir = revenue != null && revenue > 0 && emis != null
                ? emis * 100 / revenue
                : null;
            final p = c.profile;
            final bank = c.documents
                .where((d) => d.docType == 'bank_statement')
                .firstOrNull;

            return PageWidth(
              child: Column(
                children: [
                  Expanded(
                    child: TabBarView(
                      children: [
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  10,
                                  16,
                                  10,
                                ),
                                child: Column(
                                  children: [
                                    InfoRow(l.fullName, c.customerName),
                                    InfoRow(
                                      l.applicantTypeLabel,
                                      l.applicantType(p.applicantType),
                                    ),
                                    if (p.isBusiness)
                                      InfoRow(
                                        l.businessName,
                                        p.businessName ?? '—',
                                      ),
                                    InfoRow(
                                      l.requirementLabel,
                                      l.requirement(c.requirement),
                                    ),
                                    if (c.amount != null)
                                      InfoRow(
                                        l.amountRequested,
                                        inr(c.amount!),
                                      ),
                                    InfoRow(
                                      l.creditReadiness,
                                      '${c.readiness.score}/100',
                                    ),
                                    InfoRow(l.cibilScore, switch (c
                                        .creditScore) {
                                      null => l.cibilNotFetched,
                                      CreditScore(score: null) => l.cibilBand(
                                        'no_history',
                                      ),
                                      final s =>
                                        '${s.score} · ${formatDate(s.fetchedAt)}',
                                    }),
                                    InfoRow(l.abbShort, switch (c.bankCheck) {
                                      null => l.cibilNotFetched,
                                      BankCheck(abb: null) => l.abbUnderReview,
                                      final b =>
                                        '${inr(b.abb!)} · ${b.viaAccountAggregator ? l.abbVerifiedAa : l.abbFromStatement}',
                                    }),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (bank != null)
                              Card(
                                child: StatusTile(
                                  leading: const Icon(
                                    Icons.account_balance_outlined,
                                    color: AppColors.navy,
                                  ),
                                  title: l.docBankStatement,
                                  status: StatusPill(
                                    l.docStatus(bank.status),
                                    tone: docStatusTone(bank.status),
                                  ),
                                  onTap: bank.document == null
                                      ? null
                                      : () => openDocument(
                                          context,
                                          '/api/team/documents/${bank.document!.id}/file',
                                          bank.document!.filename,
                                          bank.document!.mimeType,
                                        ),
                                ),
                              ),
                            const SizedBox(height: 14),
                            _amountField(_balance, l.avgBankBalance),
                            const SizedBox(height: 14),
                            _amountField(_emis, l.existingEmis),
                          ],
                        ),
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _amountField(_revenue, l.monthlyRevenue),
                            const SizedBox(height: 8),
                            if (p.annualTurnover != null)
                              InfoRow(l.annualTurnover, inr(p.annualTurnover!)),
                            if (foir != null)
                              InfoRow(
                                l.emiToRevenue,
                                '${foir.toStringAsFixed(1)}%',
                              ),
                            SectionHeader(l.riskIndicators),
                            for (final f in riskFlags)
                              CheckboxListTile(
                                value: _flags.contains(f),
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                title: Text(l.riskFlag(f)),
                                secondary: Icon(
                                  Icons.warning_amber_rounded,
                                  color: _flags.contains(f)
                                      ? AppColors.danger
                                      : AppColors.border,
                                ),
                                onChanged: (v) => setState(
                                  () => v! ? _flags.add(f) : _flags.remove(f),
                                ),
                              ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _remarks,
                              maxLines: 4,
                              minLines: 2,
                              maxLength: 2000,
                              decoration: InputDecoration(labelText: l.remarks),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (c.can('assessment'))
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(50),
                                ),
                                onPressed: busy
                                    ? null
                                    : () => _save(advance: false),
                                child: Text(l.save),
                              ),
                            ),
                            if (c.stage == 'assessment') ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: BusyButton(
                                  label: l.saveAndNext,
                                  busy: busy,
                                  onPressed: () => _save(advance: true),
                                ),
                              ),
                            ],
                          ],
                        ),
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

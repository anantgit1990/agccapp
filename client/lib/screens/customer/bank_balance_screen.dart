import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/case.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'credit_readiness_screen.dart';
import 'lead_checks.dart';
import 'onboarding/flow.dart';
import '../../widgets/responsive.dart';

const _maxBytes = 10 * 1024 * 1024;

/// Customer onboarding step after the CIBIL score: Average Bank Balance (ABB) from real bank
/// data. The customer shares their bank data through an Account Aggregator (RBI's consent
/// framework, approved on the AA's own screen), or uploads a PDF statement as a fallback.
/// [steps] is set during onboarding.
///
/// With [lead], an agent or team member runs the check for the customer, who still consents
/// on their own phone: the Account Aggregator approval link is texted to them, and a statement
/// upload needs an OTP texted to them.
class BankBalanceScreen extends StatefulWidget {
  const BankBalanceScreen({super.key, this.steps, this.lead});

  final FlowSteps? steps;
  final LeadChecks? lead;

  @override
  State<BankBalanceScreen> createState() => _BankBalanceScreenState();
}

class _BankBalanceScreenState extends State<BankBalanceScreen> {
  late Future<BankCheck?> _future = _load();

  /// Set once a check finishes on this screen, so the result shows without reloading.
  BankCheck? _done;

  /// True while the customer picks another bank or method after a result.
  bool _changing = false;

  /// The AA consent in progress: its id, last status and the consent-screen URL (the
  /// customer's own; for a lead the link is texted to the customer instead).
  ({String id, String status, String? url})? _consent;
  Timer? _poll;
  bool _busy = false;
  String? _error;

  /// For a lead: the customer's name and masked mobile, from the server.
  ({String name, String phone})? _customer;

  /// Where the AA and statement requests go.
  String get _base => widget.lead?.path ?? '/api/customer/bank';
  String get _aaPath =>
      widget.lead == null ? '$_base/aa/consents' : '$_base/aa-consents';

  Future<BankCheck?> _load() async {
    final api = context.read<ApiClient>();
    final lead = widget.lead;
    if (lead != null) {
      final data = await api.get(lead.path);
      _customer = (name: data['customer_name'], phone: data['masked_phone']);
      final check = data['bank_check'];
      return check == null ? null : BankCheck.fromJson(check);
    }
    final data = await api.get('/api/customer/bank/abb');
    return data == null ? null : BankCheck.fromJson(data);
  }

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    try {
      await _future;
    } catch (_) {}
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// Shows the connect / upload options again; the previous result stays until a new one
  /// replaces it.
  void _setChanging(bool changing) {
    _poll?.cancel();
    _poll = null;
    setState(() {
      _changing = changing;
      _consent = null;
      _error = null;
    });
  }

  Future<void> _connectBank() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await context.read<ApiClient>().post(_aaPath);
      _consent = (id: data['id'], status: data['status'], url: data['url']);
      if (_consent!.url != null) await _openConsentScreen();
      await _refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openConsentScreen() async {
    final url = _consent?.url;
    if (url == null) return;
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      setState(() => _error = AppLocalizations.of(context).abbCouldNotOpen);
    }
  }

  /// Asks the server to move the consent along. Keeps polling while the customer approves on
  /// the AA screen and while the bank data is fetched.
  Future<void> _refresh() async {
    final consent = _consent;
    if (consent == null) return;
    try {
      final data = await context.read<ApiClient>().post(
        '$_aaPath/${consent.id}/refresh',
      );
      if (!mounted) return;
      final status = data['status'] as String;
      setState(() {
        _consent = (id: consent.id, status: status, url: consent.url);
        if (status == 'completed' && data['check'] != null) {
          _done = BankCheck.fromJson(data['check']);
          _changing = false;
        }
      });
      if (status == 'pending' || status == 'fetching') {
        _poll ??= Timer.periodic(const Duration(seconds: 4), (_) => _refresh());
      } else {
        _poll?.cancel();
        _poll = null;
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _uploadStatement() async {
    final l = AppLocalizations.of(context);
    const group = XTypeGroup(
      label: 'PDF',
      extensions: ['pdf'],
      mimeTypes: ['application/pdf'],
      uniformTypeIdentifiers: ['com.adobe.pdf'],
    );
    final file = await openFile(acceptedTypeGroups: const [group]);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > _maxBytes) {
      setState(() => _error = l.fileTooLarge);
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    Future<BankCheck> upload(Map<String, Object> fields) async =>
        BankCheck.fromJson(
          await api.postMultipart(
            '$_base/statement',
            fields: fields,
            files: {'file': (bytes: bytes, filename: file.name)},
          ),
        );
    try {
      final lead = widget.lead;
      final check = lead == null
          ? await upload(const {})
          : await withCustomerConsent<BankCheck>(
              context,
              lead: lead,
              purpose: 'bank_statement',
              submit: (id, otp) =>
                  upload({'consent_request_id': id, 'otp': otp}),
            );
      if (check != null && mounted) {
        _poll?.cancel();
        _poll = null;
        setState(() {
          _consent = null;
          _done = check;
          _changing = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _continue() {
    _poll?.cancel();
    if (widget.lead != null || widget.steps == null) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreditReadinessScreen(steps: widget.steps),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BrandSplit(
      headline: l.tagline,
      child: Scaffold(
        appBar: AppBar(title: widget.steps == null ? Text(l.abbTitle) : null),
        body: SafeArea(
          child: FutureView<BankCheck?>(
            future: _future,
            onRetry: _reload,
            builder: (context, saved) {
              final last = _done ?? saved;
              final check = _changing ? null : last;
              return PageWidth(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          if (widget.steps != null) ...[
                            widget.steps!.header(context, 'abb'),
                            const SizedBox(height: 18),
                            Text(
                              l.abbTitle,
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          if (_customer case final c?)
                            LeadCustomerBanner(
                              name: c.name,
                              maskedPhone: c.phone,
                              note: l.abbAssistedNote,
                            )
                          else
                            Text(
                              l.abbIntro,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          const SizedBox(height: 14),
                          if (check != null)
                            _AbbResult(
                              check: check,
                              onChange: () => _setChanging(true),
                            )
                          else
                            ..._options(l),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: check != null
                          ? FilledButton(
                              onPressed: _continue,
                              child: Text('${l.continueLabel}  →'),
                            )
                          : last != null
                          ? TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _setChanging(false),
                              child: Text(l.cibilKeepPrevious),
                            )
                          : TextButton(
                              onPressed: _busy ? null : _continue,
                              child: Text(l.cibilSkip),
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

  List<Widget> _options(AppLocalizations l) {
    final consent = _consent;
    final waiting =
        consent != null &&
        (consent.status == 'pending' || consent.status == 'fetching');
    final failed =
        consent != null &&
        (consent.status == 'rejected' || consent.status == 'failed');
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.infoBg,
                    foregroundColor: AppColors.info,
                    child: Icon(Icons.account_balance_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l.abbAaTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  StatusPill(l.abbRecommended, tone: PillTone.gold),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _customer == null ? l.abbAaBody : l.abbAaBodyAssisted,
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              if (waiting) ...[
                Row(
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        consent.status == 'fetching'
                            ? l.abbFetching
                            : _customer != null
                            ? l.abbLinkSent(_customer!.phone)
                            : l.abbWaitingApproval,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (consent.status == 'pending' && consent.url != null)
                  OutlinedButton(
                    onPressed: _openConsentScreen,
                    child: Text(l.abbOpenConsentAgain),
                  ),
              ] else ...[
                if (failed) ...[
                  Text(
                    consent.status == 'rejected'
                        ? l.abbConsentRejected
                        : l.abbFetchFailed,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                  const SizedBox(height: 10),
                ],
                BusyButton(
                  label: l.abbConnectBank,
                  busy: _busy,
                  onPressed: _connectBank,
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: const CircleAvatar(
            backgroundColor: AppColors.goldLight,
            foregroundColor: AppColors.navy,
            child: Icon(Icons.picture_as_pdf_outlined),
          ),
          title: Text(
            l.abbUploadTitle,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            _customer == null ? l.abbUploadBody : l.abbUploadBodyAssisted,
          ),
          trailing: const Icon(Icons.upload_file_outlined),
          onTap: _busy ? null : _uploadStatement,
        ),
      ),
    ];
  }
}

class _AbbResult extends StatelessWidget {
  const _AbbResult({required this.check, required this.onChange});

  final BankCheck check;
  final VoidCallback onChange;

  static final _month = DateFormat('MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final peak = check.monthly.fold<int>(1, (m, e) => e.abb > m ? e.abb : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(
              children: [
                Text(
                  l.abbYourAbb,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 8),
                if (check.abb != null)
                  Text(
                    inr(check.abb!),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyDark,
                    ),
                  )
                else
                  Text(l.abbPendingReview, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                StatusPill(
                  check.viaAccountAggregator
                      ? l.abbVerifiedAa
                      : check.abb == null
                      ? l.abbUnderReview
                      : l.abbFromStatement,
                  tone: check.viaAccountAggregator
                      ? PillTone.success
                      : check.abb == null
                      ? PillTone.warning
                      : PillTone.info,
                  icon: check.viaAccountAggregator
                      ? Icons.verified_outlined
                      : null,
                ),
                if (check.periodFrom != null && check.periodTo != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    l.abbPeriod(
                      formatDate(check.periodFrom!),
                      formatDate(check.periodTo!),
                    ),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: onChange,
          icon: const Icon(Icons.swap_horiz_rounded),
          label: Text(l.abbChangeSource),
        ),
        if (check.monthly.isNotEmpty) ...[
          SectionHeader(l.abbMonthly),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  for (final m in check.monthly)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _month.format(
                                    DateTime.parse('${m.month}-01'),
                                  ),
                                ),
                              ),
                              Text(
                                inr(m.abb),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: m.abb / peak,
                              minHeight: 5,
                              backgroundColor: AppColors.border,
                              color: AppColors.navyLight,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l.abbCredits(inr(m.credits)),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (check.accounts.isNotEmpty) ...[
          SectionHeader(l.abbAccounts),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(
                children: [
                  for (final a in check.accounts) InfoRow(a.bank, a.masked),
                ],
              ),
            ),
          ),
        ],
        if (check.provider == 'sandbox') ...[
          const SizedBox(height: 10),
          Text(
            l.abbSandboxNotice,
            style: const TextStyle(color: AppColors.warning, fontSize: 12),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          l.abbDisclaimer,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

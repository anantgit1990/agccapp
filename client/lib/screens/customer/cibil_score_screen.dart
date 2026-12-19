import 'package:flutter/gestures.dart';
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
import '../agent/onboarding/sections.dart' show UpperAlnumFormatter;
import '../agent/onboarding/validators.dart';
import 'bank_balance_screen.dart';
import 'lead_checks.dart';
import 'onboarding/flow.dart';
import '../../widgets/responsive.dart';

/// Customer onboarding step after the finance requirement: fetches the customer's CIBIL score
/// by soft pull (PAN, name and gender, with explicit consent) and shows it on a 300–900 gauge.
/// A soft pull does not affect the customer's score. [steps] is set during onboarding.
///
/// With [lead], an agent or team member runs the check for the customer. The customer consents
/// on their own phone: an OTP is texted to them, and the score is fetched only once they read it
/// out. [continueToBankBalance] then goes on to the bank balance check instead of closing.
class CibilScoreScreen extends StatefulWidget {
  const CibilScoreScreen({
    super.key,
    this.steps,
    this.lead,
    this.continueToBankBalance = false,
  });

  final FlowSteps? steps;
  final LeadChecks? lead;
  final bool continueToBankBalance;

  @override
  State<CibilScoreScreen> createState() => _CibilScoreScreenState();
}

class _CibilScoreScreenState extends State<CibilScoreScreen> {
  late Future<CreditScore?> _future = _load();

  final _formKey = GlobalKey<FormState>();
  final _pan = TextEditingController();
  final _name = TextEditingController();
  late final _consentTap = TapGestureRecognizer()..onTap = _showConsent;
  String? _gender;
  bool _consent = false;
  bool _busy = false;
  String? _error;

  /// Set once the customer has fetched a score on this screen, so the result shows without
  /// reloading.
  CreditScore? _fetched;

  /// True while the customer changes their details after a score was fetched.
  bool _editing = false;

  /// For a lead: the customer's name and masked mobile, from the server.
  ({String name, String phone})? _customer;

  bool get _assisted => widget.lead != null;

  Future<CreditScore?> _load() async {
    final api = context.read<ApiClient>();
    final lead = widget.lead;
    if (lead != null) {
      final data = await api.get(lead.path);
      _customer = (name: data['customer_name'], phone: data['masked_phone']);
      if (_name.text.isEmpty) _name.text = data['customer_name'] ?? '';
      final score = data['credit_score'];
      return score == null ? null : CreditScore.fromJson(score);
    }
    final results = await Future.wait([
      api.get('/api/customer/credit-score'),
      api.get('/api/customer/profile'),
    ]);
    if (_name.text.isEmpty) _name.text = results[1]['full_name'] ?? '';
    return results[0] == null ? null : CreditScore.fromJson(results[0]);
  }

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    try {
      await _future;
    } catch (_) {}
  }

  @override
  void dispose() {
    _pan.dispose();
    _name.dispose();
    _consentTap.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final details = {
      'pan': compactUpper(_pan.text),
      'full_name': _name.text.trim(),
      'gender': _gender,
    };
    final api = context.read<ApiClient>();
    try {
      final lead = widget.lead;
      final CreditScore? score;
      if (lead == null) {
        score = CreditScore.fromJson(
          await api.post('/api/customer/credit-score', {
            ...details,
            'consent': _consent,
          }),
        );
      } else {
        score = await withCustomerConsent<CreditScore>(
          context,
          lead: lead,
          purpose: 'credit_score',
          submit: (id, otp) async => CreditScore.fromJson(
            await api.post('${lead.path}/credit-score', {
              ...details,
              'consent_request_id': id,
              'otp': otp,
            }),
          ),
        );
      }
      if (score != null && mounted) {
        setState(() {
          _fetched = score;
          _editing = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Back to the form, prefilled with the last pull's name and gender. The full PAN is not
  /// kept on the device, so it is entered again; consent is given again for the new pull.
  void _edit(CreditScore score) {
    setState(() {
      _editing = true;
      _name.text = score.name;
      _pan.clear();
      _gender = score.gender;
      _consent = false;
      _error = null;
    });
  }

  void _continue() {
    if (widget.lead != null && widget.continueToBankBalance) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => BankBalanceScreen(lead: widget.lead)),
      );
      return;
    }
    if (widget.steps == null) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BankBalanceScreen(steps: widget.steps)),
    );
  }

  void _showConsent() {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Text(
                l.cibilConsentTitle,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(l.cibilConsentBody, style: const TextStyle(height: 1.45)),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.okGotIt),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BrandSplit(
      headline: l.tagline,
      child: Scaffold(
        appBar: AppBar(title: widget.steps == null ? Text(l.cibilScore) : null),
        body: SafeArea(
          child: FutureView<CreditScore?>(
            future: _future,
            onRetry: _reload,
            builder: (context, saved) {
              final last = _fetched ?? saved;
              final score = _editing ? null : last;
              return PageWidth(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          if (widget.steps != null) ...[
                            widget.steps!.header(context, 'cibil'),
                            const SizedBox(height: 18),
                            Text(
                              l.cibilScore,
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          if (_customer case final c?) ...[
                            LeadCustomerBanner(
                              name: c.name,
                              maskedPhone: c.phone,
                              note: l.cibilAssistedNote,
                            ),
                            const SizedBox(height: 12),
                          ] else ...[
                            Text(
                              l.cibilIntro,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                            const SizedBox(height: 12),
                          ],
                          _SoftPullNote(text: l.cibilSoftPullNote),
                          const SizedBox(height: 14),
                          if (score == null)
                            _form(l)
                          else
                            _ScoreCard(
                              score: score,
                              onEdit: () => _edit(score),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: score == null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                BusyButton(
                                  label: _assisted
                                      ? l.sendOtpToCustomer
                                      : l.cibilCheckScore,
                                  busy: _busy,
                                  onPressed:
                                      (_assisted || _consent) && _gender != null
                                      ? _fetch
                                      : null,
                                ),
                                const SizedBox(height: 4),
                                if (last != null)
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => setState(() {
                                            _editing = false;
                                            _error = null;
                                          }),
                                    child: Text(l.cibilKeepPrevious),
                                  )
                                else
                                  TextButton(
                                    onPressed: _busy ? null : _continue,
                                    child: Text(l.cibilSkip),
                                  ),
                              ],
                            )
                          : FilledButton(
                              onPressed: _continue,
                              child: Text('${l.continueLabel}  →'),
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

  Widget _form(AppLocalizations l) {
    final scheme = Theme.of(context).colorScheme;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _pan,
            enabled: !_busy,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [UpperAlnumFormatter(10)],
            style: const TextStyle(letterSpacing: 1.2),
            decoration: InputDecoration(
              labelText: l.panNumber,
              hintText: 'ABCDE1234F',
              prefixIcon: const Icon(Icons.badge_outlined),
            ),
            validator: (v) => isValidPan(v ?? '') ? null : l.panInvalid,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _name,
            enabled: !_busy,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l.panName,
              prefixIcon: const Icon(Icons.person_outline),
            ),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? l.cibilNameRequired : null,
          ),
          const SizedBox(height: 16),
          Text(
            l.cibilGender,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final g in const ['male', 'female', 'other'])
                ChoiceChip(
                  label: Text(l.gender(g)),
                  selected: _gender == g,
                  onSelected: _busy ? null : (_) => setState(() => _gender = g),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (!_assisted)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: '${l.cibilConsent} ',
                        children: [
                          TextSpan(
                            text: l.viewConsent,
                            style: TextStyle(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                            recognizer: _consentTap,
                          ),
                        ],
                      ),
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                  Switch(
                    value: _consent,
                    onChanged: _busy
                        ? null
                        : (v) => setState(() => _consent = v),
                  ),
                ],
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: TextStyle(color: scheme.error)),
          ],
        ],
      ),
    );
  }
}

class _SoftPullNote extends StatelessWidget {
  const _SoftPullNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.infoBg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          size: 20,
          color: AppColors.info,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.info, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.score, required this.onEdit});

  final CreditScore score;
  final VoidCallback onEdit;

  static (Color, PillTone) _tone(String band) => switch (band) {
    'excellent' || 'good' => (AppColors.success, PillTone.success),
    'fair' => (AppColors.warning, PillTone.warning),
    'poor' => (AppColors.danger, PillTone.danger),
    _ => (AppColors.muted, PillTone.neutral),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (color, tone) = _tone(score.band);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(
              children: [
                Text(
                  l.cibilYourScore,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                if (score.score != null)
                  ScoreGauge(
                    score: score.score!,
                    min: score.minScore,
                    max: score.maxScore,
                    color: color,
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(l.cibilNoHistory, textAlign: TextAlign.center),
                  ),
                const SizedBox(height: 8),
                StatusPill(l.cibilBand(score.band), tone: tone),
                if (score.score != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${score.minScore}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '${score.maxScore}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.cibilDetailsUsed,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(l.cibilEditDetails),
                    ),
                  ],
                ),
                InfoRow(l.panName, score.name),
                InfoRow(l.panNumber, '••••••${score.panLast4}'),
                InfoRow(l.cibilFetchedOn, formatDateTime(score.fetchedAt)),
                if (score.reference != null)
                  InfoRow(l.cibilReference, score.reference!),
              ],
            ),
          ),
        ),
        if (score.provider == 'sandbox') ...[
          const SizedBox(height: 10),
          Text(
            l.cibilSandboxNotice,
            style: const TextStyle(color: AppColors.warning, fontSize: 12),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          l.cibilDisclaimer,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

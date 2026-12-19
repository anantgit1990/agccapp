import 'dart:math';

import 'package:flutter/material.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/labels.dart';
import '../../../models/case.dart';
import '../../../theme.dart';
import '../../../utils/format.dart';
import '../../../widgets/common.dart';
import '../../../widgets/responsive.dart';
import 'flow.dart';
import 'requirement_flow.dart';

const _minAmount = 100000; // ₹1 lakh
const _maxAmount = 100000000; // ₹10 crore

/// Customer screen 6: "How much funding do you need?" and its purpose. For non-funding
/// requirements (credit assessment, verification, operations support) it asks for details.
class FinanceRequirementScreen extends StatefulWidget {
  const FinanceRequirementScreen({
    super.key,
    required this.requirement,
    required this.onSubmit,
    required this.submitLabel,
    this.steps,
    this.consentNote,
  });

  final String requirement;

  /// How the configured requirement is submitted (customer case vs. staff/agent lead).
  final RequirementSubmit onSubmit;

  /// Label for the primary button.
  final String submitLabel;

  /// Onboarding step header; null when there is no step progression (lead flows).
  final FlowSteps? steps;

  /// Optional note shown under the button (e.g. the lead-consent disclaimer).
  final String? consentNote;

  @override
  State<FinanceRequirementScreen> createState() =>
      _FinanceRequirementScreenState();
}

class _FinanceRequirementScreenState extends State<FinanceRequirementScreen> {
  final _amount = TextEditingController(text: groupedAmount(2500000));
  final _notes = TextEditingController();
  String? _purpose;
  bool _busy = false;
  String? _error;

  bool get _funded => isFundedRequirement(widget.requirement);

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  // The slider is logarithmic so both ₹1 lakh and ₹10 crore are easy to reach.
  double _toSlider(int amount) =>
      (log(amount.clamp(_minAmount, _maxAmount) / _minAmount) /
      log(_maxAmount / _minAmount));
  int _fromSlider(double v) {
    final raw = _minAmount * pow(_maxAmount / _minAmount, v);
    final step = raw >= 1e7
        ? 1000000
        : raw >= 1e6
        ? 100000
        : 50000;
    return ((raw / step).round() * step).toInt();
  }

  String? _amountError(AppLocalizations l) {
    final a = parseAmount(_amount.text);
    if (a == null || a < 10000) return l.amountTooSmall;
    if (a > 1000000000) return l.amountTooLarge;
    return null;
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (_funded && (_amountError(l) != null || _purpose == null)) {
      setState(
        () => _error = _purpose == null ? l.selectPurpose : _amountError(l),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        context,
        requirement: widget.requirement,
        amount: _funded ? parseAmount(_amount.text) : null,
        purpose: _funded ? _purpose : null,
        businessType: null,
        notes: _notes.text.trim(),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final amount = parseAmount(_amount.text) ?? _minAmount;

    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: PageWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      if (widget.steps != null) ...[
                        widget.steps!.header(context, 'finance'),
                        const SizedBox(height: 18),
                      ],
                      Text(
                        _funded
                            ? l.financeTitle
                            : l.requirement(widget.requirement),
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _funded ? l.howMuchFunding : l.tellUsMore,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 16),
                      if (_funded) ...[
                        TextField(
                          controller: _amount,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            IndianAmountFormatter(maxDigits: 10),
                          ],
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyDark,
                          ),
                          decoration: InputDecoration(
                            prefixText: '₹ ',
                            prefixStyle: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                            helperText: inrCompact(amount),
                            errorText: _amountError(l),
                          ),
                        ),
                        Slider(
                          value: _toSlider(amount),
                          activeColor: AppColors.gold,
                          onChanged: _busy
                              ? null
                              : (v) => _amount.text = groupedAmount(
                                  _fromSlider(v),
                                ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              inrCompact(_minAmount),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              inrCompact(_maxAmount),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          l.purposeOfFunding,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ResponsiveGrid(
                          minTileWidth: 140,
                          maxColumns: 3,
                          children: [
                            for (final p in purposes)
                              _PurposeTile(
                                icon: purposeIcon(p),
                                label: l.purpose(p),
                                selected: _purpose == p,
                                onTap: () => setState(() {
                                  _purpose = p;
                                  _error = null;
                                }),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextField(
                        controller: _notes,
                        maxLines: _funded ? 2 : 5,
                        minLines: _funded ? 1 : 3,
                        maxLength: 1000,
                        decoration: InputDecoration(
                          labelText: _funded
                              ? l.anythingElse
                              : l.describeRequirement,
                        ),
                      ),
                      if (_error != null)
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BusyButton(
                        label: widget.submitLabel,
                        busy: _busy,
                        onPressed: _submit,
                      ),
                      if (widget.consentNote != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.consentNote!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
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

class _PurposeTile extends StatelessWidget {
  const _PurposeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.goldLight : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.gold : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.navy),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

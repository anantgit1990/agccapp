import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/labels.dart';
import '../../../models/product_content.dart';
import '../../../theme.dart';
import '../../../utils/format.dart';
import '../../../widgets/common.dart';
import '../../../widgets/responsive.dart';
import 'flow.dart';
import 'requirement_flow.dart';

const _minAmount = 100000; // ₹1 lakh
const _maxAmount = 100000000; // ₹10 crore

/// Branded intake screen for a specific product (the "Product" requirement group).
///
/// Two layouts share this screen: a legacy layout (amount + purpose grid + optional
/// collateral + business details), and a declarative layout driven by [ProductContent.sections]
/// for richer, configurable products like LAP. Used in place of the generic finance screen when
/// the chosen requirement has a [ProductContent]. Shared by the customer, agent and staff flows.
class ProductIntakeScreen extends StatefulWidget {
  const ProductIntakeScreen({
    super.key,
    required this.requirement,
    required this.onSubmit,
    required this.submitLabel,
    this.steps,
    this.businessType,
    this.consentNote,
  });

  final String requirement;

  /// How the configured requirement is submitted (customer case vs. staff/agent lead).
  final RequirementSubmit onSubmit;

  /// Label for the primary button (e.g. "Proceed to Next →" or "Submit lead").
  final String submitLabel;

  /// Onboarding step header; null when there is no step progression (lead flows).
  final FlowSteps? steps;

  /// Business type already known (e.g. entered earlier), used to pre-select the dropdown.
  final String? businessType;

  /// Optional note shown under the button (e.g. the lead-consent disclaimer).
  final String? consentNote;

  @override
  State<ProductIntakeScreen> createState() => _ProductIntakeScreenState();
}

class _ProductIntakeScreenState extends State<ProductIntakeScreen> {
  final _amount = TextEditingController(text: groupedAmount(2500000));
  final _notes = TextEditingController();

  // Legacy layout state.
  String? _purpose;
  String? _collateral;
  final _vintage = TextEditingController();
  final _turnover = TextEditingController();
  String? _businessType;
  List<String> _businessTypes = [];
  bool _loadingTypes = false;
  bool _typesError = false;

  // Declarative layout state.
  final Map<String, TextEditingController> _textCtrls = {};
  final Map<String, String?> _fieldValues = {};
  final Map<String, ProductField> _fieldByKey = {};
  Map<String, List<String>> _options = {};
  bool _loadingOptions = false;
  bool _optionsError = false;
  final Set<String> _optionalOn = {};
  Map<String, dynamic>? _profile;
  Map<String, double> _rates = {};

  bool _busy = false;
  String? _error;

  ProductContent get _content => productContents[widget.requirement]!;
  List<ProductSection>? get _sections => _content.sections;

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
    _businessType = widget.businessType;
    if (_sections != null) {
      for (final sec in _sections!) {
        for (final f in sec.fields) {
          _fieldByKey[f.key] = f;
          if (f.kind == ProductFieldKind.text ||
              f.kind == ProductFieldKind.number) {
            _textCtrls[f.key] = TextEditingController();
          }
        }
      }
      final needsProfile = _sections!.any(
        (s) => s.fields.any((f) => f.kind == ProductFieldKind.profileSummary),
      );
      final needsRates = _sections!.any(
        (s) => s.fields.any((f) => f.kind == ProductFieldKind.emi),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadOptions();
        if (needsProfile) _loadProfile();
        if (needsRates) _loadRates();
      });
    } else if (_content.showBusinessType) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadBusinessTypes());
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    _vintage.dispose();
    _turnover.dispose();
    for (final c in _textCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadBusinessTypes() async {
    setState(() {
      _loadingTypes = true;
      _typesError = false;
    });
    try {
      final data = await context.read<ApiClient>().get(
        '/api/lookups/business-types',
      );
      final names = [
        for (final item in (data as List)) (item as Map)['name'] as String,
      ];
      if (!mounted) return;
      setState(() {
        _businessTypes = names;
        if (!_businessTypes.contains(_businessType)) _businessType = null;
        _loadingTypes = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingTypes = false;
          _typesError = true;
        });
      }
    }
  }

  Future<void> _loadOptions() async {
    final categories = <String>{
      for (final sec in _sections!)
        for (final f in sec.fields)
          if (f.kind == ProductFieldKind.config && f.category != null)
            f.category!,
    };
    setState(() {
      _loadingOptions = true;
      _optionsError = false;
    });
    try {
      final api = context.read<ApiClient>();
      final entries = await Future.wait(
        categories.map((c) async {
          final data = await api.get(
            '/api/lookups/config-options',
            query: {'category': c},
          );
          return MapEntry(c, [
            for (final e in (data as List)) (e as Map)['name'] as String,
          ]);
        }),
      );
      if (!mounted) return;
      setState(() {
        _options = Map.fromEntries(entries);
        _loadingOptions = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingOptions = false;
          _optionsError = true;
        });
      }
    }
  }

  // Best-effort: the applicant's own profile/KYC data, shown read-only instead of re-entering
  // it. For a staff/agent lead there is no customer session, so this simply stays null.
  Future<void> _loadProfile() async {
    try {
      final data = await context.read<ApiClient>().get('/api/customer/profile');
      if (!mounted) return;
      setState(() {
        _profile = Map<String, dynamic>.from(data as Map);
        // Pre-fill applicant inputs (name/mobile/email) from the known profile.
        for (final sec in _sections!) {
          for (final f in sec.fields) {
            final ctrl = _textCtrls[f.key];
            if (f.prefillKey != null && ctrl != null && ctrl.text.isEmpty) {
              final v = _profile![f.prefillKey];
              if (v is String && v.isNotEmpty) ctrl.text = v;
            }
          }
        }
      });
    } catch (_) {
      // No customer profile available (e.g. a lead); the card shows a note instead.
    }
  }

  // Per-product interest rates, configured by admin, used for the EMI estimate.
  Future<void> _loadRates() async {
    try {
      final data = await context.read<ApiClient>().get(
        '/api/lookups/product-rates',
      );
      if (!mounted) return;
      setState(() {
        _rates = {
          for (final e in (data as List))
            (e as Map)['requirement'] as String: (e['annual_rate_pct'] as num)
                .toDouble(),
        };
      });
    } catch (_) {
      // No rate available: the EMI field shows '—' rather than guessing one.
    }
  }

  bool _sectionEnabled(ProductSection sec) =>
      !sec.optional || _optionalOn.contains(sec.titleKey);

  /// Approximate monthly instalment for [principal] over a tenure parsed from [tenureStr]
  /// (its largest year figure) at [annualRatePct]. Null until a tenure is chosen.
  int? _emi(int principal, String? tenureStr, double annualRatePct) {
    if (tenureStr == null) return null;
    final years = RegExp(r'\d+')
        .allMatches(tenureStr)
        .map((m) => int.parse(m.group(0)!))
        .fold<int>(0, max);
    if (years <= 0) return null;
    final n = years * 12;
    final r = annualRatePct / 12 / 100;
    if (r == 0) return (principal / n).round();
    final f = pow(1 + r, n);
    return (principal * r * f / (f - 1)).round();
  }

  // Logarithmic slider so both ₹1 lakh and ₹10 crore are easy to reach.
  double _toSlider(int amount) =>
      log(amount.clamp(_minAmount, _maxAmount) / _minAmount) /
      log(_maxAmount / _minAmount);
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

  // A field is visible when its dependency holds one of the expected values AND the dependency
  // field is itself visible (so a dependency chain, e.g. occupation → self-employed category →
  // applicant type, hides cleanly).
  bool _fieldVisible(ProductField f) {
    if (f.dependsOnKey == null) return true;
    final parent = _fieldByKey[f.dependsOnKey];
    if (parent != null && !_fieldVisible(parent)) return false;
    final value = _fieldValues[f.dependsOnKey];
    if (f.dependsOnExcludedValues.isNotEmpty) {
      return value != null && !f.dependsOnExcludedValues.contains(value);
    }
    return f.dependsOnValues.contains(value);
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (_amountError(l) != null) {
      setState(() => _error = null); // Shown inline under the amount box.
      return;
    }
    if (!(_sections != null ? _validateDeclarative(l) : _validateLegacy(l)))
      return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_sections != null) {
        await _submitDeclarative();
      } else {
        await _submitLegacy();
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _validateLegacy(AppLocalizations l) {
    if (_purpose == null) {
      setState(() => _error = l.selectPurpose);
      return false;
    }
    if (_content.collateralTypes.isNotEmpty && _collateral == null) {
      setState(() => _error = l.selectCollateral);
      return false;
    }
    if (_content.showBusinessType && _businessType == null) {
      setState(() => _error = l.selectBusinessType);
      return false;
    }
    return true;
  }

  Future<void> _submitLegacy() async {
    final vintage = _vintage.text.trim();
    await widget.onSubmit(
      context,
      requirement: widget.requirement,
      amount: parseAmount(_amount.text),
      purpose: _purpose,
      collateralType: _content.collateralTypes.isNotEmpty ? _collateral : null,
      businessType: _content.showBusinessType ? _businessType : null,
      businessVintage: _content.showBusinessDetails && vintage.isNotEmpty
          ? vintage
          : null,
      annualTurnover: _content.showBusinessDetails
          ? parseAmount(_turnover.text)
          : null,
      notes: _content.showNotes ? _notes.text.trim() : '',
    );
  }

  bool _validateDeclarative(AppLocalizations l) {
    for (final sec in _sections!) {
      if (!_sectionEnabled(sec)) continue;
      for (final f in sec.fields) {
        if (!_fieldVisible(f) || !f.required) continue;
        final ok = switch (f.kind) {
          ProductFieldKind.grid ||
          ProductFieldKind.config => _fieldValues[f.key] != null,
          ProductFieldKind.number =>
            parseAmount(_textCtrls[f.key]!.text) != null,
          ProductFieldKind.text => _textCtrls[f.key]!.text.trim().isNotEmpty,
          ProductFieldKind.amount ||
          ProductFieldKind.emi ||
          ProductFieldKind.profileSummary => true,
        };
        if (!ok) {
          setState(() => _error = l.completeHighlighted);
          return false;
        }
      }
    }
    return true;
  }

  Future<void> _submitDeclarative() async {
    final details = <String, Object?>{};
    String? collateral;
    String? vintage;
    int? turnover;
    for (final sec in _sections!) {
      if (!_sectionEnabled(sec)) continue;
      for (final f in sec.fields) {
        if (!_fieldVisible(f)) continue;
        if (f.kind == ProductFieldKind.amount ||
            f.kind == ProductFieldKind.emi ||
            f.kind == ProductFieldKind.profileSummary) {
          continue;
        }
        switch (f.key) {
          case 'property_type':
            collateral = _fieldValues[f.key];
          case 'business_vintage':
            final v = _textCtrls[f.key]!.text.trim();
            vintage = v.isEmpty ? null : v;
          case 'annual_turnover':
            turnover = parseAmount(_textCtrls[f.key]!.text);
          default:
            final value = switch (f.kind) {
              ProductFieldKind.config ||
              ProductFieldKind.grid => _fieldValues[f.key],
              ProductFieldKind.number => parseAmount(_textCtrls[f.key]!.text),
              ProductFieldKind.text =>
                _textCtrls[f.key]!.text.trim().isEmpty
                    ? null
                    : _textCtrls[f.key]!.text.trim(),
              ProductFieldKind.amount ||
              ProductFieldKind.emi ||
              ProductFieldKind.profileSummary => null,
            };
            if (value != null) details[f.detailKey ?? f.key] = value;
        }
      }
    }
    await widget.onSubmit(
      context,
      requirement: widget.requirement,
      amount: parseAmount(_amount.text),
      collateralType: collateral,
      businessVintage: vintage,
      annualTurnover: turnover,
      details: details.isEmpty ? null : details,
      notes: _content.showNotes ? _notes.text.trim() : '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final amount = parseAmount(_amount.text) ?? _minAmount;

    // Products whose sections include an amount field place the slider inside a section (e.g.
    // UCR's "Loan Details"); others get the default "Required Loan Amount" first section.
    final amountInSections =
        _sections != null &&
        _sections!.any(
          (s) => s.fields.any((f) => f.kind == ProductFieldKind.amount),
        );
    var section = 0;
    final children = <Widget>[
      if (widget.steps != null) ...[
        widget.steps!.header(context, 'finance'),
        const SizedBox(height: 14),
      ],
      _ProductHeader(requirement: widget.requirement),
      const SizedBox(height: 14),
      _FeatureStrip(features: _content.features),
    ];
    if (!amountInSections) {
      section = 1;
      children.addAll([
        const SizedBox(height: 22),
        _SectionTitle(index: '1', title: l.productLoanAmount),
        const SizedBox(height: 10),
        _amountBox(l, amount),
      ]);
    }

    if (_sections != null) {
      if (_optionsError) {
        children.add(_retryBanner(l, _loadOptions));
      }
      for (final sec in _sections!) {
        section++;
        children.addAll(_declarativeSection(l, section, sec));
      }
    } else {
      section = _legacySections(l, children, section);
    }

    if (_content.showNotes) {
      section++;
      children.addAll([
        const SizedBox(height: 22),
        _SectionTitle(index: '$section', title: l.additionalInfoTitle),
        const SizedBox(height: 2),
        Text(
          l.additionalInfoSubtitle,
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _notes,
          maxLines: 3,
          minLines: 2,
          maxLength: 500,
          decoration: InputDecoration(hintText: l.additionalInfoHint),
        ),
      ]);
    }

    if (_error != null) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      );
    }

    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              icon: const Icon(Icons.home_outlined),
              tooltip: l.homeAction,
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        ),
        body: SafeArea(
          child: PageWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: children,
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

  // ---- declarative layout ----

  List<Widget> _declarativeSection(
    AppLocalizations l,
    int section,
    ProductSection sec,
  ) {
    final enabled = _sectionEnabled(sec);
    final visible = enabled
        ? [
            for (final f in sec.fields)
              if (_fieldVisible(f)) f,
          ]
        : <ProductField>[];
    return [
      const SizedBox(height: 22),
      _SectionTitle(index: '$section', title: productText(l, sec.titleKey)),
      if (sec.subtitleKey != null) ...[
        const SizedBox(height: 2),
        Text(
          productText(l, sec.subtitleKey!),
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
      ],
      if (sec.optional)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.coApplicantAdd),
          value: enabled,
          onChanged: _busy
              ? null
              : (v) => setState(() {
                  if (v) {
                    _optionalOn.add(sec.titleKey);
                  } else {
                    _optionalOn.remove(sec.titleKey);
                  }
                  _error = null;
                }),
        )
      else
        const SizedBox(height: 10),
      for (final f in visible) ...[
        _declarativeField(l, f),
        if (f != visible.last) const SizedBox(height: 14),
      ],
    ];
  }

  Widget _declarativeField(AppLocalizations l, ProductField f) {
    switch (f.kind) {
      case ProductFieldKind.amount:
        return _amountBox(l, parseAmount(_amount.text) ?? _minAmount);
      case ProductFieldKind.grid:
        final purpose = f.gridLabels == 'purpose';
        return ResponsiveGrid(
          minTileWidth: 150,
          maxColumns: purpose ? 3 : 4,
          children: [
            for (final c in f.gridCodes)
              _CollateralTile(
                icon: purpose ? purposeIcon(c) : collateralIcon(c),
                label: purpose ? l.purpose(c) : l.collateral(c),
                selected: _fieldValues[f.key] == c,
                onTap: () => setState(() {
                  _fieldValues[f.key] = c;
                  _error = null;
                }),
              ),
          ],
        );
      case ProductFieldKind.config:
        if (_loadingOptions) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: LinearProgressIndicator(minHeight: 2),
          );
        }
        if (f.display == 'cards') {
          return ResponsiveGrid(
            minTileWidth: 150,
            maxColumns: 3,
            children: [
              for (final o in _options[f.category] ?? const <String>[])
                _OptionRow(
                  icon: Icons.person_outline,
                  label: o,
                  selected: _fieldValues[f.key] == o,
                  onTap: () => setState(() {
                    _fieldValues[f.key] = o;
                    _error = null;
                  }),
                ),
            ],
          );
        }
        return DropdownButtonFormField<String>(
          initialValue: _fieldValues[f.key],
          isExpanded: true,
          decoration: InputDecoration(
            labelText: productText(l, f.labelKey!),
            hintText: f.hintKey == null ? null : productText(l, f.hintKey!),
          ),
          items: [
            for (final o in _options[f.category] ?? const <String>[])
              DropdownMenuItem(value: o, child: Text(o)),
          ],
          onChanged: _busy
              ? null
              : (v) => setState(() {
                  _fieldValues[f.key] = v;
                  _error = null;
                }),
        );
      case ProductFieldKind.number:
        return TextField(
          controller: _textCtrls[f.key],
          keyboardType: TextInputType.number,
          inputFormatters: [IndianAmountFormatter(maxDigits: 12)],
          decoration: InputDecoration(
            labelText: productText(l, f.labelKey!),
            hintText: f.hintKey == null ? null : productText(l, f.hintKey!),
            prefixText: '₹ ',
          ),
        );
      case ProductFieldKind.text:
        return TextField(
          controller: _textCtrls[f.key],
          keyboardType: f.numeric ? TextInputType.number : TextInputType.text,
          textCapitalization: f.numeric
              ? TextCapitalization.none
              : TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: productText(l, f.labelKey!),
            hintText: f.hintKey == null ? null : productText(l, f.hintKey!),
          ),
        );
      case ProductFieldKind.emi:
        // Only the admin-configured rate for this product; no estimate until it has loaded.
        final rate = _rates[widget.requirement];
        final value = rate == null
            ? null
            : _emi(
                parseAmount(_amount.text) ?? 0,
                _fieldValues[f.tenureKey],
                rate,
              );
        return _ReadonlyBox(
          label: productText(l, f.labelKey!),
          value: value == null ? '—' : '₹ ${groupedAmount(value)} / mo',
        );
      case ProductFieldKind.profileSummary:
        return _ProfileCard(
          title: productText(l, f.labelKey!),
          profile: _profile,
          note: l.personalDetailsNote,
        );
    }
  }

  Widget _retryBanner(AppLocalizations l, Future<void> Function() onRetry) =>
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: InkWell(
          onTap: onRetry,
          child: Text(
            l.couldNotLoadBusinessTypes,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 13,
            ),
          ),
        ),
      );

  // ---- legacy layout ----

  int _legacySections(AppLocalizations l, List<Widget> children, int section) {
    section++; // Purpose.
    children.addAll([
      const SizedBox(height: 22),
      _SectionTitle(index: '$section', title: l.productLoanPurpose),
      const SizedBox(height: 10),
      ResponsiveGrid(
        minTileWidth: 160,
        maxColumns: 2,
        children: [
          for (final p in _content.purposes)
            _OptionRow(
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
    ]);

    if (_content.collateralTypes.isNotEmpty) {
      section++;
      children.addAll([
        const SizedBox(height: 22),
        _SectionTitle(index: '$section', title: l.collateralTypeTitle),
        const SizedBox(height: 2),
        Text(
          l.collateralTypeSubtitle,
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 10),
        ResponsiveGrid(
          minTileWidth: 150,
          maxColumns: 4,
          children: [
            for (final c in _content.collateralTypes)
              _CollateralTile(
                icon: collateralIcon(c),
                label: l.collateral(c),
                selected: _collateral == c,
                onTap: () => setState(() {
                  _collateral = c;
                  _error = null;
                }),
              ),
          ],
        ),
      ]);
    }

    if (_content.showBusinessType) {
      section++;
      children.addAll([
        const SizedBox(height: 22),
        _SectionTitle(
          index: '$section',
          title: _content.showBusinessDetails
              ? l.businessDetailsTitle
              : l.businessTypeLabel,
        ),
        if (_content.showBusinessDetails) ...[
          const SizedBox(height: 2),
          Text(
            l.businessDetailsSubtitle,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
        const SizedBox(height: 10),
        _businessTypeField(l),
        if (_content.showBusinessDetails) ...[
          const SizedBox(height: 14),
          TextField(
            controller: _vintage,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l.businessVintageLabel,
              hintText: l.businessVintageHint,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _turnover,
            keyboardType: TextInputType.number,
            inputFormatters: [IndianAmountFormatter(maxDigits: 12)],
            decoration: InputDecoration(
              labelText: l.annualTurnoverLabel,
              hintText: l.annualTurnoverHint,
              prefixText: '₹ ',
            ),
          ),
        ],
      ]);
    }
    return section;
  }

  Widget _businessTypeField(AppLocalizations l) {
    if (_loadingTypes) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: LinearProgressIndicator(minHeight: 2),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _businessType,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.cfgSelectType),
          items: [
            for (final t in _businessTypes)
              DropdownMenuItem(value: t, child: Text(t)),
          ],
          onChanged: _busy
              ? null
              : (v) => setState(() {
                  _businessType = v;
                  _error = null;
                }),
        ),
        if (_typesError)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: InkWell(
              onTap: _loadBusinessTypes,
              child: Text(
                l.couldNotLoadBusinessTypes,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _amountBox(AppLocalizations l, int amount) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: TextField(
          controller: _amount,
          keyboardType: TextInputType.number,
          inputFormatters: [IndianAmountFormatter(maxDigits: 10)],
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppColors.navyDark,
          ),
          decoration: const InputDecoration(
            prefixText: '₹ ',
            prefixStyle: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.navyDark,
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            inrCompact(amount),
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      Slider(
        value: _toSlider(amount),
        activeColor: AppColors.gold,
        onChanged: _busy
            ? null
            : (v) => _amount.text = groupedAmount(_fromSlider(v)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              inrCompact(_minAmount),
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            Text(
              inrCompact(_maxAmount),
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
      if (_amountError(l) != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(
            _amountError(l)!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ),
    ],
  );
}

/// The product banner: icon, name and marketing subtitle.
class _ProductHeader extends StatelessWidget {
  const _ProductHeader({required this.requirement});

  final String requirement;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            left: null,
            child: Container(
              width: 120,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0x00E2EEFB), AppColors.infoBg],
                ),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              child: Icon(
                Icons.insights_rounded,
                size: 56,
                color: AppColors.info.withValues(alpha: 0.35),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppColors.info,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    requirementIcon(requirement),
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.requirement(requirement),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.productSubtitle(requirement),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 80),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The row of up to four feature chips under the header.
class _FeatureStrip extends StatelessWidget {
  const _FeatureStrip({required this.features});

  final List<String> features;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final key in features)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.infoBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      featureIcon(key),
                      color: AppColors.navy,
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l.feature(key),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.index, required this.title});

  final String index;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        '$index. ',
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: AppColors.navyDark,
        ),
      ),
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.navyDark,
          ),
        ),
      ),
    ],
  );
}

/// A selectable row tile (icon + label + check) used for the purpose grid.
class _OptionRow extends StatelessWidget {
  const _OptionRow({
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
      color: selected ? AppColors.infoBg : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.info : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? AppColors.info : AppColors.navy,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle, color: AppColors.info, size: 20),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A read-only boxed value (e.g. the approximate EMI) styled like a disabled input.
class _ReadonlyBox extends StatelessWidget {
  const _ReadonlyBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.infoBg.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.navyDark,
          ),
        ),
      ],
    ),
  );
}

/// Read-only summary of the applicant's existing profile/KYC data (so it is not re-entered).
/// Falls back to a note when there is no customer session (e.g. a staff/agent lead).
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.title,
    required this.profile,
    required this.note,
  });

  final String title;
  final Map<String, dynamic>? profile;
  final String note;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final lines = <String>[
      if (p != null) ...[
        if ((p['phone'] as String?)?.isNotEmpty ?? false) p['phone'] as String,
        if ((p['email'] as String?)?.isNotEmpty ?? false) p['email'] as String,
        if ((p['city'] as String?)?.isNotEmpty ?? false) p['city'] as String,
      ],
    ];
    final name = (p?['full_name'] as String?) ?? '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.infoBg,
            child: Icon(Icons.person_outline, color: AppColors.navy, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyDark,
                  ),
                ),
                const SizedBox(height: 2),
                if (name.isNotEmpty)
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                if (lines.isNotEmpty)
                  Text(
                    lines.join('  ·  '),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  note,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A selectable square tile (icon above a two-line label) used for collateral / property grids.
class _CollateralTile extends StatelessWidget {
  const _CollateralTile({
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
      color: selected ? AppColors.infoBg : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.info : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? AppColors.info : AppColors.navy,
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.2,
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

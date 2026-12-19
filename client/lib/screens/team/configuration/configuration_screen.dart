import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/labels.dart';
import '../../../theme.dart';
import '../../../widgets/common.dart';

/// Admin-only master-data configuration: Business Types and their Business Activities.
/// Gated to management staff by the caller (see TeamHomeScreen) and by the API.
class ConfigurationScreen extends StatelessWidget {
  const ConfigurationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.configuration),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l.cfgBusinessTypes),
              Tab(text: l.cfgBusinessActivities),
              Tab(text: l.cfgDropdownLists),
              Tab(text: l.cfgInterestRates),
            ],
          ),
        ),
        body: const SafeArea(
          child: PageWidth(
            child: TabBarView(
              children: [
                _BusinessTypesTab(),
                _BusinessActivitiesTab(),
                _DropdownListsTab(),
                _InterestRatesTab(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Business Types
// ---------------------------------------------------------------------------

class _BusinessTypesTab extends StatefulWidget {
  const _BusinessTypesTab();

  @override
  State<_BusinessTypesTab> createState() => _BusinessTypesTabState();
}

class _BusinessTypesTabState extends State<_BusinessTypesTab> {
  final _search = TextEditingController();
  List<Map<String, dynamic>>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _rows = null;
      _error = null;
    });
    try {
      final q = _search.text.trim();
      final data = await context.read<ApiClient>().get(
        '/api/admin/business-types',
        query: q.isEmpty ? null : {'search': q},
      );
      if (!mounted) return;
      setState(
        () => _rows = [
          for (final r in (data as List)) Map<String, dynamic>.from(r),
        ],
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _BusinessTypeForm(row: row),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: Text(l.cfgAddBusinessType),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: l.cfgSearchByName,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: _ListBody(
              rows: _rows,
              error: _error,
              emptyText: l.cfgNoBusinessTypes,
              onRetry: _load,
              itemBuilder: (row) =>
                  _TypeCard(row: row, onEdit: () => _edit(row)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({required this.row, required this.onEdit});

  final Map<String, dynamic> row;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final count = (row['activity_count'] as num?)?.toInt() ?? 0;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: ListTile(
        title: Text(
          row['name'] as String,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(l.cfgActivityCount(count)),
        leading: const CircleAvatar(
          backgroundColor: AppColors.goldLight,
          child: Icon(Icons.category_outlined, color: AppColors.navy),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusChip(active: row['is_active'] as bool),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}

class _BusinessTypeForm extends StatefulWidget {
  const _BusinessTypeForm({this.row});

  final Map<String, dynamic>? row;

  @override
  State<_BusinessTypeForm> createState() => _BusinessTypeFormState();
}

class _BusinessTypeFormState extends State<_BusinessTypeForm> {
  late final _name = TextEditingController(
    text: widget.row?['name'] as String? ?? '',
  );
  late bool _active = widget.row?['is_active'] as bool? ?? true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = l.requiredField);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    final body = {'name': _name.text.trim(), 'is_active': _active};
    try {
      if (widget.row == null) {
        await api.post('/api/admin/business-types', body);
      } else {
        await api.put('/api/admin/business-types/${widget.row!['id']}', body);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.row == null ? l.cfgAddBusinessType : l.cfgEditBusinessType,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l.cfgBusinessTypeName),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.cfgActive),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          if (_error != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l.cfgCancel),
        ),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l.cfgSave)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Business Activities
// ---------------------------------------------------------------------------

class _BusinessActivitiesTab extends StatefulWidget {
  const _BusinessActivitiesTab();

  @override
  State<_BusinessActivitiesTab> createState() => _BusinessActivitiesTabState();
}

class _BusinessActivitiesTabState extends State<_BusinessActivitiesTab> {
  List<Map<String, dynamic>> _types = [];
  List<Map<String, dynamic>>? _rows;
  String? _error;
  String? _filterTypeId;

  @override
  void initState() {
    super.initState();
    _loadTypes().then((_) => _load());
  }

  Future<void> _loadTypes() async {
    try {
      final data = await context.read<ApiClient>().get(
        '/api/admin/business-types',
      );
      if (!mounted) return;
      setState(
        () => _types = [
          for (final r in (data as List)) Map<String, dynamic>.from(r),
        ],
      );
    } on ApiException {
      // The activities list surfaces its own error; the filter just stays empty.
    }
  }

  Future<void> _load() async {
    setState(() {
      _rows = null;
      _error = null;
    });
    try {
      final data = await context.read<ApiClient>().get(
        '/api/admin/business-activities',
        query: _filterTypeId == null
            ? null
            : {'business_type_id': _filterTypeId!},
      );
      if (!mounted) return;
      setState(
        () => _rows = [
          for (final r in (data as List)) Map<String, dynamic>.from(r),
        ],
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final l = AppLocalizations.of(context);
    if (_types.isEmpty) {
      showSnack(context, l.cfgNoBusinessTypes);
      return;
    }
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ActivityForm(row: row, types: _types),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: Text(l.cfgAddActivity),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: DropdownButtonFormField<String?>(
              initialValue: _filterTypeId,
              isExpanded: true,
              decoration: const InputDecoration(isDense: true),
              items: [
                DropdownMenuItem(value: null, child: Text(l.cfgFilterAll)),
                for (final t in _types)
                  DropdownMenuItem(
                    value: t['id'] as String,
                    child: Text(t['name'] as String),
                  ),
              ],
              onChanged: (v) {
                setState(() => _filterTypeId = v);
                _load();
              },
            ),
          ),
          Expanded(
            child: _ListBody(
              rows: _rows,
              error: _error,
              emptyText: l.cfgNoActivities,
              onRetry: _load,
              itemBuilder: (row) =>
                  _ActivityCard(row: row, onEdit: () => _edit(row)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.row, required this.onEdit});

  final Map<String, dynamic> row;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: ListTile(
        title: Text(
          row['name'] as String,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(row['business_type_name'] as String),
        leading: const CircleAvatar(
          backgroundColor: AppColors.goldLight,
          child: Icon(Icons.workspaces_outline, color: AppColors.navy),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusChip(active: row['is_active'] as bool),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityForm extends StatefulWidget {
  const _ActivityForm({this.row, required this.types});

  final Map<String, dynamic>? row;
  final List<Map<String, dynamic>> types;

  @override
  State<_ActivityForm> createState() => _ActivityFormState();
}

class _ActivityFormState extends State<_ActivityForm> {
  late final _name = TextEditingController(
    text: widget.row?['name'] as String? ?? '',
  );
  late String? _typeId = widget.row?['business_type_id'] as String?;
  late bool _active = widget.row?['is_active'] as bool? ?? true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_typeId == null) {
      setState(() => _error = l.selectOption);
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = l.requiredField);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    final body = {
      'business_type_id': _typeId,
      'name': _name.text.trim(),
      'is_active': _active,
    };
    try {
      if (widget.row == null) {
        await api.post('/api/admin/business-activities', body);
      } else {
        await api.put(
          '/api/admin/business-activities/${widget.row!['id']}',
          body,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Only active types can be chosen; keep the current parent of an edited row visible.
    final options = [
      for (final t in widget.types)
        if (t['is_active'] == true || t['id'] == _typeId) t,
    ];
    return AlertDialog(
      title: Text(widget.row == null ? l.cfgAddActivity : l.cfgEditActivity),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _typeId,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.cfgSelectType),
            items: [
              for (final t in options)
                DropdownMenuItem(
                  value: t['id'] as String,
                  child: Text(t['name'] as String),
                ),
            ],
            onChanged: (v) => setState(() => _typeId = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l.cfgActivityName),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.cfgActive),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          if (_error != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l.cfgCancel),
        ),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l.cfgSave)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Dropdown Lists (generic option sets)
// ---------------------------------------------------------------------------

class _DropdownListsTab extends StatefulWidget {
  const _DropdownListsTab();

  @override
  State<_DropdownListsTab> createState() => _DropdownListsTabState();
}

class _DropdownListsTabState extends State<_DropdownListsTab> {
  List<Map<String, dynamic>> _categories = [];
  String? _category;
  List<Map<String, dynamic>>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final data = await context.read<ApiClient>().get(
        '/api/admin/config-categories',
      );
      if (!mounted) return;
      final cats = [
        for (final c in (data as List)) Map<String, dynamic>.from(c),
      ];
      setState(() {
        _categories = cats;
        _category = cats.isEmpty ? null : cats.first['key'] as String;
      });
      if (_category != null) _load();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _load() async {
    setState(() {
      _rows = null;
      _error = null;
    });
    try {
      final data = await context.read<ApiClient>().get(
        '/api/admin/config-options',
        query: {'category': _category!},
      );
      if (!mounted) return;
      setState(
        () => _rows = [
          for (final r in (data as List)) Map<String, dynamic>.from(r),
        ],
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    if (_category == null) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _OptionForm(row: row, category: _category!),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      floatingActionButton: _category == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: Text(l.cfgAddOption),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l.cfgSelectList,
                isDense: true,
              ),
              items: [
                for (final c in _categories)
                  DropdownMenuItem(
                    value: c['key'] as String,
                    child: Text(c['label'] as String),
                  ),
              ],
              onChanged: (v) {
                setState(() => _category = v);
                _load();
              },
            ),
          ),
          Expanded(
            child: _ListBody(
              rows: _rows,
              error: _error,
              emptyText: l.cfgNoOptions,
              onRetry: _load,
              itemBuilder: (row) =>
                  _OptionCard(row: row, onEdit: () => _edit(row)),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.row, required this.onEdit});

  final Map<String, dynamic> row;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.goldLight,
          child: Text(
            '${(row['sort_order'] as num?)?.toInt() ?? 0}',
            style: const TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text(
          row['name'] as String,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusChip(active: row['is_active'] as bool),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionForm extends StatefulWidget {
  const _OptionForm({this.row, required this.category});

  final Map<String, dynamic>? row;
  final String category;

  @override
  State<_OptionForm> createState() => _OptionFormState();
}

class _OptionFormState extends State<_OptionForm> {
  late final _name = TextEditingController(
    text: widget.row?['name'] as String? ?? '',
  );
  late final _sort = TextEditingController(
    text: '${(widget.row?['sort_order'] as num?)?.toInt() ?? 0}',
  );
  late bool _active = widget.row?['is_active'] as bool? ?? true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _sort.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = l.requiredField);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    final sort = int.tryParse(_sort.text.trim()) ?? 0;
    try {
      if (widget.row == null) {
        await api.post('/api/admin/config-options', {
          'category': widget.category,
          'name': _name.text.trim(),
          'is_active': _active,
          'sort_order': sort,
        });
      } else {
        await api.put('/api/admin/config-options/${widget.row!['id']}', {
          'name': _name.text.trim(),
          'is_active': _active,
          'sort_order': sort,
        });
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.row == null ? l.cfgAddOption : l.cfgEditOption),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l.cfgOptionName),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _sort,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l.cfgSortOrder),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.cfgActive),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          if (_error != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l.cfgCancel),
        ),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l.cfgSave)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Interest Rates (per product, for the EMI estimate)
// ---------------------------------------------------------------------------

class _InterestRatesTab extends StatefulWidget {
  const _InterestRatesTab();

  @override
  State<_InterestRatesTab> createState() => _InterestRatesTabState();
}

class _InterestRatesTabState extends State<_InterestRatesTab> {
  List<Map<String, dynamic>>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _rows = null;
      _error = null;
    });
    try {
      final data = await context.read<ApiClient>().get(
        '/api/admin/product-rates',
      );
      if (!mounted) return;
      setState(
        () => _rows = [
          for (final r in (data as List)) Map<String, dynamic>.from(r),
        ],
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _edit(Map<String, dynamic> row) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _RateForm(row: row),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _ListBody(
      rows: _rows,
      error: _error,
      emptyText: l.cfgNoOptions,
      onRetry: _load,
      itemBuilder: (row) {
        final rate = (row['annual_rate_pct'] as num).toDouble();
        return Card(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.goldLight,
              child: Icon(Icons.percent, color: AppColors.navy),
            ),
            title: Text(
              l.requirement(row['requirement'] as String),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${rate.toStringAsFixed(2)} %',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyDark,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(row),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RateForm extends StatefulWidget {
  const _RateForm({required this.row});

  final Map<String, dynamic> row;

  @override
  State<_RateForm> createState() => _RateFormState();
}

class _RateFormState extends State<_RateForm> {
  late final _rate = TextEditingController(
    text: (widget.row['annual_rate_pct'] as num).toDouble().toStringAsFixed(2),
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final value = double.tryParse(_rate.text.trim());
    if (value == null || value < 0 || value > 100) {
      setState(() => _error = l.cfgRateRangeError);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<ApiClient>().put(
        '/api/admin/product-rates/${widget.row['requirement']}',
        {'annual_rate_pct': value},
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.requirement(widget.row['requirement'] as String)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _rate,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.cfgRateLabel,
              suffixText: '%',
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l.cfgCancel),
        ),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l.cfgSave)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Shared bits
// ---------------------------------------------------------------------------

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = active ? AppColors.info : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? l.cfgActive : l.cfgInactive,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// List scaffolding shared by both tabs: loading, error with retry, empty, or the rows.
class _ListBody extends StatelessWidget {
  const _ListBody({
    required this.rows,
    required this.error,
    required this.emptyText,
    required this.onRetry,
    required this.itemBuilder,
  });

  final List<Map<String, dynamic>>? rows;
  final String? error;
  final String emptyText;
  final Future<void> Function() onRetry;
  final Widget Function(Map<String, dynamic> row) itemBuilder;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return _Centered(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (rows == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (rows!.isEmpty) {
      return _Centered(child: Text(emptyText, textAlign: TextAlign.center));
    }
    return RefreshIndicator(
      onRefresh: onRetry,
      child: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 96),
        children: [for (final row in rows!) itemBuilder(row)],
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(32), child: child),
  );
}

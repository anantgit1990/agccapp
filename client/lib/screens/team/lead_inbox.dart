import 'dart:async';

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
import '../../widgets/responsive.dart';
import 'lead_details_screen.dart';

/// Extra filter applied from a dashboard tile, on top of the lead-status tabs.
class InboxFilter {
  const InboxFilter({this.bucket, this.sla, this.mine = false, this.label});

  final String? bucket;
  final String? sla;
  final bool mine;
  final String? label;

  Map<String, String> get query => {
    'bucket': ?bucket,
    'sla': ?sla,
    if (mine) 'mine': 'true',
  };
}

/// Team screen 15: lead inbox with All / New / Contacted / Qualified tabs and search.
class LeadInbox extends StatefulWidget {
  const LeadInbox({super.key});

  @override
  State<LeadInbox> createState() => LeadInboxState();
}

class LeadInboxState extends State<LeadInbox> {
  static const _tabs = [null, 'new', 'contacted', 'qualified'];

  String? _leadStatus;
  InboxFilter? _filter;

  /// Lead shown beside the list on wide screens.
  String? _selectedId;
  final _search = TextEditingController();
  Timer? _debounce;
  late Future<List<CaseSummary>> _future = _load();

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void applyFilter(InboxFilter filter) {
    _leadStatus = null;
    _filter = filter;
    _reload();
  }

  Future<List<CaseSummary>> _load() async {
    final data = await context.read<ApiClient>().get(
      '/api/team/cases',
      query: {
        'lead_status': ?_leadStatus,
        ...?_filter?.query,
        if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
      },
    ) as List;
    return [for (final c in data) CaseSummary.fromJson(c)];
  }

  Future<void> _reload() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    try {
      await _future;
    } catch (_) {}
  }

  bool _twoPane(BuildContext context) => context.screenWidth >= 1100;

  @override
  Widget build(BuildContext context) {
    final list = _list(context);
    if (!_twoPane(context)) return list;
    // Wide screens: the list and the selected lead side by side.
    return Row(
      children: [
        SizedBox(width: context.screenWidth >= 1400 ? 480 : 420, child: list),
        const VerticalDivider(width: 1),
        Expanded(
          child: _selectedId == null
              ? Center(
                  child: EmptyState(
                    icon: Icons.touch_app_outlined,
                    message: AppLocalizations.of(context).selectLeadToView,
                  ),
                )
              : LeadDetailsScreen(
                  key: ValueKey(_selectedId),
                  caseId: _selectedId!,
                  embedded: true,
                  onChanged: _reload,
                ),
        ),
      ],
    );
  }

  Widget _list(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      child: PageWidth(
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.leadInbox,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyDark,
                      ),
                    ),
                  ),
                  if (isDesktopPlatform)
                    IconButton(
                      tooltip: l.refresh,
                      icon: const Icon(Icons.refresh),
                      onPressed: _reload,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: l.searchLeads,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 350), _reload);
                },
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: [
                  for (final t in _tabs)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(t == null ? l.all : l.leadStatus(t)),
                        selected: _leadStatus == t,
                        onSelected: (_) {
                          _leadStatus = t;
                          _reload();
                        },
                      ),
                    ),
                ],
              ),
            ),
            if (_filter != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    avatar: const Icon(Icons.filter_alt_outlined, size: 18),
                    label: Text(_filter!.label ?? l.filtered),
                    onDeleted: () {
                      _filter = null;
                      _reload();
                    },
                  ),
                ),
              ),
            Expanded(
              child: FutureView<List<CaseSummary>>(
                future: _future,
                onRetry: _reload,
                onRefresh: _reload,
                builder: (context, cases) => cases.isEmpty
                    ? ListView(
                        children: [
                          EmptyState(
                            icon: Icons.inbox_outlined,
                            message: l.noLeads,
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: cases.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => LeadTile(
                          lead: cases[i],
                          selected:
                              _twoPane(context) && cases[i].id == _selectedId,
                          onTap: () async {
                            if (_twoPane(context)) {
                              setState(() => _selectedId = cases[i].id);
                              return;
                            }
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    LeadDetailsScreen(caseId: cases[i].id),
                              ),
                            );
                            if (mounted) _reload();
                          },
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LeadTile extends StatelessWidget {
  const LeadTile({
    super.key,
    required this.lead,
    required this.onTap,
    this.selected = false,
  });

  final CaseSummary lead;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = lead;
    final source = c.agentName != null ? l.viaAgent(c.agentName!) : l.direct;
    return Card(
      color: selected ? AppColors.goldLight : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsAvatar(c.customerName, radius: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.customerName.isEmpty
                          ? (c.customerPhone ?? '')
                          : c.customerName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (c.amount != null) inrCompact(c.amount!),
                        l.requirement(c.requirement),
                      ].join(' · '),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [?c.city, source, l.timeAgo(c.createdAt)].join(' · '),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusPill(l.stage(c.stage), tone: stageTone(c.stage)),
                        if (c.slaState == 'breached' ||
                            c.slaState == 'due_today')
                          StatusPill(
                            l.sla(c.slaState),
                            tone: slaTone(c.slaState),
                            icon: Icons.schedule,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: StatusPill(
                  l.leadStatus(c.leadStatus),
                  tone: leadTone(c.leadStatus),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

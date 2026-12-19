import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user.dart';
import '../../theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/responsive.dart';
import 'agent_profile_screen.dart';

String statusText(AppLocalizations l, String status) => switch (status) {
  'active' => l.agentActive,
  'pending' => l.agentPending,
  _ => l.agentSuspended,
};

PillTone agentTone(String status) => switch (status) {
  'active' => PillTone.success,
  'pending' => PillTone.warning,
  _ => PillTone.danger,
};

/// Connectors (agents): approve new sign-ups after checking their empanelment details.
class AgentsTab extends StatefulWidget {
  const AgentsTab({super.key});

  @override
  State<AgentsTab> createState() => _AgentsTabState();
}

class _AgentsTabState extends State<AgentsTab> {
  late Future<List<AppUser>> _future = _load();
  String? _busyId;

  Future<List<AppUser>> _load() async {
    final data =
        await context.read<ApiClient>().get('/api/team/agents') as List;
    return [for (final j in data) AppUser.fromJson(j)];
  }

  Future<void> _reload() async {
    setState(() { _future = _load(); });
    try {
      await _future;
    } catch (_) {}
  }

  Future<void> _setStatus(AppUser agent, String status) async {
    setState(() => _busyId = agent.id);
    try {
      await context.read<ApiClient>().post(
        '/api/team/agents/${agent.id}/status',
        {'status': status},
      );
      await _reload();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Widget _agentCard(BuildContext context, AppLocalizations l, AppUser a) =>
      Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    AgentProfileScreen(agentId: a.id, agentName: a.displayName),
              ),
            );
            if (mounted) _reload();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                InitialsAvatar(a.displayName, radius: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        a.phone ?? '',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 6),
                      StatusPill(
                        statusText(l, a.status),
                        tone: agentTone(a.status),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (_busyId == a.id)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (a.status == 'active')
                  OutlinedButton(
                    onPressed: () => _setStatus(a, 'suspended'),
                    child: Text(l.suspend),
                  )
                else
                  FilledButton.tonal(
                    // The theme's full-width default can't apply inside a Row.
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                    ),
                    onPressed: () => _setStatus(a, 'active'),
                    child: Text(a.isPending ? l.approve : l.reactivate),
                  ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      child: PageWidth(
        maxWidth: 1280,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.agents,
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
            Expanded(
              child: FutureView<List<AppUser>>(
                future: _future,
                onRetry: _reload,
                onRefresh: _reload,
                builder: (context, agents) => agents.isEmpty
                    ? ListView(
                        children: [
                          EmptyState(
                            icon: Icons.badge_outlined,
                            message: l.noAgentsYet,
                          ),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          ResponsiveGrid(
                            minTileWidth: 340,
                            maxColumns: 3,
                            children: [
                              for (final a in agents) _agentCard(context, l, a),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

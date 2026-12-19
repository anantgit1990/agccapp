import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/format.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'agents_tab.dart';
import '../agent/onboarding/onboarding_form.dart';

/// Staff view of an agent's empanelment form and selfie, for checking before approval.
class AgentProfileScreen extends StatefulWidget {
  const AgentProfileScreen({
    super.key,
    required this.agentId,
    required this.agentName,
  });

  final String agentId;
  final String agentName;

  @override
  State<AgentProfileScreen> createState() => _AgentProfileScreenState();
}

class _AgentProfileScreenState extends State<AgentProfileScreen> {
  late final Future<Map<String, dynamic>> _profile = _loadProfile();
  late final Future<Uint8List> _selfie = context.read<ApiClient>().getBytes(
    '/api/team/agents/${widget.agentId}/selfie',
  );

  Future<Map<String, dynamic>> _loadProfile() async =>
      await context.read<ApiClient>().get(
        '/api/team/agents/${widget.agentId}/profile',
      ) as Map<String, dynamic>;

  static String _label(List<(String, String)> options, String? value) => options
      .firstWhere(
        (o) => o.$1 == value,
        orElse: () => (value ?? '', value ?? '—'),
      )
      .$2;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The whole page is selectable, so PAN, IFSC and the like can be copied.
    return SelectionArea(
      child: Scaffold(
        appBar: AppBar(title: Text(widget.agentName)),
        body: FutureBuilder(
          future: _profile,
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    snap.error.toString(),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final p = snap.data!;
            final comm = p['comm_address'] as Map<String, dynamic>?;

            return PageWidth(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 120,
                        height: 140,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDEBF2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: FutureBuilder(
                          future: _selfie,
                          builder: (context, s) => s.hasData
                              ? Image.memory(s.data!, fit: BoxFit.cover)
                              : Icon(
                                  s.hasError
                                      ? Icons.no_photography_outlined
                                      : Icons.face,
                                  size: 40,
                                  color: Colors.black38,
                                ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p['aadhaar_name'],
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              p['connector_code'],
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              p['phone'] ?? '',
                              style: const TextStyle(color: Colors.black54),
                            ),
                            const SizedBox(height: 8),
                            StatusPill(
                              statusText(
                                AppLocalizations.of(context),
                                p['status'],
                              ),
                              tone: agentTone(p['status']),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  _section(l.sectionAadhaar, [
                    ('Aadhaar', 'XXXX XXXX ${p['aadhaar_last4']}'),
                    (l.dobLabel, formatDob(DateTime.parse(p['date_of_birth']))),
                    (l.addressLabel, p['aadhaar_address']),
                    (
                      'Communication address',
                      comm == null
                          ? 'Same as Aadhaar'
                          : [
                                  comm['line1'],
                                  comm['line2'],
                                  comm['city'],
                                  comm['state'],
                                  comm['pincode'],
                                ]
                                .where((s) => s != null && '$s'.isNotEmpty)
                                .join(', '),
                    ),
                  ]),
                  _section(l.sectionProfessional, [
                    (l.emailLabel, p['email']),
                    (
                      l.natureOfBusiness,
                      _label(
                        natureOfBusinessOptions(l),
                        p['nature_of_business'],
                      ),
                    ),
                  ]),
                  _section(l.sectionPan, [
                    (l.panNumber, p['pan']),
                    (l.panName, p['pan_name']),
                  ]),
                  _section(l.sectionEntity, [
                    (
                      l.entityType,
                      _label(entityTypeOptions(l), p['entity_type']),
                    ),
                    if (p['entity_name'] != null)
                      (l.entityName, p['entity_name']),
                    ('GST', p['gst_registered'] == true ? p['gstin'] : l.no),
                  ]),
                  _section(l.sectionBank, [
                    (l.accountNumber, p['bank_account_masked']),
                    (l.bankName, p['bank_name']),
                    (l.ifscLabel, p['ifsc']),
                  ]),
                  _section(l.sectionSourcing, [
                    (
                      l.primaryProduct,
                      _label(sourcingProductOptions(l), p['primary_product']),
                    ),
                    ('Referral code', p['referral_code'] ?? '—'),
                    (
                      'Submitted',
                      formatDateTime(
                        DateTime.parse(p['submitted_at']).toLocal(),
                      ),
                    ),
                  ]),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _section(String title, List<(String, String)> rows) => Card(
    margin: const EdgeInsets.only(top: 14),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 8),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 150,
                    child: Text(
                      label,
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      value,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

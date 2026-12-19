import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../../widgets/otp_sheet.dart';

/// A lead whose CIBIL / bank balance checks an agent or team member runs for the customer.
/// [path] is the lead's checks endpoint: `/api/agent/leads/{id}/checks` or
/// `/api/team/cases/{id}/checks`. Null on the screens means the customer is checking their own.
class LeadChecks {
  const LeadChecks(this.path);

  factory LeadChecks.agent(String caseId) =>
      LeadChecks('/api/agent/leads/$caseId/checks');
  factory LeadChecks.team(String caseId) =>
      LeadChecks('/api/team/cases/$caseId/checks');

  final String path;
}

/// Texts the customer an OTP for [purpose] ('credit_score' or 'bank_statement') and asks for
/// it in a sheet. The customer reads it out only if they agree: that is their consent. Returns
/// what [submit] returned, or null if the sheet was closed.
Future<T?> withCustomerConsent<T>(
  BuildContext context, {
  required LeadChecks lead,
  required String purpose,
  required Future<T> Function(String consentRequestId, String otp) submit,
}) async {
  final api = context.read<ApiClient>();
  final l = AppLocalizations.of(context);
  Future<Map<String, dynamic>> send() async =>
      await api.post('${lead.path}/consent-otp', {'purpose': purpose})
          as Map<String, dynamic>;
  var request = await send();
  if (!context.mounted) return null;
  return showOtpSheet<T>(
    context,
    destination: l.customerMobileMasked(request['masked_phone']),
    note: l.customerConsentOtpNote,
    onResend: () async => request = await send(),
    onVerify: (code) => submit(request['consent_request_id'], code),
  );
}

/// "Checking for Meera Iyer · +91 ••••••0040", with a reminder that the customer consents.
class LeadCustomerBanner extends StatelessWidget {
  const LeadCustomerBanner({
    super.key,
    required this.name,
    required this.maskedPhone,
    required this.note,
  });

  final String name;
  final String maskedPhone;
  final String note;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.goldLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.person_outline, color: AppColors.navy, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.checkingFor(name, maskedPhone),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  note,
                  style: const TextStyle(color: AppColors.navy, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

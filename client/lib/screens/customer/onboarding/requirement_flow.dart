import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/product_content.dart';
import '../cibil_score_screen.dart';
import 'finance_requirement_screen.dart';
import 'flow.dart';
import 'product_intake_screen.dart';

/// Submits the requirement a user configured on the detail screen. Implementations differ
/// by role (a customer applying for themselves, or a staff/agent logging a lead) but the
/// detail screens are identical. [ctx] is the detail screen's context, so the handler can
/// read providers and navigate after a successful submit.
typedef RequirementSubmit = Future<void> Function(
  BuildContext ctx, {
  required String requirement,
  int? amount,
  String? purpose,
  String? collateralType,
  String? businessType,
  String? businessVintage,
  int? annualTurnover,
  Map<String, Object?>? details,
  required String notes,
});

/// Primary-button label a customer sees on the detail screen: "Proceed to Next →" for the
/// branded product flow, "Check my options" for the generic finance flow.
String customerSubmitLabel(AppLocalizations l, String requirement) =>
    isProductRequirement(requirement)
    ? '${l.proceedToNext}  →'
    : l.checkMyOptions;

/// The requirement-detail screen: a branded [ProductIntakeScreen] for the five "Product"
/// requirements, or the generic [FinanceRequirementScreen] for personal finance and other
/// requirements. Shared by the customer, agent and staff flows.
Widget requirementDetail({
  required String requirement,
  required RequirementSubmit onSubmit,
  required String submitLabel,
  FlowSteps? steps,
  String? businessType,
  String? consentNote,
}) => isProductRequirement(requirement)
    ? ProductIntakeScreen(
        requirement: requirement,
        onSubmit: onSubmit,
        submitLabel: submitLabel,
        steps: steps,
        businessType: businessType,
        consentNote: consentNote,
      )
    : FinanceRequirementScreen(
        requirement: requirement,
        onSubmit: onSubmit,
        submitLabel: submitLabel,
        steps: steps,
        consentNote: consentNote,
      );

/// A customer applying for themselves: saves the business type on their profile, creates the
/// case, then continues to the CIBIL score check (and from there to credit readiness).
RequirementSubmit customerRequirementSubmit(FlowSteps steps) =>
    (
      ctx, {
      required requirement,
      amount,
      purpose,
      collateralType,
      businessType,
      businessVintage,
      annualTurnover,
      details,
      required notes,
    }) async {
      final api = ctx.read<ApiClient>();
      final profile = {
        'business_type': ?businessType,
        'business_vintage': ?businessVintage,
        'annual_turnover': ?annualTurnover,
      };
      if (profile.isNotEmpty) {
        await api.put('/api/customer/profile', profile);
      }
      await api.post('/api/customer/cases', {
        'requirement': requirement,
        'amount': ?amount,
        'purpose': ?purpose,
        'collateral_type': ?collateralType,
        'details': ?details,
        'notes': notes,
      });
      if (ctx.mounted) {
        await Navigator.of(ctx).push(
          MaterialPageRoute(builder: (_) => CibilScoreScreen(steps: steps)),
        );
      }
    };

/// A staff member or agent logging a lead on a customer's behalf: posts the whole lead
/// (customer context + requirement) to [endpoint], then pops the detail screen with the new
/// case's id.
RequirementSubmit leadRequirementSubmit({
  required String endpoint,
  required String customerName,
  required String customerPhone,
  required String? city,
}) =>
    (
      ctx, {
      required requirement,
      amount,
      purpose,
      collateralType,
      businessType,
      businessVintage,
      annualTurnover,
      details,
      required notes,
    }) async {
      final created = await ctx.read<ApiClient>().post(endpoint, {
        'customer_name': customerName,
        'customer_phone': customerPhone,
        if (city != null && city.isNotEmpty) 'city': city,
        'requirement': requirement,
        'amount': ?amount,
        'purpose': ?purpose,
        'collateral_type': ?collateralType,
        'business_type': ?businessType,
        'business_vintage': ?businessVintage,
        'annual_turnover': ?annualTurnover,
        'details': ?details,
        'notes': notes,
      });
      if (ctx.mounted) Navigator.of(ctx).pop(created['id'] as String);
    };

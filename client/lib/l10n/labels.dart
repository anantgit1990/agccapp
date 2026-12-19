import 'package:flutter/material.dart';

import '../widgets/brand.dart';
import 'app_localizations.dart';

/// Localised labels, icons and tones for the codes the API uses.
extension Labels on AppLocalizations {
  String requirement(String code) => switch (code) {
    // Current "Product" group.
    'unsecured_business_loan' => reqUnsecuredBusinessLoan,
    'secured_business_loan' => reqSecuredBusinessLoan,
    'loan_against_property' => reqLoanAgainstProperty,
    'home_loan' => reqHomeLoan,
    'used_car_refinance' => reqUsedCarRefinance,
    // Personal finance and other requirements.
    'personal_loan' => reqPersonalLoan,
    'other_personal' => reqOtherPersonal,
    'credit_assessment' => reqCreditAssessment,
    'verification_services' => reqVerification,
    'operations_support' => reqOperationsSupport,
    // Retired codes, still shown on older cases.
    'working_capital' => reqWorkingCapital,
    'business_loan' => reqBusinessLoan,
    'term_loan' => reqTermLoan,
    'equipment_finance' => reqEquipmentFinance,
    _ => code,
  };

  String requirementGroup(String code) => switch (code) {
    'business' => groupBusiness,
    'personal' => groupPersonal,
    _ => groupOther,
  };

  String purpose(String code) => switch (code) {
    'working_capital' => purposeWorkingCapital,
    'business_expansion' => purposeBusinessExpansion,
    'machinery' => purposeMachinery,
    'stock_purchase' => purposeStockPurchase,
    'other_business' => purposeOtherBusiness,
    'property' => purposeProperty,
    'debt_consolidation' => purposeDebtConsolidation,
    'home_purchase' => purposeHomePurchase,
    'home_construction' => purposeHomeConstruction,
    'home_renovation' => purposeHomeRenovation,
    'home_extension' => purposeHomeExtension,
    'balance_transfer' => purposeBalanceTransfer,
    'lower_emi' => purposeLowerEmi,
    'top_up' => purposeTopUp,
    _ => purposeOther,
  };

  /// Marketing subtitle shown on the branded product-intake screen.
  String productSubtitle(String code) => switch (code) {
    'unsecured_business_loan' => productSubtitleUnsecured,
    'secured_business_loan' => productSubtitleSecured,
    'loan_against_property' => productSubtitleLap,
    'home_loan' => productSubtitleHome,
    'used_car_refinance' => productSubtitleCarRefinance,
    _ => '',
  };

  /// Feature-chip label for the product-intake header.
  String feature(String key) => switch (key) {
    'quick_approval' => featQuickApproval,
    'flexible_tenure' => featFlexibleTenure,
    'competitive_rates' => featCompetitiveRates,
    'minimal_docs' => featMinimalDocs,
    'higher_amount' => featHigherAmount,
    'lower_rates' => featLowerRates,
    'attractive_rates' => featAttractiveRates,
    'longer_tenure' => featLongerTenure,
    'flexible_repayment' => featFlexibleRepayment,
    'collateral_backed' => featCollateralBacked,
    'high_value' => featHighValue,
    'long_tenure' => featLongTenure,
    'residential_commercial' => featResidentialCommercial,
    'high_eligibility' => featHighEligibility,
    'tax_benefits' => featTaxBenefits,
    'quick_disbursal' => featQuickDisbursal,
    'extra_topup' => featExtraTopup,
    _ => featLowerEmi,
  };

  String stage(String code) => switch (code) {
    'received' => stageReceived,
    'screened' => stageScreened,
    'documents' => stageDocuments,
    'assessment' => stageAssessment,
    'verification' => stageVerification,
    'lender_submission' => stageLenderSubmission,
    'follow_up' => stageFollowUp,
    'decision' => stageDecision,
    'disbursed' => stageDisbursed,
    'rejected' => stageRejected,
    'withdrawn' => stageWithdrawn,
    'decision_approved' => decisionApproved,
    'decision_rejected' => decisionRejected,
    _ => code,
  };

  /// The seven steps the customer sees on the tracker.
  String customerStep(String key) => switch (key) {
    'submitted' => stepSubmitted,
    'documents_verified' => stepDocumentsVerified,
    'credit_assessment' => stepCreditAssessment,
    'lender_matching' => stepLenderMatching,
    'lender_submission' => stepLenderSubmission,
    'decision' => stepDecision,
    _ => stepDisbursement,
  };

  String docType(String code) => switch (code) {
    'pan' => docPan,
    'aadhaar' => docAadhaar,
    'bank_statement' => docBankStatement,
    'gst' => docGst,
    'itr' => docItr,
    'financial_statements' => docFinancials,
    'address_proof' => docAddressProof,
    _ => docBusinessProof,
  };

  String docHint(String code) => switch (code) {
    'pan' => docPanHint,
    'aadhaar' => docAadhaarHint,
    'bank_statement' => docBankStatementHint,
    'gst' => docGstHint,
    'itr' => docItrHint,
    'financial_statements' => docFinancialsHint,
    'address_proof' => docAddressProofHint,
    _ => docBusinessProofHint,
  };

  String docStatus(String status) => switch (status) {
    'verified' => statusVerified,
    'uploaded' => statusUnderReview,
    'rejected' => statusReupload,
    _ => statusPending,
  };

  String category(String key) => switch (key) {
    'identity' => catIdentity,
    'business' => catBusiness,
    'income' => catIncome,
    'banking' => catBanking,
    _ => catAddress,
  };

  String categoryStatus(String status) => switch (status) {
    'verified' => statusVerified,
    'under_review' => statusUnderReview,
    'action_needed' => statusActionNeeded,
    _ => statusPending,
  };

  String leadStatus(String code) => switch (code) {
    'new' => leadNew,
    'contacted' => leadContacted,
    'qualified' => leadQualified,
    _ => leadNotQualified,
  };

  String staffRole(String? code) => switch (code) {
    'sales' => roleSales,
    'credit' => roleCredit,
    'verification' => roleVerification,
    'operations' => roleOperations,
    'collections' => roleCollections,
    _ => roleManagement,
  };

  String applicantType(String? code) => switch (code) {
    'individual' => applicantIndividual,
    'business' => applicantBusiness,
    'professional' => applicantProfessional,
    'company' => applicantCompany,
    _ => '—',
  };

  // Business type is admin-managed master data, stored as the chosen name. Legacy lowercase
  // codes on older rows still map to their friendly labels; any other value shows as-is.
  String businessType(String? code) => switch (code) {
    null || '' => '—',
    'proprietorship' => etProprietorship,
    'partnership' => etPartnership,
    'llp' => businessLlp,
    'private_limited' => etPrivateLimited,
    'public_limited' => etPublicLimited,
    'other' => purposeOther,
    _ => code,
  };

  /// Collateral / property-type label for the secured and LAP screens.
  String collateral(String code) => switch (code) {
    'residential_property' => collateralResidential,
    'commercial_property' => collateralCommercial,
    'industrial_property' => collateralIndustrial,
    'other_property' => collateralOtherProperty,
    _ => collateralOther,
  };

  String riskFlag(String code) => switch (code) {
    'high_credit_utilisation' => riskHighUtilisation,
    'recent_enquiries' => riskRecentEnquiries,
    'late_payments' => riskLatePayments,
    'existing_defaults' => riskDefaults,
    _ => riskLowBalance,
  };

  String readinessParam(String key) => switch (key) {
    'banking' => paramBanking,
    'financials' => paramFinancials,
    'compliance' => paramCompliance,
    'documentation' => paramDocumentation,
    _ => paramStability,
  };

  String readinessBand(String band) => switch (band) {
    'excellent' => bandExcellent,
    'good' => bandGood,
    'fair' => bandFair,
    _ => bandNeedsWork,
  };

  String cibilBand(String band) => switch (band) {
    'excellent' => cibilBandExcellent,
    'good' => cibilBandGood,
    'fair' => cibilBandFair,
    'poor' => cibilBandPoor,
    _ => cibilBandNoHistory,
  };

  String gender(String code) => switch (code) {
    'male' => genderMale,
    'female' => genderFemale,
    _ => genderOther,
  };

  String readinessTip(String key) => switch (key) {
    'upload_bank_statement' => tipBankStatement,
    'add_turnover' => tipTurnover,
    'upload_financial_statements' => tipFinancials,
    'upload_itr' => tipItr,
    'upload_pan' => tipPan,
    'upload_gst' => tipGst,
    'upload_aadhaar' => tipAadhaar,
    'add_business_details' => tipBusinessDetails,
    _ => tipCompleteDocuments,
  };

  String industryName(String code) => switch (code) {
    'manufacturing' => indManufacturing,
    'trading' => indTrading,
    'retail' => indRetail,
    'services' => indServices,
    'it_software' => indItSoftware,
    'healthcare' => indHealthcare,
    'education' => indEducation,
    'construction' => indConstruction,
    'hospitality' => indHospitality,
    'logistics' => indLogistics,
    'agriculture' => indAgriculture,
    'textiles' => indTextiles,
    'food_processing' => indFoodProcessing,
    _ => purposeOther,
  };

  String sla(String state) => switch (state) {
    'breached' => slaBreached,
    'due_today' => slaDueToday,
    'on_track' => slaOnTrack,
    _ => slaClosed,
  };

  String activity(String textKey, String? value) => switch (textKey) {
    'case_created' => activityCaseCreated,
    'case_stage' => activityStage(stage(value ?? '')),
    'document_uploaded' => activityDocUploaded(docType(value ?? '')),
    'document_verified' => activityDocVerified(docType(value ?? '')),
    _ => activityDocRejected(docType(value ?? '')),
  };

  /// "2 hours ago" style.
  String timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return justNow;
    if (d.inHours < 1) return minutesAgo(d.inMinutes);
    if (d.inDays < 1) return hoursAgo(d.inHours);
    return daysAgo(d.inDays);
  }
}

PillTone docStatusTone(String status) => switch (status) {
  'verified' => PillTone.success,
  'uploaded' => PillTone.info,
  'rejected' => PillTone.danger,
  _ => PillTone.warning,
};

PillTone categoryTone(String status) => switch (status) {
  'verified' => PillTone.success,
  'under_review' => PillTone.info,
  'action_needed' => PillTone.danger,
  _ => PillTone.warning,
};

PillTone leadTone(String code) => switch (code) {
  'new' => PillTone.gold,
  'contacted' => PillTone.info,
  'qualified' => PillTone.success,
  _ => PillTone.neutral,
};

PillTone stageTone(String stage) => switch (stage) {
  'disbursed' => PillTone.success,
  'rejected' || 'withdrawn' => PillTone.danger,
  'received' => PillTone.gold,
  _ => PillTone.info,
};

PillTone slaTone(String state) => switch (state) {
  'breached' => PillTone.danger,
  'due_today' => PillTone.warning,
  'on_track' => PillTone.success,
  _ => PillTone.neutral,
};

IconData requirementIcon(String code) => switch (code) {
  // Current "Product" group.
  'unsecured_business_loan' => Icons.account_balance_outlined,
  'secured_business_loan' => Icons.storefront_outlined,
  'loan_against_property' => Icons.home_work_outlined,
  'home_loan' => Icons.house_outlined,
  'used_car_refinance' => Icons.directions_car_outlined,
  // Personal finance and other requirements.
  'personal_loan' => Icons.person_outline,
  'other_personal' => Icons.more_horiz,
  'credit_assessment' => Icons.speed_outlined,
  'verification_services' => Icons.verified_user_outlined,
  'operations_support' => Icons.support_agent_outlined,
  // Retired codes, still shown on older cases.
  'working_capital' => Icons.account_balance_wallet_outlined,
  'business_loan' => Icons.storefront_outlined,
  'term_loan' => Icons.event_note_outlined,
  'equipment_finance' => Icons.precision_manufacturing_outlined,
  _ => Icons.support_agent_outlined,
};

IconData purposeIcon(String code) => switch (code) {
  'working_capital' => Icons.account_balance_wallet_outlined,
  'business_expansion' => Icons.trending_up,
  'machinery' => Icons.precision_manufacturing_outlined,
  'stock_purchase' => Icons.inventory_2_outlined,
  'other_business' => Icons.business_center_outlined,
  'property' => Icons.apartment_outlined,
  'debt_consolidation' => Icons.merge_type,
  'home_purchase' => Icons.house_outlined,
  'home_construction' => Icons.construction_outlined,
  'home_renovation' => Icons.handyman_outlined,
  'home_extension' => Icons.add_home_outlined,
  'balance_transfer' => Icons.swap_horiz,
  'lower_emi' => Icons.trending_down,
  'top_up' => Icons.add_circle_outline,
  _ => Icons.more_horiz,
};

/// Icon for a product feature chip (see [Labels.feature]).
IconData featureIcon(String key) => switch (key) {
  'quick_approval' => Icons.bolt_outlined,
  'flexible_tenure' => Icons.event_available_outlined,
  'competitive_rates' => Icons.percent_outlined,
  'minimal_docs' => Icons.description_outlined,
  'higher_amount' => Icons.rocket_launch_outlined,
  'lower_rates' => Icons.percent_outlined,
  'attractive_rates' => Icons.percent_outlined,
  'longer_tenure' => Icons.schedule_outlined,
  'flexible_repayment' => Icons.shield_outlined,
  'collateral_backed' => Icons.verified_user_outlined,
  'high_value' => Icons.account_balance_outlined,
  'long_tenure' => Icons.calendar_month_outlined,
  'residential_commercial' => Icons.apartment_outlined,
  'high_eligibility' => Icons.how_to_reg_outlined,
  'tax_benefits' => Icons.savings_outlined,
  'quick_disbursal' => Icons.bolt_outlined,
  'extra_topup' => Icons.add_circle_outline,
  _ => Icons.payments_outlined,
};

/// Icon for a collateral / property-type tile on the secured and LAP screens.
IconData collateralIcon(String code) => switch (code) {
  'residential_property' => Icons.home_outlined,
  'commercial_property' => Icons.apartment_outlined,
  'industrial_property' => Icons.factory_outlined,
  _ => Icons.directions_car_outlined,
};

/// Resolves a localized section title, subtitle, field label or hint key used by the
/// declarative product-field engine (LAP and future configurable products).
String productText(AppLocalizations l, String key) => switch (key) {
  'lapPropertyTypeTitle' => l.lapPropertyTypeTitle,
  'lapPropertyTypeSubtitle' => l.lapPropertyTypeSubtitle,
  'lapPropertyDetailsTitle' => l.lapPropertyDetailsTitle,
  'lapPropertyDetailsSubtitle' => l.lapPropertyDetailsSubtitle,
  'lapLoanDetailsTitle' => l.lapLoanDetailsTitle,
  'lapLoanDetailsSubtitle' => l.lapLoanDetailsSubtitle,
  'businessDetailsTitle' => l.businessDetailsTitle,
  'lapBusinessDetailsSubtitle' => l.lapBusinessDetailsSubtitle,
  'propertyLocationLabel' => l.propertyLocationLabel,
  'propertyLocationHint' => l.propertyLocationHint,
  'propertyOwnershipLabel' => l.propertyOwnershipLabel,
  'propertyOwnershipHint' => l.propertyOwnershipHint,
  'estimatedValueLabel' => l.estimatedValueLabel,
  'estimatedValueHint' => l.estimatedValueHint,
  'loanTenureLabel' => l.loanTenureLabel,
  'loanTenureHint' => l.loanTenureHint,
  'purposeOfLoanLabel' => l.purposeOfLoanLabel,
  'purposeOfLoanHint' => l.purposeOfLoanHint,
  'employmentTypeLabel' => l.employmentTypeLabel,
  'employmentTypeHint' => l.employmentTypeHint,
  'businessConstitutionLabel' => l.businessConstitutionLabel,
  'businessConstitutionHint' => l.businessConstitutionHint,
  'businessVintageLabel' => l.businessVintageLabel,
  'businessVintageHint' => l.businessVintageHint,
  'annualTurnoverLabel' => l.annualTurnoverLabel,
  'annualTurnoverHint' => l.annualTurnoverHint,
  'monthlyIncomeLabel' => l.monthlyIncomeLabel,
  'monthlyIncomeHint' => l.monthlyIncomeHint,
  // Home loan
  'hlLoanPurposeTitle' => l.hlLoanPurposeTitle,
  'hlLoanPurposeSubtitle' => l.hlLoanPurposeSubtitle,
  'hlPropertyDetailsSubtitle' => l.hlPropertyDetailsSubtitle,
  'hlLoanDetailsSubtitle' => l.hlLoanDetailsSubtitle,
  'hlApplicantDetailsTitle' => l.hlApplicantDetailsTitle,
  'hlApplicantDetailsSubtitle' => l.hlApplicantDetailsSubtitle,
  'homePropertyTypeLabel' => l.homePropertyTypeLabel,
  'homePropertyTypeHint' => l.homePropertyTypeHint,
  'applicantTypeLabel' => l.applicantTypeLabel,
  'applicantTypeHint' => l.applicantTypeHint,
  'salariedCategoryLabel' => l.salariedCategoryLabel,
  'salariedCategoryHint' => l.salariedCategoryHint,
  'selfEmployedCategoryLabel' => l.selfEmployedCategoryLabel,
  'selfEmployedCategoryHint' => l.selfEmployedCategoryHint,
  'occupationLabel' => l.occupationLabel,
  'occupationHint' => l.occupationHint,
  'expectedEmiLabel' => l.expectedEmiLabel,
  'personalDetailsTitle' => l.personalDetailsTitle,
  'coApplicantTitle' => l.coApplicantTitle,
  'coApplicantSubtitle' => l.coApplicantSubtitle,
  'coApplicantNameLabel' => l.coApplicantNameLabel,
  'coApplicantRelationshipLabel' => l.coApplicantRelationshipLabel,
  'coApplicantRelationshipHint' => l.coApplicantRelationshipHint,
  'coApplicantMobileLabel' => l.coApplicantMobileLabel,
  // Used car refinance
  'ucrLoanDetailsSubtitle' => l.ucrLoanDetailsSubtitle,
  'ucrApplicantTypeTitle' => l.ucrApplicantTypeTitle,
  'ucrApplicantTypeSubtitle' => l.ucrApplicantTypeSubtitle,
  'ucrVehicleDetailsTitle' => l.ucrVehicleDetailsTitle,
  'ucrVehicleDetailsSubtitle' => l.ucrVehicleDetailsSubtitle,
  'vehicleBrandLabel' => l.vehicleBrandLabel,
  'vehicleBrandHint' => l.vehicleBrandHint,
  'vehicleModelLabel' => l.vehicleModelLabel,
  'vehicleModelHint' => l.vehicleModelHint,
  'modelYearLabel' => l.modelYearLabel,
  'modelYearHint' => l.modelYearHint,
  'registrationNumberLabel' => l.registrationNumberLabel,
  'registrationNumberHint' => l.registrationNumberHint,
  'ownerTypeLabel' => l.ownerTypeLabel,
  'ownerTypeHint' => l.ownerTypeHint,
  'onRoadValueLabel' => l.onRoadValueLabel,
  'onRoadValueHint' => l.onRoadValueHint,
  'applicantNameLabel' => l.applicantNameLabel,
  'applicantNameHint' => l.applicantNameHint,
  'applicantMobileLabel' => l.applicantMobileLabel,
  'applicantMobileHint' => l.applicantMobileHint,
  'applicantEmailLabel' => l.applicantEmailLabel,
  'applicantEmailHint' => l.applicantEmailHint,
  _ => key,
};

IconData docIcon(String code) => switch (code) {
  'pan' => Icons.credit_card,
  'aadhaar' => Icons.fingerprint,
  'bank_statement' => Icons.account_balance_outlined,
  'gst' => Icons.receipt_long_outlined,
  'itr' => Icons.request_quote_outlined,
  'financial_statements' => Icons.insert_chart_outlined,
  'address_proof' => Icons.home_outlined,
  _ => Icons.business_center_outlined,
};

IconData categoryIcon(String key) => switch (key) {
  'identity' => Icons.badge_outlined,
  'business' => Icons.business_outlined,
  'income' => Icons.request_quote_outlined,
  'banking' => Icons.account_balance_outlined,
  _ => Icons.home_outlined,
};

/**
 * Per-product content for the branded product-intake form (the "Product" group). Port of
 * client/lib/models/product_content.dart: keep the two in step.
 */
import {
  Banknote,
  Building,
  Building2,
  CalendarCheck,
  CalendarDays,
  CirclePlus,
  Clock,
  FileText,
  Hammer,
  House,
  HousePlus,
  Landmark,
  type LucideIcon,
  MoreHorizontal,
  Package,
  Percent,
  PiggyBank,
  Rocket,
  Shield,
  ShieldCheck,
  TrendingDown,
  TrendingUp,
  UserCheck,
  Wrench,
  Zap,
  ArrowLeftRight,
  Cog,
  Briefcase,
  Wallet,
  Combine,
} from 'lucide-react'

import { t } from '@/i18n'

export type FieldKind = 'amount' | 'grid' | 'config' | 'text' | 'number' | 'emi' | 'profileSummary'

export interface ProductField {
  key: string
  kind: FieldKind
  labelKey?: string
  hintKey?: string
  gridCodes?: string[]
  /** How a grid's tiles are labelled: collateral codes or purpose codes. */
  gridLabels?: 'collateral' | 'purpose'
  /** config_options category for a config field. */
  category?: string
  /** Key in the case `details` JSON (defaults to key). */
  detailKey?: string
  dependsOnKey?: string
  dependsOnValues?: string[]
  dependsOnExcludedValues?: string[]
  required?: boolean
  tenureKey?: string
  display?: 'dropdown' | 'cards'
  prefillKey?: 'full_name' | 'phone' | 'email'
  numeric?: boolean
}

export interface ProductSection {
  titleKey: string
  subtitleKey?: string
  fields: ProductField[]
  optional?: boolean
}

export interface ProductContent {
  features: string[]
  purposes?: string[]
  collateralTypes?: string[]
  sections?: ProductSection[]
  showBusinessType?: boolean
  showBusinessDetails?: boolean
  showNotes?: boolean
}

/** Resolves a text key used by the declarative engine (titles, labels, hints). */
export const productText = (key: string | undefined): string => {
  if (!key) return ''
  const value = (t as Record<string, unknown>)[key]
  return typeof value === 'string' ? value : key
}

const applicantTypeFields: ProductField[] = [
  { key: 'salaried_category', kind: 'config', category: 'salaried_category', labelKey: 'salariedCategoryLabel', hintKey: 'salariedCategoryHint', dependsOnKey: 'employment_type', dependsOnValues: ['Salaried'] },
  { key: 'self_employed_category', kind: 'config', category: 'self_employed_category', labelKey: 'selfEmployedCategoryLabel', hintKey: 'selfEmployedCategoryHint', dependsOnKey: 'employment_type', dependsOnValues: ['Self-Employed'] },
  { key: 'professional_occupation', kind: 'config', category: 'professional_occupation', detailKey: 'occupation', labelKey: 'occupationLabel', hintKey: 'occupationHint', dependsOnKey: 'self_employed_category', dependsOnValues: ['Professional'] },
  { key: 'non_professional_occupation', kind: 'config', category: 'non_professional_occupation', detailKey: 'occupation', labelKey: 'occupationLabel', hintKey: 'occupationHint', dependsOnKey: 'self_employed_category', dependsOnValues: ['Non-Professional / Business Owner'] },
  { key: 'business_constitution', kind: 'config', category: 'business_constitution', labelKey: 'businessConstitutionLabel', hintKey: 'businessConstitutionHint', dependsOnKey: 'employment_type', dependsOnValues: ['Business Owner'] },
  { key: 'business_vintage', kind: 'text', labelKey: 'businessVintageLabel', hintKey: 'businessVintageHint', required: false, dependsOnKey: 'employment_type', dependsOnExcludedValues: ['Salaried'] },
  { key: 'annual_turnover', kind: 'number', labelKey: 'annualTurnoverLabel', hintKey: 'annualTurnoverHint', required: false, dependsOnKey: 'employment_type', dependsOnExcludedValues: ['Salaried'] },
  { key: 'monthly_income', kind: 'number', labelKey: 'monthlyIncomeLabel', hintKey: 'monthlyIncomeHint', dependsOnKey: 'employment_type', dependsOnValues: ['Salaried'] },
]

const coApplicantSection = (numericMobile: boolean): ProductSection => ({
  titleKey: 'coApplicantTitle',
  subtitleKey: 'coApplicantSubtitle',
  optional: true,
  fields: [
    { key: 'coapplicant_name', kind: 'text', detailKey: 'coapplicant_name', labelKey: 'coApplicantNameLabel', required: false },
    { key: 'coapplicant_relationship', kind: 'config', category: 'coapplicant_relationship', detailKey: 'coapplicant_relationship', labelKey: 'coApplicantRelationshipLabel', hintKey: 'coApplicantRelationshipHint', required: false },
    { key: 'coapplicant_mobile', kind: 'text', numeric: numericMobile, detailKey: 'coapplicant_mobile', labelKey: 'coApplicantMobileLabel', required: false },
  ],
})

export const PRODUCT_CONTENTS: Record<string, ProductContent> = {
  unsecured_business_loan: {
    features: ['quick_approval', 'flexible_tenure', 'competitive_rates', 'minimal_docs'],
    purposes: ['working_capital', 'business_expansion', 'stock_purchase', 'machinery', 'other_business'],
    showBusinessType: true,
    showBusinessDetails: true,
    showNotes: true,
  },
  secured_business_loan: {
    features: ['higher_amount', 'lower_rates', 'longer_tenure', 'flexible_repayment'],
    purposes: ['working_capital', 'business_expansion', 'stock_purchase', 'machinery', 'other_business'],
    collateralTypes: ['residential_property', 'commercial_property', 'industrial_property', 'other_assets'],
    showBusinessType: true,
    showBusinessDetails: true,
    showNotes: true,
  },
  loan_against_property: {
    features: ['higher_amount', 'attractive_rates', 'longer_tenure', 'flexible_repayment'],
    showNotes: true,
    sections: [
      {
        titleKey: 'lapPropertyTypeTitle',
        subtitleKey: 'lapPropertyTypeSubtitle',
        fields: [{ key: 'property_type', kind: 'grid', gridCodes: ['residential_property', 'commercial_property', 'industrial_property', 'other_property'] }],
      },
      {
        titleKey: 'lapPropertyDetailsTitle',
        subtitleKey: 'lapPropertyDetailsSubtitle',
        fields: [
          { key: 'property_location', kind: 'config', category: 'property_location', labelKey: 'propertyLocationLabel', hintKey: 'propertyLocationHint' },
          { key: 'property_ownership_type', kind: 'config', category: 'property_ownership_type', labelKey: 'propertyOwnershipLabel', hintKey: 'propertyOwnershipHint' },
          { key: 'estimated_property_value', kind: 'number', labelKey: 'estimatedValueLabel', hintKey: 'estimatedValueHint' },
        ],
      },
      {
        titleKey: 'lapLoanDetailsTitle',
        subtitleKey: 'lapLoanDetailsSubtitle',
        fields: [
          { key: 'loan_tenure', kind: 'config', category: 'loan_tenure', labelKey: 'loanTenureLabel', hintKey: 'loanTenureHint' },
          { key: 'loan_purpose', kind: 'config', category: 'loan_purpose', labelKey: 'purposeOfLoanLabel', hintKey: 'purposeOfLoanHint' },
          { key: 'expected_emi', kind: 'emi', labelKey: 'expectedEmiLabel', tenureKey: 'loan_tenure' },
        ],
      },
      {
        titleKey: 'ucrApplicantTypeTitle',
        subtitleKey: 'lapBusinessDetailsSubtitle',
        fields: [{ key: 'employment_type', kind: 'config', category: 'employment_type', labelKey: 'applicantTypeLabel', hintKey: 'applicantTypeHint' }, ...applicantTypeFields],
      },
    ],
  },
  home_loan: {
    features: ['quick_approval', 'attractive_rates', 'longer_tenure', 'minimal_docs'],
    showNotes: true,
    sections: [
      {
        titleKey: 'hlLoanPurposeTitle',
        subtitleKey: 'hlLoanPurposeSubtitle',
        fields: [
          {
            key: 'loan_purpose',
            kind: 'grid',
            gridLabels: 'purpose',
            detailKey: 'loan_purpose',
            gridCodes: ['home_purchase', 'home_construction', 'home_renovation', 'home_extension', 'balance_transfer', 'other'],
          },
        ],
      },
      {
        titleKey: 'lapPropertyDetailsTitle',
        subtitleKey: 'hlPropertyDetailsSubtitle',
        fields: [
          { key: 'home_property_type', kind: 'config', category: 'home_property_type', detailKey: 'property_type', labelKey: 'homePropertyTypeLabel', hintKey: 'homePropertyTypeHint' },
          { key: 'property_location', kind: 'config', category: 'property_location', labelKey: 'propertyLocationLabel', hintKey: 'propertyLocationHint' },
          { key: 'property_ownership_type', kind: 'config', category: 'property_ownership_type', labelKey: 'propertyOwnershipLabel', hintKey: 'propertyOwnershipHint' },
          { key: 'estimated_property_value', kind: 'number', labelKey: 'estimatedValueLabel', hintKey: 'estimatedValueHint' },
        ],
      },
      {
        titleKey: 'lapLoanDetailsTitle',
        subtitleKey: 'hlLoanDetailsSubtitle',
        fields: [
          { key: 'loan_tenure', kind: 'config', category: 'loan_tenure', labelKey: 'loanTenureLabel', hintKey: 'loanTenureHint' },
          { key: 'expected_emi', kind: 'emi', labelKey: 'expectedEmiLabel', tenureKey: 'loan_tenure' },
        ],
      },
      {
        titleKey: 'ucrApplicantTypeTitle',
        subtitleKey: 'hlApplicantDetailsSubtitle',
        fields: [
          { key: 'employment_type', kind: 'config', category: 'employment_type', labelKey: 'applicantTypeLabel', hintKey: 'applicantTypeHint' },
          ...applicantTypeFields,
          { key: 'personal_details', kind: 'profileSummary', labelKey: 'personalDetailsTitle' },
        ],
      },
      coApplicantSection(false),
    ],
  },
  used_car_refinance: {
    features: ['quick_approval', 'attractive_rates', 'flexible_tenure', 'minimal_docs'],
    showNotes: true,
    sections: [
      {
        titleKey: 'lapLoanDetailsTitle',
        subtitleKey: 'ucrLoanDetailsSubtitle',
        fields: [
          { key: 'amount', kind: 'amount' },
          { key: 'loan_tenure', kind: 'config', category: 'loan_tenure', labelKey: 'loanTenureLabel', hintKey: 'loanTenureHint' },
          { key: 'expected_emi', kind: 'emi', labelKey: 'expectedEmiLabel', tenureKey: 'loan_tenure' },
        ],
      },
      {
        titleKey: 'ucrVehicleDetailsTitle',
        subtitleKey: 'ucrVehicleDetailsSubtitle',
        fields: [
          { key: 'vehicle_brand', kind: 'config', category: 'vehicle_brand', detailKey: 'vehicle_brand', labelKey: 'vehicleBrandLabel', hintKey: 'vehicleBrandHint' },
          { key: 'vehicle_model', kind: 'text', detailKey: 'vehicle_model', labelKey: 'vehicleModelLabel', hintKey: 'vehicleModelHint' },
          { key: 'model_year', kind: 'text', numeric: true, detailKey: 'model_year', labelKey: 'modelYearLabel', hintKey: 'modelYearHint' },
          { key: 'registration_number', kind: 'text', detailKey: 'registration_number', labelKey: 'registrationNumberLabel', hintKey: 'registrationNumberHint' },
          { key: 'owner_type', kind: 'config', category: 'owner_type', detailKey: 'owner_type', labelKey: 'ownerTypeLabel', hintKey: 'ownerTypeHint' },
          { key: 'on_road_value', kind: 'number', detailKey: 'on_road_value', labelKey: 'onRoadValueLabel', hintKey: 'onRoadValueHint' },
        ],
      },
      {
        titleKey: 'ucrApplicantTypeTitle',
        subtitleKey: 'ucrApplicantTypeSubtitle',
        fields: [{ key: 'employment_type', kind: 'config', category: 'employment_type', display: 'cards', labelKey: 'applicantTypeLabel' }, ...applicantTypeFields],
      },
      {
        titleKey: 'hlApplicantDetailsTitle',
        subtitleKey: 'hlApplicantDetailsSubtitle',
        fields: [
          { key: 'applicant_name', kind: 'text', detailKey: 'applicant_name', labelKey: 'applicantNameLabel', hintKey: 'applicantNameHint', prefillKey: 'full_name' },
          { key: 'applicant_mobile', kind: 'text', numeric: true, detailKey: 'applicant_mobile', labelKey: 'applicantMobileLabel', hintKey: 'applicantMobileHint', prefillKey: 'phone' },
          { key: 'applicant_email', kind: 'text', detailKey: 'applicant_email', labelKey: 'applicantEmailLabel', hintKey: 'applicantEmailHint', prefillKey: 'email', required: false },
          { key: 'personal_details', kind: 'profileSummary', labelKey: 'personalDetailsTitle' },
        ],
      },
      coApplicantSection(true),
    ],
  },
}

// ---- labels and icons for features and purposes ----

const featureLabels: Record<string, string> = {
  quick_approval: t.featQuickApproval,
  flexible_tenure: t.featFlexibleTenure,
  competitive_rates: t.featCompetitiveRates,
  minimal_docs: t.featMinimalDocs,
  higher_amount: t.featHigherAmount,
  lower_rates: t.featLowerRates,
  attractive_rates: t.featAttractiveRates,
  longer_tenure: t.featLongerTenure,
  flexible_repayment: t.featFlexibleRepayment,
  collateral_backed: t.featCollateralBacked,
  high_value: t.featHighValue,
  long_tenure: t.featLongTenure,
  residential_commercial: t.featResidentialCommercial,
  high_eligibility: t.featHighEligibility,
  tax_benefits: t.featTaxBenefits,
  quick_disbursal: t.featQuickDisbursal,
  extra_topup: t.featExtraTopup,
}
export const featureLabel = (key: string) => featureLabels[key] ?? t.featLowerEmi

const featureIcons: Record<string, LucideIcon> = {
  quick_approval: Zap,
  flexible_tenure: CalendarCheck,
  competitive_rates: Percent,
  minimal_docs: FileText,
  higher_amount: Rocket,
  lower_rates: Percent,
  attractive_rates: Percent,
  longer_tenure: Clock,
  flexible_repayment: Shield,
  collateral_backed: ShieldCheck,
  high_value: Landmark,
  long_tenure: CalendarDays,
  residential_commercial: Building2,
  high_eligibility: UserCheck,
  tax_benefits: PiggyBank,
  quick_disbursal: Zap,
  extra_topup: CirclePlus,
}
export const featureIcon = (key: string): LucideIcon => featureIcons[key] ?? Banknote

const purposeIcons: Record<string, LucideIcon> = {
  working_capital: Wallet,
  business_expansion: TrendingUp,
  machinery: Cog,
  stock_purchase: Package,
  other_business: Briefcase,
  property: Building,
  debt_consolidation: Combine,
  home_purchase: House,
  home_construction: Hammer,
  home_renovation: Wrench,
  home_extension: HousePlus,
  balance_transfer: ArrowLeftRight,
  lower_emi: TrendingDown,
  top_up: CirclePlus,
}
export const purposeIcon = (code: string): LucideIcon => purposeIcons[code] ?? MoreHorizontal

export const productSubtitle = (code: string) =>
  ({
    unsecured_business_loan: t.productSubtitleUnsecured,
    secured_business_loan: t.productSubtitleSecured,
    loan_against_property: t.productSubtitleLap,
    home_loan: t.productSubtitleHome,
    used_car_refinance: t.productSubtitleCarRefinance,
  })[code] ?? ''

/** Approximate monthly instalment; tenure is the largest year figure in e.g. "10-15 years". */
export function estimateEmi(principal: number, tenure: string | undefined, annualRatePct: number): number | null {
  if (!tenure) return null
  const years = Math.max(0, ...(tenure.match(/\d+/g) ?? []).map(Number))
  if (years <= 0) return null
  const n = years * 12
  const r = annualRatePct / 12 / 100
  if (r === 0) return Math.round(principal / n)
  const f = Math.pow(1 + r, n)
  return Math.round((principal * r * f) / (f - 1))
}

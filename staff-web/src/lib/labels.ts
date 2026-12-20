/** Labels, tones and icons for the codes the API uses (port of client/lib/l10n/labels.dart). */
import {
  Building,
  Building2,
  Car,
  ChartColumn,
  CreditCard,
  Factory,
  Fingerprint,
  Gauge,
  Headset,
  House,
  IdCard,
  Landmark,
  type LucideIcon,
  MoreHorizontal,
  Receipt,
  ReceiptText,
  ShieldCheck,
  Store,
  User,
  Wallet,
  Briefcase,
  CalendarRange,
  Cog,
} from 'lucide-react'

import { t } from '@/i18n'
import type { PillTone } from '@/components/ui'

const pick = (map: Record<string, string>, code: string | null | undefined, fallback: string) =>
  (code != null && map[code]) || fallback

export const requirementLabel = (code: string) =>
  pick(
    {
      unsecured_business_loan: t.reqUnsecuredBusinessLoan,
      secured_business_loan: t.reqSecuredBusinessLoan,
      loan_against_property: t.reqLoanAgainstProperty,
      home_loan: t.reqHomeLoan,
      used_car_refinance: t.reqUsedCarRefinance,
      personal_loan: t.reqPersonalLoan,
      other_personal: t.reqOtherPersonal,
      credit_assessment: t.reqCreditAssessment,
      verification_services: t.reqVerification,
      operations_support: t.reqOperationsSupport,
      working_capital: t.reqWorkingCapital,
      business_loan: t.reqBusinessLoan,
      term_loan: t.reqTermLoan,
      equipment_finance: t.reqEquipmentFinance,
    },
    code,
    code,
  )

export const requirementGroupLabel = (code: string) =>
  code === 'business' ? t.groupBusiness : code === 'personal' ? t.groupPersonal : t.groupOther

export const purposeLabel = (code: string) =>
  pick(
    {
      working_capital: t.purposeWorkingCapital,
      business_expansion: t.purposeBusinessExpansion,
      machinery: t.purposeMachinery,
      stock_purchase: t.purposeStockPurchase,
      other_business: t.purposeOtherBusiness,
      property: t.purposeProperty,
      debt_consolidation: t.purposeDebtConsolidation,
      home_purchase: t.purposeHomePurchase,
      home_construction: t.purposeHomeConstruction,
      home_renovation: t.purposeHomeRenovation,
      home_extension: t.purposeHomeExtension,
      balance_transfer: t.purposeBalanceTransfer,
      lower_emi: t.purposeLowerEmi,
      top_up: t.purposeTopUp,
    },
    code,
    t.purposeOther,
  )

export const stageLabel = (code: string) =>
  pick(
    {
      received: t.stageReceived,
      screened: t.stageScreened,
      documents: t.stageDocuments,
      assessment: t.stageAssessment,
      verification: t.stageVerification,
      lender_submission: t.stageLenderSubmission,
      follow_up: t.stageFollowUp,
      decision: t.stageDecision,
      disbursed: t.stageDisbursed,
      rejected: t.stageRejected,
      withdrawn: t.stageWithdrawn,
      decision_approved: t.decisionApproved,
      decision_rejected: t.decisionRejected,
    },
    code,
    code,
  )

export const docTypeLabel = (code: string) =>
  pick(
    {
      pan: t.docPan,
      aadhaar: t.docAadhaar,
      bank_statement: t.docBankStatement,
      gst: t.docGst,
      itr: t.docItr,
      financial_statements: t.docFinancials,
      address_proof: t.docAddressProof,
    },
    code,
    t.docBusinessProof,
  )

export const docStatusLabel = (status: string) =>
  pick({ verified: t.statusVerified, uploaded: t.statusUnderReview, rejected: t.statusReupload }, status, t.statusPending)

export const categoryLabel = (key: string) =>
  pick({ identity: t.catIdentity, business: t.catBusiness, income: t.catIncome, banking: t.catBanking }, key, t.catAddress)

export const categoryStatusLabel = (status: string) =>
  pick({ verified: t.statusVerified, under_review: t.statusUnderReview, action_needed: t.statusActionNeeded }, status, t.statusPending)

export const leadStatusLabel = (code: string) =>
  pick({ new: t.leadNew, contacted: t.leadContacted, qualified: t.leadQualified }, code, t.leadNotQualified)

export const staffRoleLabel = (code: string | null | undefined) =>
  pick(
    { sales: t.roleSales, credit: t.roleCredit, verification: t.roleVerification, operations: t.roleOperations, collections: t.roleCollections },
    code,
    t.roleManagement,
  )

export const applicantTypeLabel = (code: string | null | undefined) =>
  pick(
    { individual: t.applicantIndividual, business: t.applicantBusiness, professional: t.applicantProfessional, company: t.applicantCompany },
    code,
    '—',
  )

/** Business type is admin-managed (a chosen name); legacy codes on older rows map to labels. */
export const businessTypeLabel = (code: string | null | undefined) => {
  if (!code) return '—'
  return pick(
    {
      proprietorship: t.etProprietorship,
      partnership: t.etPartnership,
      llp: t.businessLlp,
      private_limited: t.etPrivateLimited,
      public_limited: t.etPublicLimited,
      other: t.purposeOther,
    },
    code,
    code,
  )
}

export const collateralLabel = (code: string) =>
  pick(
    {
      residential_property: t.collateralResidential,
      commercial_property: t.collateralCommercial,
      industrial_property: t.collateralIndustrial,
      other_property: t.collateralOtherProperty,
    },
    code,
    t.collateralOther,
  )

export const riskFlagLabel = (code: string) =>
  pick(
    {
      high_credit_utilisation: t.riskHighUtilisation,
      recent_enquiries: t.riskRecentEnquiries,
      late_payments: t.riskLatePayments,
      existing_defaults: t.riskDefaults,
    },
    code,
    t.riskLowBalance,
  )

export const readinessParamLabel = (key: string) =>
  pick(
    { banking: t.paramBanking, financials: t.paramFinancials, compliance: t.paramCompliance, documentation: t.paramDocumentation },
    key,
    t.paramStability,
  )

export const readinessBandLabel = (band: string) =>
  pick({ excellent: t.bandExcellent, good: t.bandGood, fair: t.bandFair }, band, t.bandNeedsWork)

export const cibilBandLabel = (band: string) =>
  pick(
    { excellent: t.cibilBandExcellent, good: t.cibilBandGood, fair: t.cibilBandFair, poor: t.cibilBandPoor },
    band,
    t.cibilBandNoHistory,
  )

export const genderLabel = (code: string) => pick({ male: t.genderMale, female: t.genderFemale }, code, t.genderOther)

export const readinessTipLabel = (key: string) =>
  pick(
    {
      upload_bank_statement: t.tipBankStatement,
      add_turnover: t.tipTurnover,
      upload_financial_statements: t.tipFinancials,
      upload_itr: t.tipItr,
      upload_pan: t.tipPan,
      upload_gst: t.tipGst,
      upload_aadhaar: t.tipAadhaar,
      add_business_details: t.tipBusinessDetails,
    },
    key,
    t.tipCompleteDocuments,
  )

export const industryLabel = (code: string) =>
  pick(
    {
      manufacturing: t.indManufacturing,
      trading: t.indTrading,
      retail: t.indRetail,
      services: t.indServices,
      it_software: t.indItSoftware,
      healthcare: t.indHealthcare,
      education: t.indEducation,
      construction: t.indConstruction,
      hospitality: t.indHospitality,
      logistics: t.indLogistics,
      agriculture: t.indAgriculture,
      textiles: t.indTextiles,
      food_processing: t.indFoodProcessing,
    },
    code,
    t.purposeOther,
  )

export const slaLabel = (state: string) =>
  pick({ breached: t.slaBreached, due_today: t.slaDueToday, on_track: t.slaOnTrack }, state, t.slaClosed)

/** "2 hours ago" style. */
export function timeAgo(iso: string, now = Date.now()): string {
  const ms = now - new Date(iso).getTime()
  const minutes = Math.floor(ms / 60_000)
  if (minutes < 1) return t.justNow
  if (minutes < 60) return t.minutesAgo(minutes)
  const hours = Math.floor(minutes / 60)
  if (hours < 24) return t.hoursAgo(hours)
  return t.daysAgo(Math.floor(hours / 24))
}

// ---- tones ----

export const docStatusTone = (status: string): PillTone =>
  status === 'verified' ? 'success' : status === 'uploaded' ? 'info' : status === 'rejected' ? 'danger' : 'warning'

export const categoryTone = (status: string): PillTone =>
  status === 'verified' ? 'success' : status === 'under_review' ? 'info' : status === 'action_needed' ? 'danger' : 'warning'

export const leadTone = (code: string): PillTone =>
  code === 'new' ? 'gold' : code === 'contacted' ? 'info' : code === 'qualified' ? 'success' : 'neutral'

export const stageTone = (stage: string): PillTone =>
  stage === 'disbursed' ? 'success' : stage === 'rejected' || stage === 'withdrawn' ? 'danger' : stage === 'received' ? 'gold' : 'info'

export const slaTone = (state: string): PillTone =>
  state === 'breached' ? 'danger' : state === 'due_today' ? 'warning' : state === 'on_track' ? 'success' : 'neutral'

// ---- icons ----

const requirementIcons: Record<string, LucideIcon> = {
  unsecured_business_loan: Landmark,
  secured_business_loan: Store,
  loan_against_property: Building,
  home_loan: House,
  used_car_refinance: Car,
  personal_loan: User,
  other_personal: MoreHorizontal,
  credit_assessment: Gauge,
  verification_services: ShieldCheck,
  operations_support: Headset,
  working_capital: Wallet,
  business_loan: Store,
  term_loan: CalendarRange,
  equipment_finance: Cog,
}
export const requirementIcon = (code: string): LucideIcon => requirementIcons[code] ?? Headset

const docIcons: Record<string, LucideIcon> = {
  pan: CreditCard,
  aadhaar: Fingerprint,
  bank_statement: Landmark,
  gst: ReceiptText,
  itr: Receipt,
  financial_statements: ChartColumn,
  address_proof: House,
}
export const docIcon = (code: string): LucideIcon => docIcons[code] ?? Briefcase

const categoryIcons: Record<string, LucideIcon> = {
  identity: IdCard,
  business: Building2,
  income: Receipt,
  banking: Landmark,
}
export const categoryIcon = (key: string): LucideIcon => categoryIcons[key] ?? House

export const collateralIcon = (code: string): LucideIcon =>
  code === 'residential_property' ? House : code === 'commercial_property' ? Building2 : code === 'industrial_property' ? Factory : Car


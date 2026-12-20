/** Shapes returned by the AGCC API (see backend/app/case_schemas.py and schemas.py). */

export type StaffRole = 'sales' | 'credit' | 'verification' | 'operations' | 'collections' | 'management'

export interface SessionUser {
  id: string
  role: 'customer' | 'agent' | 'staff'
  phone: string | null
  email: string | null
  full_name: string
  status: 'active' | 'pending' | 'suspended'
  staff_role: StaffRole | null
  created_at: string
}

export type Stage =
  | 'received'
  | 'screened'
  | 'documents'
  | 'assessment'
  | 'verification'
  | 'lender_submission'
  | 'follow_up'
  | 'decision'
  | 'disbursed'
  | 'rejected'
  | 'withdrawn'

export type LeadStatus = 'new' | 'contacted' | 'qualified' | 'not_qualified'
export type SlaState = 'breached' | 'due_today' | 'on_track' | 'closed'

export interface CaseSummary {
  id: string
  case_number: string
  requirement: string
  amount: number | null
  purpose: string | null
  stage: Stage
  lead_status: LeadStatus
  decision: string | null
  customer_id: string
  customer_name: string
  customer_phone: string | null
  city: string | null
  agent_name: string | null
  assigned_to: string | null
  assigned_name: string | null
  sla_due_at: string
  sla_state: SlaState
  created_at: string
  updated_at: string
}

export interface CustomerProfile {
  full_name: string
  phone: string | null
  email: string | null
  city: string | null
  applicant_type: string | null
  business_name: string | null
  business_type: string | null
  business_vintage: string | null
  industry: string | null
  year_established: number | null
  annual_turnover: number | null
}

export interface Readiness {
  score: number
  band: 'excellent' | 'good' | 'fair' | 'needs_work'
  parameters: Record<string, number>
  tips: string[]
}

export interface CreditScore {
  score: number | null
  band: 'excellent' | 'good' | 'fair' | 'poor' | 'no_history'
  min_score: number
  max_score: number
  pan_last4: string
  name: string
  gender: 'male' | 'female' | 'other'
  reference: string | null
  provider: string
  fetched_at: string
}

export interface BankCheck {
  source: 'account_aggregator' | 'bank_statement'
  provider: string
  status: 'completed' | 'pending_review'
  abb: number | null
  period_from: string | null
  period_to: string | null
  monthly: { month: string; abb: number; credits: number }[]
  accounts: { masked: string; bank: string }[]
  created_at: string
}

export interface CustomerDocument {
  id: string
  doc_type: string
  filename: string
  mime_type: string
  size_bytes: number
  status: 'uploaded' | 'verified' | 'rejected'
  review_note: string
  created_at: string
}

export interface ChecklistItem {
  doc_type: string
  required: boolean
  document: CustomerDocument | null
}

export interface VerificationInfo {
  categories: { key: string; doc_types: string[]; status: 'verified' | 'under_review' | 'action_needed' | 'pending' }[]
  percent: number
}

export interface CaseEvent {
  kind: string
  from_value: string | null
  to_value: string | null
  note: string
  actor_name: string
  actor_role: string
  created_at: string
}

export type Permission = 'lead' | 'assessment' | 'verification' | 'decision' | 'checks'

export interface CaseDetail extends CaseSummary {
  notes: string
  profile: CustomerProfile
  readiness: Readiness
  credit_score: CreditScore | null
  bank_check: BankCheck | null
  documents: ChecklistItem[]
  verification: VerificationInfo
  monthly_revenue: number | null
  avg_bank_balance: number | null
  existing_emis: number | null
  risk_flags: string[]
  credit_remarks: string
  assessed_at: string | null
  verification_remarks: string
  verified_at: string | null
  lender_name: string | null
  sanctioned_amount: number | null
  closed_from_stage: string | null
  events: CaseEvent[]
  next_stages: Stage[]
  permissions: Partial<Record<Permission, boolean>>
}

export interface TeamDashboard {
  new_leads: number
  under_assessment: number
  verification_pending: number
  submitted: number
  approved: number
  disbursed: number
  sla_breached: number
  due_today: number
  on_track: number
  assigned_to_me: number
  pending_agents: number
}

export interface TeamMember {
  id: string
  full_name: string
  staff_role: StaffRole
}

export interface AgentProfile {
  user_id: string
  connector_code: string
  phone: string | null
  status: SessionUser['status']
  aadhaar_last4: string
  aadhaar_name: string
  date_of_birth: string
  aadhaar_address: string
  comm_same_as_aadhaar: boolean
  comm_address: { line1: string; line2: string; city: string; state: string; pincode: string } | null
  email: string
  nature_of_business: string
  pan: string
  pan_name: string
  entity_type: string
  entity_name: string | null
  gst_registered: boolean
  gstin: string | null
  bank_account_masked: string
  bank_name: string
  ifsc: string
  primary_product: string
  referral_code: string | null
  has_selfie: boolean
  submitted_at: string
}

export interface LeadChecks {
  customer_name: string
  masked_phone: string
  credit_score: CreditScore | null
  bank_check: BankCheck | null
}

export interface ConsentOtp {
  consent_request_id: string
  masked_phone: string
  expires_in: number
}

export interface AaConsent {
  id: string
  status: 'pending' | 'fetching' | 'completed' | 'rejected' | 'failed'
  url: string | null
  check: BankCheck | null
  sent_to: string | null
}

export interface LookupItem {
  id: string
  name: string
}

export interface BusinessType {
  id: string
  name: string
  is_active: boolean
  activity_count: number
  created_at: string
  updated_at: string
}

export interface BusinessActivity {
  id: string
  business_type_id: string
  business_type_name: string
  name: string
  is_active: boolean
  created_at: string
  updated_at: string
}

export interface ConfigOption {
  id: string
  category: string
  name: string
  is_active: boolean
  sort_order: number
  created_at: string
  updated_at: string
}

export interface ConfigCategory {
  key: string
  label: string
}

export interface ProductRate {
  requirement: string
  annual_rate_pct: number
}

/** Pipeline order used by the Case Operations timeline. */
export const CASE_STAGES: Stage[] = [
  'received',
  'screened',
  'documents',
  'assessment',
  'verification',
  'lender_submission',
  'follow_up',
  'decision',
  'disbursed',
]

/** Requirement codes offered in the picker, grouped. The 'business' group is shown as "Product". */
export const REQUIREMENT_GROUPS: Record<'business' | 'personal' | 'other', string[]> = {
  business: ['unsecured_business_loan', 'secured_business_loan', 'loan_against_property', 'home_loan', 'used_car_refinance'],
  personal: ['personal_loan', 'other_personal'],
  other: ['credit_assessment', 'verification_services', 'operations_support'],
}

export const isFundedRequirement = (requirement: string) => !REQUIREMENT_GROUPS.other.includes(requirement)
export const isProductRequirement = (requirement: string) => REQUIREMENT_GROUPS.business.includes(requirement)

export const PURPOSES = ['working_capital', 'business_expansion', 'machinery', 'property', 'debt_consolidation', 'other']

export const RISK_FLAGS = [
  'high_credit_utilisation',
  'recent_enquiries',
  'late_payments',
  'existing_defaults',
  'low_bank_balance',
]

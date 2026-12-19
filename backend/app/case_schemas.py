"""Request/response models for the customer app, agent leads and the AG Team app."""
from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, EmailStr, Field, field_validator, model_validator

from .cases import FUNDED_REQUIREMENTS
from .schemas import PAN_RE, normalize_phone

Requirement = Literal[
    # Current "Product" group.
    "unsecured_business_loan", "secured_business_loan", "loan_against_property", "home_loan", "used_car_refinance",
    # Personal finance and other requirements.
    "personal_loan", "other_personal", "credit_assessment", "verification_services", "operations_support",
    # Retired codes, kept so existing cases still deserialize (not offered for new leads).
    "working_capital", "business_loan", "term_loan", "equipment_finance",
]
Purpose = Literal[
    # Shared / business
    "working_capital", "business_expansion", "machinery", "stock_purchase", "other_business",
    # Loan against property / generic
    "property", "debt_consolidation", "other",
    # Home loan
    "home_purchase", "home_construction", "home_renovation",
    # Refinance / balance transfer
    "balance_transfer", "lower_emi", "top_up",
]
ApplicantType = Literal["individual", "business", "professional", "company"]
# Business type is now admin-managed master data (a chosen name), so it is free text rather
# than a fixed set of codes. See the configuration module and /api/lookups/business-types.
CollateralType = Literal[
    "residential_property", "commercial_property", "industrial_property", "other_assets", "other_property",
]
Stage = Literal[
    "received", "screened", "documents", "assessment", "verification",
    "lender_submission", "follow_up", "decision", "disbursed", "rejected", "withdrawn",
]
LeadStatus = Literal["new", "contacted", "qualified", "not_qualified"]
DocType = Literal["pan", "aadhaar", "bank_statement", "gst", "itr", "financial_statements", "address_proof", "business_proof"]
StaffRole = Literal["sales", "credit", "verification", "operations", "collections", "management"]
RiskFlag = Literal["high_credit_utilisation", "recent_enquiries", "late_payments", "existing_defaults", "low_bank_balance"]

MAX_AMOUNT = 100_00_00_000  # ₹100 crore; a sanity cap, not a product limit.


# ---- customer profile ----

class CustomerProfileIn(BaseModel):
    full_name: str | None = Field(default=None, min_length=1, max_length=120)
    email: EmailStr | None = None
    city: str | None = Field(default=None, min_length=1, max_length=80)
    applicant_type: ApplicantType | None = None
    business_name: str | None = Field(default=None, max_length=200)
    business_type: str | None = Field(default=None, max_length=120)
    business_vintage: str | None = Field(default=None, max_length=60)
    industry: str | None = Field(default=None, max_length=80)
    year_established: int | None = Field(default=None, ge=1900, le=datetime.now().year)
    annual_turnover: int | None = Field(default=None, ge=0, le=MAX_AMOUNT * 100)


class CustomerProfileOut(BaseModel):
    full_name: str
    phone: str | None
    email: str | None
    city: str | None
    applicant_type: ApplicantType | None
    business_name: str | None
    business_type: str | None
    business_vintage: str | None
    industry: str | None
    year_established: int | None
    annual_turnover: int | None


# ---- cases ----

class CaseCreate(BaseModel):
    requirement: Requirement
    amount: int | None = Field(default=None, gt=0, le=MAX_AMOUNT)
    purpose: Purpose | None = None
    collateral_type: CollateralType | None = None
    # Configurable per-product selections (e.g. LAP: ownership type, loan tenure/purpose,
    # employment type, business constitution, property location, estimated value).
    details: dict[str, str | int] | None = None
    notes: str = Field(default="", max_length=1000)

    @field_validator("details")
    @classmethod
    def _bounded_details(cls, v: dict[str, str | int] | None) -> dict[str, str | int] | None:
        if v is None:
            return None
        if len(v) > 30:
            raise ValueError("Too many detail fields")
        return {k[:60]: (val[:200] if isinstance(val, str) else val) for k, val in v.items()}

    @model_validator(mode="after")
    def _amount_for_funding(self):
        if self.requirement in FUNDED_REQUIREMENTS and self.amount is None:
            raise ValueError("Enter how much funding you need")
        return self


class AgentLeadCreate(CaseCreate):
    customer_name: str = Field(min_length=1, max_length=120)
    customer_phone: str
    city: str | None = Field(default=None, max_length=80)
    business_type: str | None = Field(default=None, max_length=120)
    business_vintage: str | None = Field(default=None, max_length=60)
    annual_turnover: int | None = Field(default=None, ge=0, le=MAX_AMOUNT * 100)

    @field_validator("customer_phone")
    @classmethod
    def _phone(cls, v: str) -> str:
        return normalize_phone(v)


class ProgressStep(BaseModel):
    key: str
    state: Literal["done", "current", "upcoming", "stopped"]


class Progress(BaseModel):
    steps: list[ProgressStep]
    percent: int
    closed: str | None
    eta_days: list[int] | None


class CaseSummary(BaseModel):
    id: UUID
    case_number: str
    requirement: Requirement
    amount: int | None
    purpose: Purpose | None
    stage: Stage
    lead_status: LeadStatus
    decision: str | None
    customer_id: UUID
    customer_name: str
    customer_phone: str | None
    city: str | None
    agent_name: str | None
    assigned_to: UUID | None
    assigned_name: str | None
    sla_due_at: datetime
    sla_state: str
    created_at: datetime
    updated_at: datetime


class CaseEventOut(BaseModel):
    kind: str
    from_value: str | None
    to_value: str | None
    note: str
    actor_name: str
    actor_role: str
    created_at: datetime


class CustomerCaseOut(BaseModel):
    id: UUID
    case_number: str
    requirement: Requirement
    amount: int | None
    purpose: Purpose | None
    stage: Stage
    decision: str | None
    sanctioned_amount: int | None
    progress: Progress
    created_at: datetime


class ActivityItem(BaseModel):
    kind: str
    text_key: str
    value: str | None
    created_at: datetime


# ---- documents ----

class DocumentOut(BaseModel):
    id: UUID
    doc_type: DocType
    filename: str
    mime_type: str
    size_bytes: int
    status: Literal["uploaded", "verified", "rejected"]
    review_note: str
    created_at: datetime


class ChecklistItem(BaseModel):
    doc_type: DocType
    required: bool
    document: DocumentOut | None


class VerificationCategory(BaseModel):
    key: str
    doc_types: list[DocType]
    status: Literal["verified", "under_review", "action_needed", "pending"]


class VerificationOut(BaseModel):
    categories: list[VerificationCategory]
    percent: int


class ReadinessOut(BaseModel):
    score: int
    band: Literal["excellent", "good", "fair", "needs_work"]
    parameters: dict[str, int]
    tips: list[str]


class CreditScoreDetails(BaseModel):
    """What the bureau needs to find the customer."""

    pan: str
    full_name: str = Field(min_length=1, max_length=120)
    gender: Literal["male", "female", "other"]
    date_of_birth: date | None = None

    @field_validator("pan", mode="before")
    @classmethod
    def _pan(cls, v):
        if isinstance(v, str):
            v = "".join(v.split()).upper()
        if not isinstance(v, str) or not PAN_RE.match(v):
            raise ValueError("Enter a valid PAN, e.g. ABCDE1234F")
        return v

    @field_validator("full_name")
    @classmethod
    def _name(cls, v: str) -> str:
        return " ".join(v.split())

    @field_validator("date_of_birth")
    @classmethod
    def _dob(cls, v: date | None) -> date | None:
        if v is not None and not date(1900, 1, 1) < v < date.today():
            raise ValueError("Enter a valid date of birth")
        return v


class CreditScoreIn(CreditScoreDetails):
    """The customer fetching their own score: they consent in the app."""

    consent: bool

    @field_validator("consent")
    @classmethod
    def _consent(cls, v: bool) -> bool:
        if not v:
            raise ValueError("Your consent is needed to fetch your CIBIL score")
        return v


class CustomerOtpIn(BaseModel):
    """The OTP the customer received on their phone, read out to the agent or team member."""

    consent_request_id: UUID
    otp: str = Field(pattern=r"^\d{6}$")


class AssistedCreditScoreIn(CreditScoreDetails, CustomerOtpIn):
    pass


class ConsentOtpIn(BaseModel):
    purpose: Literal["credit_score", "bank_statement"]


class ConsentOtpOut(BaseModel):
    consent_request_id: UUID
    masked_phone: str
    expires_in: int


class LeadChecksOut(BaseModel):
    """A lead's customer and their latest CIBIL / ABB, for the agent and team check screens."""

    customer_name: str
    masked_phone: str
    credit_score: "CreditScoreOut | None"
    bank_check: "BankCheckOut | None"


class CreditScoreOut(BaseModel):
    score: int | None  # None: no credit history with the bureau
    band: Literal["excellent", "good", "fair", "poor", "no_history"]
    min_score: int = 300
    max_score: int = 900
    pan_last4: str
    name: str
    gender: Literal["male", "female", "other"]
    reference: str | None
    provider: str
    fetched_at: datetime


class BankMonth(BaseModel):
    month: str  # YYYY-MM
    abb: int
    credits: int


class BankAccountOut(BaseModel):
    masked: str
    bank: str


class BankCheckOut(BaseModel):
    source: Literal["account_aggregator", "bank_statement"]
    provider: str
    status: Literal["completed", "pending_review"]
    abb: int | None
    period_from: date | None
    period_to: date | None
    monthly: list[BankMonth]
    accounts: list[BankAccountOut]
    created_at: datetime


class AaConsentOut(BaseModel):
    id: UUID
    status: Literal["pending", "fetching", "completed", "rejected", "failed"]
    url: str | None = None  # the AA consent screen, returned when the consent is created
    check: BankCheckOut | None = None
    # Set when an agent or team member started it: the approval link went to this number.
    sent_to: str | None = None


LeadChecksOut.model_rebuild()


class CustomerDashboard(BaseModel):
    full_name: str
    latest_case: CustomerCaseOut | None
    readiness: ReadinessOut
    verification_percent: int
    activity: list[ActivityItem]


# ---- team ----

class TeamDashboard(BaseModel):
    new_leads: int
    under_assessment: int
    verification_pending: int
    submitted: int
    approved: int
    disbursed: int
    sla_breached: int
    due_today: int
    on_track: int
    assigned_to_me: int
    pending_agents: int


class TeamMember(BaseModel):
    id: UUID
    full_name: str
    staff_role: StaffRole


class CaseDetail(CaseSummary):
    notes: str
    profile: CustomerProfileOut
    readiness: ReadinessOut
    credit_score: CreditScoreOut | None
    bank_check: BankCheckOut | None
    documents: list[ChecklistItem]
    verification: VerificationOut
    monthly_revenue: int | None
    avg_bank_balance: int | None
    existing_emis: int | None
    risk_flags: list[str]
    credit_remarks: str
    assessed_at: datetime | None
    verification_remarks: str
    verified_at: datetime | None
    lender_name: str | None
    sanctioned_amount: int | None
    closed_from_stage: str | None
    events: list[CaseEventOut]
    next_stages: list[Stage]
    permissions: dict[str, bool]


class LeadStatusChange(BaseModel):
    lead_status: LeadStatus


class AssignIn(BaseModel):
    user_id: UUID | None


class NoteIn(BaseModel):
    note: str = Field(min_length=1, max_length=2000)


class AssessmentIn(BaseModel):
    monthly_revenue: int | None = Field(default=None, ge=0, le=MAX_AMOUNT)
    avg_bank_balance: int | None = Field(default=None, ge=0, le=MAX_AMOUNT)
    existing_emis: int | None = Field(default=None, ge=0, le=MAX_AMOUNT)
    risk_flags: list[RiskFlag] = []
    credit_remarks: str = Field(default="", max_length=2000)
    # Also move the case on from 'assessment' to 'verification'.
    advance: bool = False


class DocumentReview(BaseModel):
    status: Literal["verified", "rejected"]
    note: str = Field(default="", max_length=500)

    @model_validator(mode="after")
    def _reason(self):
        if self.status == "rejected" and not self.note.strip():
            raise ValueError("Give a reason so the customer knows what to re-upload")
        return self


class VerificationIn(BaseModel):
    remarks: str = Field(default="", max_length=2000)
    complete: bool = False


class StageChange(BaseModel):
    to: Stage
    note: str = Field(default="", max_length=2000)
    # Recorded when moving to lender_submission.
    lender_name: str | None = Field(default=None, max_length=120)

    @model_validator(mode="after")
    def _reason(self):
        if self.to in ("rejected", "withdrawn") and not self.note.strip():
            raise ValueError("Give a reason for closing the case")
        return self


class DecisionIn(BaseModel):
    decision: Literal["approved", "rejected"]
    sanctioned_amount: int | None = Field(default=None, gt=0, le=MAX_AMOUNT)
    note: str = Field(default="", max_length=2000)

    @model_validator(mode="after")
    def _fields(self):
        if self.decision == "approved" and self.sanctioned_amount is None:
            raise ValueError("Enter the sanctioned amount")
        if self.decision == "rejected" and not self.note.strip():
            raise ValueError("Give the reason for rejection")
        return self

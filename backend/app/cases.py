"""Case pipeline rules shared by the customer, agent and team APIs: stages, who may move a case,
SLAs, the customer-facing tracker, document checklists and the credit readiness score."""
import math
from datetime import date, datetime, timedelta, timezone

# ---- requirements and purposes ----

# The "business" group is shown to users as "Product". Older cases may still carry the
# retired business codes below (working_capital, business_loan, term_loan, equipment_finance),
# which stay valid for reading but are no longer offered in the picker — see LEGACY_REQUIREMENTS.
REQUIREMENT_GROUPS = {
    "business": [
        "unsecured_business_loan",
        "secured_business_loan",
        "loan_against_property",
        "home_loan",
        "used_car_refinance",
    ],
    "personal": ["personal_loan", "other_personal"],
    "other": ["credit_assessment", "verification_services", "operations_support"],
}
# Retired product codes kept valid so existing cases still load, but not offered for new leads.
LEGACY_REQUIREMENTS = ["working_capital", "business_loan", "term_loan", "equipment_finance"]
# Requirements that are about funding, so they need an amount.
FUNDED_REQUIREMENTS = set(REQUIREMENT_GROUPS["business"] + REQUIREMENT_GROUPS["personal"] + LEGACY_REQUIREMENTS)
PURPOSES = [
    "working_capital", "business_expansion", "machinery", "stock_purchase", "other_business",
    "property", "debt_consolidation", "other",
    "home_purchase", "home_construction", "home_renovation",
    "balance_transfer", "lower_emi", "top_up",
]

# ---- stages ----

STAGES = [
    "received", "screened", "documents", "assessment", "verification",
    "lender_submission", "follow_up", "decision", "disbursed",
]
CLOSED_STAGES = {"disbursed", "rejected", "withdrawn"}
# Target time to finish each stage; drives the SLA flags and the customer's estimate.
SLA_HOURS = {
    "received": 24, "screened": 24, "documents": 72, "assessment": 48, "verification": 48,
    "lender_submission": 24, "follow_up": 120, "decision": 48,
}

# Team functions allowed to move a case INTO a stage. Management may do anything.
STAGE_ROLES = {
    "screened": {"sales", "operations"},
    "documents": {"sales", "operations"},
    "assessment": {"credit", "operations"},
    "verification": {"credit", "operations"},
    "lender_submission": {"verification", "operations"},
    "follow_up": {"operations"},
    "decision": {"credit", "operations"},
    "disbursed": {"operations"},
    "rejected": {"sales", "credit", "operations"},
    "withdrawn": {"sales", "operations"},
}
LEAD_ROLES = {"sales", "operations"}
ASSESSMENT_ROLES = {"credit"}
VERIFICATION_ROLES = {"verification"}
AGENT_ADMIN_ROLES = {"sales", "operations"}
# Start a CIBIL / bank balance check for a lead (the customer still consents on their phone).
CHECK_ROLES = {"sales", "operations", "credit"}


def can(staff_role: str | None, allowed: set[str]) -> bool:
    return staff_role == "management" or staff_role in allowed


def next_stages(stage: str, decision: str | None) -> list[str]:
    """Stages a case can move to from `stage`: the next one in order, or an early close."""
    if stage in CLOSED_STAGES:
        return []
    i = STAGES.index(stage)
    if stage == "decision":
        forward = ["disbursed"] if decision == "approved" else []
    else:
        forward = [STAGES[i + 1]]
    return forward + ["rejected", "withdrawn"]


def sla_due(stage: str, now: datetime | None = None) -> datetime:
    now = now or datetime.now(timezone.utc)
    return now + timedelta(hours=SLA_HOURS.get(stage, 24))


def sla_state(stage: str, due: datetime, now: datetime | None = None) -> str:
    """'breached', 'due_today', 'on_track', or 'closed'."""
    if stage in CLOSED_STAGES:
        return "closed"
    now = now or datetime.now(timezone.utc)
    if due < now:
        return "breached"
    if due - now <= timedelta(hours=24):
        return "due_today"
    return "on_track"


# ---- customer-facing tracker ----

# (step key, stage the case must reach for the step to count as done)
CUSTOMER_STEPS = [
    ("submitted", "received"),
    ("documents_verified", "assessment"),
    ("credit_assessment", "verification"),
    ("lender_matching", "lender_submission"),
    ("lender_submission", "follow_up"),
    ("decision", None),  # done once a decision is recorded
    ("disbursement", "disbursed"),
]


def customer_progress(stage: str, decision: str | None, reached: str | None = None) -> dict:
    """Seven simple steps for the customer, derived from the team's nine stages.

    `reached` is the furthest stage the case got to before it was rejected or withdrawn.
    """
    closed_early = stage in ("rejected", "withdrawn")
    effective = reached if closed_early else stage
    idx = STAGES.index(effective) if effective in STAGES else 0

    steps, current_found = [], False
    for key, done_at in CUSTOMER_STEPS:
        if key == "decision":
            done = decision is not None or stage == "disbursed"
        else:
            done = idx >= STAGES.index(done_at)
        if done:
            state = "done"
        elif closed_early:
            state = "stopped"
        elif not current_found:
            state, current_found = "current", True
        else:
            state = "upcoming"
        steps.append({"key": key, "state": state})

    done_count = sum(s["state"] == "done" for s in steps)
    remaining_hours = 0 if stage in CLOSED_STAGES else sum(
        SLA_HOURS[s] for s in STAGES[idx:] if s in SLA_HOURS
    )
    days = math.ceil(remaining_hours / 24)
    return {
        "steps": steps,
        "percent": round(done_count * 100 / len(steps)),
        "closed": stage if stage in CLOSED_STAGES else None,
        # A range, because lender timelines vary.
        "eta_days": None if stage in CLOSED_STAGES else [max(1, days - 2), days + 2],
    }


# ---- documents ----

BUSINESS_APPLICANTS = {"business", "company"}


def required_documents(applicant_type: str | None) -> list[str]:
    if applicant_type in BUSINESS_APPLICANTS:
        return ["pan", "aadhaar", "bank_statement", "gst", "itr", "financial_statements"]
    return ["pan", "aadhaar", "bank_statement", "itr", "address_proof"]


def verification_categories(applicant_type: str | None) -> dict[str, list[str]]:
    if applicant_type in BUSINESS_APPLICANTS:
        return {
            "identity": ["pan", "aadhaar"],
            "business": ["gst", "itr", "financial_statements"],
            "banking": ["bank_statement"],
            "address": ["aadhaar"],
        }
    return {
        "identity": ["pan", "aadhaar"],
        "income": ["itr"],
        "banking": ["bank_statement"],
        "address": ["address_proof"],
    }


def category_status(doc_statuses: list[str | None]) -> str:
    """Status for a group of documents; None means not uploaded."""
    if all(s == "verified" for s in doc_statuses):
        return "verified"
    if any(s == "rejected" for s in doc_statuses):
        return "action_needed"
    if all(s in ("uploaded", "verified") for s in doc_statuses):
        return "under_review"
    return "pending"


# ---- credit readiness ----

def _doc_points(status: str | None, verified: int, uploaded: int, missing: int = 0) -> int:
    return {"verified": verified, "uploaded": uploaded}.get(status or "", missing)


def readiness_score(profile: dict, docs: dict[str, str], amount: int | None, today: date | None = None) -> dict:
    """Indicative score out of 100 for how ready an application is for lenders.

    Built only from what the applicant has told us and uploaded; it is not a credit bureau
    score. `docs` maps document type to its latest status ('uploaded', 'verified', 'rejected').
    """
    today = today or date.today()
    applicant = profile.get("applicant_type")
    is_business = applicant in BUSINESS_APPLICANTS
    turnover = profile.get("annual_turnover")
    tips: list[str] = []

    banking = _doc_points(docs.get("bank_statement"), 90, 70, 30)
    if docs.get("bank_statement") not in ("uploaded", "verified"):
        tips.append("upload_bank_statement")

    if turnover:
        ratio = (amount or 0) / turnover
        financials = 90 if ratio <= 0.25 else 75 if ratio <= 0.5 else 60 if ratio <= 1 else 45
    else:
        financials = 40
        tips.append("add_turnover")
    income_doc = "financial_statements" if is_business else "itr"
    financials = min(100, financials + _doc_points(docs.get(income_doc), 10, 5))
    if docs.get(income_doc) not in ("uploaded", "verified"):
        tips.append("upload_financial_statements" if is_business else "upload_itr")

    second_id = "gst" if is_business else "aadhaar"
    compliance = _doc_points(docs.get("pan"), 50, 35) + _doc_points(docs.get(second_id), 50, 35)
    if docs.get("pan") not in ("uploaded", "verified"):
        tips.append("upload_pan")
    if docs.get(second_id) not in ("uploaded", "verified"):
        tips.append("upload_gst" if is_business else "upload_aadhaar")

    required = required_documents(applicant)
    documentation = round(
        sum(_doc_points(docs.get(d), 100, 60) for d in required) / len(required)
    )
    if documentation < 100:
        tips.append("complete_documents")

    year = profile.get("year_established")
    if year:
        years = today.year - year
        stability = 90 if years >= 5 else 80 if years >= 3 else 65 if years >= 1 else 45
    elif is_business:
        stability = 40
        tips.append("add_business_details")
    else:
        stability = 60  # not applicable to salaried / individual applicants

    parameters = {
        "banking": banking,
        "financials": financials,
        "compliance": compliance,
        "documentation": documentation,
        "business_stability": stability,
    }
    score = round(sum(parameters.values()) / len(parameters))
    band = "excellent" if score >= 85 else "good" if score >= 70 else "fair" if score >= 50 else "needs_work"
    # Keep tips unique, in order of impact.
    return {"score": score, "band": band, "parameters": parameters, "tips": list(dict.fromkeys(tips))}

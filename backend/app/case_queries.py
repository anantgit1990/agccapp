"""Database reads and writes for cases, profiles and documents, shared by the routers."""
import json
from uuid import UUID

import asyncpg
from fastapi import HTTPException, status

from . import bureau
from . import cases as rules
from .case_schemas import (
    BankCheckOut,
    CaseCreate,
    CaseEventOut,
    CreditScoreOut,
    CaseSummary,
    ChecklistItem,
    CustomerCaseOut,
    CustomerProfileOut,
    DocumentOut,
    Progress,
    ReadinessOut,
    VerificationCategory,
    VerificationOut,
)

CASE_SELECT = """
SELECT c.*, c.stage::text AS stage, c.closed_from_stage::text AS closed_from_stage,
       cu.full_name AS customer_name, cu.phone AS customer_phone, cp.city,
       ag.full_name AS agent_name, st.full_name AS assigned_name
FROM cases c
JOIN users cu ON cu.id = c.customer_id
LEFT JOIN customer_profiles cp ON cp.user_id = c.customer_id
LEFT JOIN users ag ON ag.id = c.agent_id
LEFT JOIN users st ON st.id = c.assigned_to
"""

DOC_COLUMNS = "id, doc_type, filename, mime_type, size_bytes, status, review_note, created_at"


def case_summary(row: asyncpg.Record) -> CaseSummary:
    data = {k: row[k] for k in CaseSummary.model_fields if k in row.keys()}
    data["sla_state"] = rules.sla_state(row["stage"], row["sla_due_at"])
    return CaseSummary(**data)


def progress(row: asyncpg.Record) -> Progress:
    return Progress(**rules.customer_progress(row["stage"], row["decision"], row["closed_from_stage"]))


def customer_case(row: asyncpg.Record) -> CustomerCaseOut:
    return CustomerCaseOut(
        **{k: row[k] for k in CustomerCaseOut.model_fields if k != "progress"},
        progress=progress(row),
    )


async def get_case_row(conn: asyncpg.Connection, case_id: UUID) -> asyncpg.Record:
    row = await conn.fetchrow(f"{CASE_SELECT} WHERE c.id = $1", case_id)
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Case not found")
    return row


async def fetch_profile(conn: asyncpg.Connection, user_id: UUID) -> CustomerProfileOut:
    row = await conn.fetchrow(
        """
        SELECT u.full_name, u.phone, p.email, p.city, p.applicant_type, p.business_name, p.business_type,
               p.business_vintage, p.industry, p.year_established, p.annual_turnover
        FROM users u LEFT JOIN customer_profiles p ON p.user_id = u.id
        WHERE u.id = $1
        """,
        user_id,
    )
    return CustomerProfileOut(**dict(row))


CREDIT_SCORE_COLUMNS = "score, pan_last4, name, gender, reference, provider, created_at AS fetched_at"


def credit_score(row: asyncpg.Record) -> CreditScoreOut:
    return CreditScoreOut(**dict(row), band=bureau.score_band(row["score"]))


async def latest_credit_score(conn: asyncpg.Connection, user_id: UUID) -> CreditScoreOut | None:
    row = await conn.fetchrow(
        f"""
        SELECT {CREDIT_SCORE_COLUMNS} FROM credit_score_pulls
        WHERE user_id = $1 ORDER BY created_at DESC LIMIT 1
        """,
        user_id,
    )
    return credit_score(row) if row else None


BANK_CHECK_COLUMNS = "source, provider, status, abb, period_from, period_to, monthly, accounts, created_at"


def bank_check(row: asyncpg.Record) -> BankCheckOut:
    return BankCheckOut(**{**dict(row), "monthly": json.loads(row["monthly"]), "accounts": json.loads(row["accounts"])})


async def latest_bank_check(conn: asyncpg.Connection, user_id: UUID) -> BankCheckOut | None:
    row = await conn.fetchrow(
        f"""
        SELECT {BANK_CHECK_COLUMNS} FROM bank_balance_checks
        WHERE user_id = $1 ORDER BY created_at DESC LIMIT 1
        """,
        user_id,
    )
    return bank_check(row) if row else None


async def latest_documents(conn: asyncpg.Connection, customer_id: UUID) -> dict[str, asyncpg.Record]:
    rows = await conn.fetch(
        f"""
        SELECT DISTINCT ON (doc_type) {DOC_COLUMNS}
        FROM customer_documents WHERE customer_id = $1
        ORDER BY doc_type, created_at DESC
        """,
        customer_id,
    )
    return {r["doc_type"]: r for r in rows}


def checklist(applicant_type: str | None, docs: dict[str, asyncpg.Record]) -> list[ChecklistItem]:
    required = rules.required_documents(applicant_type)
    extra = [t for t in docs if t not in required]
    return [
        ChecklistItem(
            doc_type=t,
            required=t in required,
            document=DocumentOut(**dict(docs[t])) if t in docs else None,
        )
        for t in required + extra
    ]


def verification(applicant_type: str | None, docs: dict[str, asyncpg.Record]) -> VerificationOut:
    categories = [
        VerificationCategory(
            key=key,
            doc_types=types,
            status=rules.category_status([docs[t]["status"] if t in docs else None for t in types]),
        )
        for key, types in rules.verification_categories(applicant_type).items()
    ]
    required = rules.required_documents(applicant_type)
    verified = sum(1 for t in required if t in docs and docs[t]["status"] == "verified")
    return VerificationOut(categories=categories, percent=round(verified * 100 / len(required)))


async def readiness(
    conn: asyncpg.Connection, customer_id: UUID, amount: int | None = None
) -> ReadinessOut:
    profile = (await fetch_profile(conn, customer_id)).model_dump()
    docs = {t: r["status"] for t, r in (await latest_documents(conn, customer_id)).items()}
    if amount is None:
        amount = await conn.fetchval(
            "SELECT amount FROM cases WHERE customer_id = $1 ORDER BY created_at DESC LIMIT 1", customer_id
        )
    return ReadinessOut(**rules.readiness_score(profile, docs, amount))


async def case_events(conn: asyncpg.Connection, case_id: UUID) -> list[CaseEventOut]:
    rows = await conn.fetch(
        """
        SELECT e.kind, e.from_value, e.to_value, e.note, e.created_at,
               u.full_name AS actor_name, u.role::text AS actor_role
        FROM case_events e JOIN users u ON u.id = e.actor_id
        WHERE e.case_id = $1 ORDER BY e.created_at, e.id
        """,
        case_id,
    )
    return [CaseEventOut(**dict(r)) for r in rows]


async def add_event(
    conn: asyncpg.Connection, case_id: UUID, actor_id: UUID, kind: str,
    from_value: str | None = None, to_value: str | None = None, note: str = "",
) -> None:
    await conn.execute(
        """
        INSERT INTO case_events (case_id, actor_id, kind, from_value, to_value, note)
        VALUES ($1, $2, $3, $4, $5, $6)
        """,
        case_id, actor_id, kind, from_value, to_value, note.strip(),
    )


async def create_case(
    conn: asyncpg.Connection, body: CaseCreate, *, customer_id: UUID, actor_id: UUID, agent_id: UUID | None = None
) -> UUID:
    async with conn.transaction():
        case_id = await conn.fetchval(
            """
            INSERT INTO cases (customer_id, agent_id, requirement, amount, purpose, collateral_type,
                               details, notes, sla_due_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7::jsonb, $8, $9) RETURNING id
            """,
            customer_id, agent_id, body.requirement,
            body.amount,
            body.purpose, body.collateral_type, json.dumps(body.details or {}),
            body.notes.strip(), rules.sla_due("received"),
        )
        await add_event(conn, case_id, actor_id, "created", to_value="received")
    return case_id


async def ensure_profile_row(conn: asyncpg.Connection, user_id: UUID) -> None:
    await conn.execute(
        "INSERT INTO customer_profiles (user_id) VALUES ($1) ON CONFLICT (user_id) DO NOTHING", user_id
    )


async def apply_lead_profile(
    conn: asyncpg.Connection, customer_id: UUID, *,
    city: str | None = None, business_type: str | None = None,
    business_vintage: str | None = None, annual_turnover: int | None = None,
) -> None:
    """Saves the customer-context fields captured on a staff/agent lead onto the profile.
    City is only filled when not already set; the business fields overwrite."""
    updates: dict[str, object] = {}
    if business_type:
        updates["business_type"] = business_type
    if business_vintage:
        updates["business_vintage"] = business_vintage
    if annual_turnover is not None:
        updates["annual_turnover"] = annual_turnover
    if updates:
        sets = ", ".join(f"{k} = ${i + 2}" for i, k in enumerate(updates))
        await conn.execute(
            f"UPDATE customer_profiles SET {sets}, updated_at = now() WHERE user_id = $1",
            customer_id, *updates.values(),
        )
    if city:
        await conn.execute(
            "UPDATE customer_profiles SET city = COALESCE(city, $2) WHERE user_id = $1",
            customer_id, city.strip(),
        )

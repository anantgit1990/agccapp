"""AG Team app: dashboard, lead inbox, case details, credit assessment, verification, case
operations, and agent (connector) management."""
from datetime import datetime, timezone
from uuid import UUID

import asyncpg
from fastapi import APIRouter, Depends, HTTPException, Query, Response, status

from .. import case_queries as q
from .. import cases as rules
from .. import crypto
from ..case_schemas import (
    AgentLeadCreate,
    AssessmentIn,
    AssignIn,
    CaseDetail,
    CaseSummary,
    DecisionIn,
    DocumentOut,
    DocumentReview,
    LeadStatus,
    LeadStatusChange,
    NoteIn,
    Stage,
    StageChange,
    TeamDashboard,
    TeamMember,
    VerificationIn,
)
from ..db import get_db
from ..deps import require_role
from ..schemas import AgentProfileOut, AgentStatusChange, CommAddress, UserOut, UserStatus
from .auth import USER_COLUMNS, user_out

staff_user = require_role("staff")
router = APIRouter(prefix="/api/team", tags=["team"], dependencies=[Depends(staff_user)])


# Dashboard tiles -> the cases each one counts, so tapping a tile lists exactly those.
BUCKETS = {
    "new_leads": "c.lead_status = 'new' AND c.stage NOT IN ('rejected', 'withdrawn')",
    "under_assessment": "c.stage = 'assessment'",
    "verification_pending": "c.stage = 'verification'",
    "submitted": "c.stage IN ('lender_submission', 'follow_up', 'decision')",
    "approved": "c.decision = 'approved' AND c.stage <> 'disbursed'",
    "disbursed": "c.stage = 'disbursed'",
}


def _require(staff: asyncpg.Record, allowed: set[str], action: str) -> None:
    if not rules.can(staff["staff_role"], allowed):
        raise HTTPException(status.HTTP_403_FORBIDDEN, f"Your team role cannot {action}")


async def _locked_case(conn: asyncpg.Connection, case_id: UUID) -> asyncpg.Record:
    row = await conn.fetchrow(
        "SELECT *, stage::text AS stage FROM cases WHERE id = $1 FOR UPDATE", case_id
    )
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Case not found")
    return row


async def _detail(conn: asyncpg.Connection, case_id: UUID, staff: asyncpg.Record) -> CaseDetail:
    row = await q.get_case_row(conn, case_id)
    profile = await q.fetch_profile(conn, row["customer_id"])
    docs = await q.latest_documents(conn, row["customer_id"])
    role = staff["staff_role"]
    return CaseDetail(
        **q.case_summary(row).model_dump(),
        **{k: row[k] for k in (
            "notes", "monthly_revenue", "avg_bank_balance", "existing_emis", "risk_flags", "credit_remarks",
            "assessed_at", "verification_remarks", "verified_at", "lender_name", "sanctioned_amount",
            "closed_from_stage",
        )},
        profile=profile,
        readiness=await q.readiness(conn, row["customer_id"], row["amount"]),
        credit_score=await q.latest_credit_score(conn, row["customer_id"]),
        bank_check=await q.latest_bank_check(conn, row["customer_id"]),
        documents=q.checklist(profile.applicant_type, docs),
        verification=q.verification(profile.applicant_type, docs),
        events=await q.case_events(conn, case_id),
        next_stages=[s for s in rules.next_stages(row["stage"], row["decision"])
                     if rules.can(role, rules.STAGE_ROLES[s])],
        permissions={
            "lead": rules.can(role, rules.LEAD_ROLES),
            "assessment": rules.can(role, rules.ASSESSMENT_ROLES),
            "verification": rules.can(role, rules.VERIFICATION_ROLES),
            "decision": rules.can(role, rules.STAGE_ROLES["decision"]),
            "checks": rules.can(role, rules.CHECK_ROLES),
        },
    )


# ---- dashboard and inbox ----

@router.get("/dashboard", response_model=TeamDashboard)
async def dashboard(staff=Depends(staff_user), conn: asyncpg.Connection = Depends(get_db)):
    # SLA buckets compare against the app server's clock ($2), the same clock that set sla_due_at
    # (cases.sla_due) and that cases.sla_state uses. The database (Neon) clock can differ by seconds.
    row = await conn.fetchrow(
        """
        SELECT
          count(*) FILTER (WHERE lead_status = 'new' AND stage NOT IN ('rejected', 'withdrawn')) AS new_leads,
          count(*) FILTER (WHERE stage = 'assessment') AS under_assessment,
          count(*) FILTER (WHERE stage = 'verification') AS verification_pending,
          count(*) FILTER (WHERE stage IN ('lender_submission', 'follow_up', 'decision')) AS submitted,
          count(*) FILTER (WHERE decision = 'approved' AND stage <> 'disbursed') AS approved,
          count(*) FILTER (WHERE stage = 'disbursed') AS disbursed,
          count(*) FILTER (WHERE stage NOT IN ('disbursed', 'rejected', 'withdrawn') AND sla_due_at < $2)
            AS sla_breached,
          count(*) FILTER (WHERE stage NOT IN ('disbursed', 'rejected', 'withdrawn')
                           AND sla_due_at >= $2 AND sla_due_at < $2 + interval '24 hours') AS due_today,
          count(*) FILTER (WHERE stage NOT IN ('disbursed', 'rejected', 'withdrawn')
                           AND sla_due_at >= $2 + interval '24 hours') AS on_track,
          count(*) FILTER (WHERE assigned_to = $1 AND stage NOT IN ('disbursed', 'rejected', 'withdrawn'))
            AS assigned_to_me
        FROM cases
        """,
        staff["id"], datetime.now(timezone.utc),
    )
    pending_agents = await conn.fetchval(
        "SELECT count(*) FROM users u JOIN agent_profiles p ON p.user_id = u.id WHERE u.status = 'pending'"
    )
    return TeamDashboard(**dict(row), pending_agents=pending_agents)


@router.get("/cases", response_model=list[CaseSummary])
async def list_cases(
    staff=Depends(staff_user),
    lead_status: LeadStatus | None = None,
    stage: Stage | None = None,
    sla: str | None = Query(default=None, pattern="^(breached|due_today|on_track)$"),
    bucket: str | None = Query(default=None, pattern="^(" + "|".join(BUCKETS) + ")$"),
    mine: bool = False,
    search: str | None = Query(default=None, max_length=80),
    limit: int = Query(default=100, ge=1, le=500),
    offset: int = Query(default=0, ge=0),
    conn: asyncpg.Connection = Depends(get_db),
):
    where, args = ["TRUE"], []

    def arg(value) -> str:
        args.append(value)
        return f"${len(args)}"

    if lead_status:
        where.append(f"c.lead_status = {arg(lead_status)}")
    if stage:
        where.append(f"c.stage = {arg(stage)}::case_stage")
    if sla:
        where.append("c.stage NOT IN ('disbursed', 'rejected', 'withdrawn')")
        now = arg(datetime.now(timezone.utc))  # app clock, as in dashboard() and cases.sla_state
        where.append({
            "breached": f"c.sla_due_at < {now}",
            "due_today": f"c.sla_due_at >= {now} AND c.sla_due_at < {now} + interval '24 hours'",
            "on_track": f"c.sla_due_at >= {now} + interval '24 hours'",
        }[sla])
    if bucket:
        where.append(BUCKETS[bucket])
    if mine:
        where.append(f"c.assigned_to = {arg(staff['id'])}")
    if search:
        term = arg(f"%{search.strip()}%")
        where.append(f"(cu.full_name ILIKE {term} OR cu.phone ILIKE {term} OR c.case_number ILIKE {term})")
    rows = await conn.fetch(
        f"{q.CASE_SELECT} WHERE {' AND '.join(where)} ORDER BY c.created_at DESC "
        f"LIMIT {arg(limit)} OFFSET {arg(offset)}",
        *args,
    )
    return [q.case_summary(r) for r in rows]


@router.post("/leads", response_model=CaseSummary, status_code=status.HTTP_201_CREATED)
async def create_lead(
    body: AgentLeadCreate, staff=Depends(staff_user), conn: asyncpg.Connection = Depends(get_db)
):
    """A staff member logs a lead directly (no referring agent). Mirrors the agent lead intake:
    the customer can sign in with this mobile number to track the application."""
    async with conn.transaction():
        customer_id = await conn.fetchval(
            """
            INSERT INTO users (role, phone, full_name) VALUES ('customer', $1, $2)
            ON CONFLICT (role, phone) WHERE phone IS NOT NULL
            DO UPDATE SET full_name = CASE WHEN users.full_name = '' THEN EXCLUDED.full_name ELSE users.full_name END
            RETURNING id
            """,
            body.customer_phone, body.customer_name.strip(),
        )
        await q.ensure_profile_row(conn, customer_id)
        await q.apply_lead_profile(
            conn, customer_id, city=body.city, business_type=body.business_type,
            business_vintage=body.business_vintage, annual_turnover=body.annual_turnover,
        )
        case_id = await q.create_case(conn, body, customer_id=customer_id, actor_id=staff["id"])
    return q.case_summary(await q.get_case_row(conn, case_id))


@router.get("/members", response_model=list[TeamMember])
async def members(conn: asyncpg.Connection = Depends(get_db)):
    rows = await conn.fetch(
        "SELECT id, full_name, staff_role FROM users WHERE role = 'staff' AND status = 'active' ORDER BY full_name"
    )
    return [TeamMember(**dict(r)) for r in rows]


# ---- one case ----

@router.get("/cases/{case_id}", response_model=CaseDetail)
async def get_case(case_id: UUID, staff=Depends(staff_user), conn: asyncpg.Connection = Depends(get_db)):
    return await _detail(conn, case_id, staff)


@router.post("/cases/{case_id}/lead-status", response_model=CaseDetail)
async def set_lead_status(
    case_id: UUID, body: LeadStatusChange, staff=Depends(staff_user), conn: asyncpg.Connection = Depends(get_db)
):
    _require(staff, rules.LEAD_ROLES, "update lead status")
    async with conn.transaction():
        case = await _locked_case(conn, case_id)
        if case["lead_status"] != body.lead_status:
            await conn.execute(
                "UPDATE cases SET lead_status = $2, updated_at = now() WHERE id = $1", case_id, body.lead_status
            )
            await q.add_event(conn, case_id, staff["id"], "lead_status", case["lead_status"], body.lead_status)
    return await _detail(conn, case_id, staff)


@router.post("/cases/{case_id}/assign", response_model=CaseDetail)
async def assign(case_id: UUID, body: AssignIn, staff=Depends(staff_user), conn: asyncpg.Connection = Depends(get_db)):
    # Anyone may take a case themselves; assigning others needs a lead-management role.
    if body.user_id != staff["id"]:
        _require(staff, rules.LEAD_ROLES, "assign cases to others")
    async with conn.transaction():
        await _locked_case(conn, case_id)
        name = None
        if body.user_id is not None:
            name = await conn.fetchval(
                "SELECT full_name FROM users WHERE id = $1 AND role = 'staff' AND status = 'active'", body.user_id
            )
            if name is None:
                raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Pick an active team member")
        await conn.execute("UPDATE cases SET assigned_to = $2, updated_at = now() WHERE id = $1", case_id, body.user_id)
        await q.add_event(conn, case_id, staff["id"], "assigned", to_value=name)
    return await _detail(conn, case_id, staff)


@router.post("/cases/{case_id}/notes", response_model=CaseDetail)
async def add_note(case_id: UUID, body: NoteIn, staff=Depends(staff_user), conn: asyncpg.Connection = Depends(get_db)):
    await q.get_case_row(conn, case_id)
    await q.add_event(conn, case_id, staff["id"], "note", note=body.note)
    return await _detail(conn, case_id, staff)


async def _move(conn: asyncpg.Connection, case: asyncpg.Record, to: str, staff: asyncpg.Record, note: str = "",
                **extra) -> None:
    """Moves a locked case to `to`, enforcing order and role rules, and records it."""
    if to not in rules.next_stages(case["stage"], case["decision"]):
        raise HTTPException(status.HTTP_409_CONFLICT, f"A case at '{case['stage']}' cannot move to '{to}'")
    _require(staff, rules.STAGE_ROLES[to], f"move cases to '{to}'")
    sets, args = ["stage = $2::case_stage", "sla_due_at = $3", "updated_at = now()"], [case["id"], to, rules.sla_due(to)]
    if to in ("rejected", "withdrawn"):
        sets.append(f"closed_from_stage = ${len(args) + 1}::case_stage")
        args.append(case["stage"])
    for column, value in extra.items():
        sets.append(f"{column} = ${len(args) + 1}")
        args.append(value)
    await conn.execute(f"UPDATE cases SET {', '.join(sets)} WHERE id = $1", *args)
    await q.add_event(conn, case["id"], staff["id"], "stage", case["stage"], to, note)


@router.post("/cases/{case_id}/stage", response_model=CaseDetail)
async def change_stage(case_id: UUID, body: StageChange, staff=Depends(staff_user),
                       conn: asyncpg.Connection = Depends(get_db)):
    async with conn.transaction():
        case = await _locked_case(conn, case_id)
        extra = {}
        if body.to == "lender_submission":
            if not (body.lender_name or "").strip():
                raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Enter the lender the case is submitted to")
            extra["lender_name"] = body.lender_name.strip()
        await _move(conn, case, body.to, staff, body.note, **extra)
    return await _detail(conn, case_id, staff)


@router.post("/cases/{case_id}/decision", response_model=CaseDetail)
async def record_decision(case_id: UUID, body: DecisionIn, staff=Depends(staff_user),
                          conn: asyncpg.Connection = Depends(get_db)):
    _require(staff, rules.STAGE_ROLES["decision"], "record decisions")
    async with conn.transaction():
        case = await _locked_case(conn, case_id)
        if case["stage"] != "decision":
            raise HTTPException(status.HTTP_409_CONFLICT, "Move the case to the decision stage first")
        if case["decision"] is not None:
            raise HTTPException(status.HTTP_409_CONFLICT, "A decision is already recorded")
        await conn.execute(
            "UPDATE cases SET decision = $2, sanctioned_amount = $3, updated_at = now() WHERE id = $1",
            case_id, body.decision, body.sanctioned_amount,
        )
        await q.add_event(conn, case_id, staff["id"], "stage", "decision", f"decision_{body.decision}", body.note)
        if body.decision == "rejected":
            # A rejection closes the case, whoever recorded it.
            await conn.execute(
                "UPDATE cases SET stage = 'rejected', closed_from_stage = 'decision', updated_at = now() WHERE id = $1",
                case_id,
            )
            await q.add_event(conn, case_id, staff["id"], "stage", "decision", "rejected")
    return await _detail(conn, case_id, staff)


@router.put("/cases/{case_id}/assessment", response_model=CaseDetail)
async def save_assessment(case_id: UUID, body: AssessmentIn, staff=Depends(staff_user),
                          conn: asyncpg.Connection = Depends(get_db)):
    _require(staff, rules.ASSESSMENT_ROLES, "edit credit assessments")
    async with conn.transaction():
        case = await _locked_case(conn, case_id)
        await conn.execute(
            """
            UPDATE cases SET monthly_revenue = $2, avg_bank_balance = $3, existing_emis = $4, risk_flags = $5,
                   credit_remarks = $6, assessed_by = $7, assessed_at = now(), updated_at = now()
            WHERE id = $1
            """,
            case_id, body.monthly_revenue, body.avg_bank_balance, body.existing_emis,
            list(dict.fromkeys(body.risk_flags)), body.credit_remarks.strip(), staff["id"],
        )
        await q.add_event(conn, case_id, staff["id"], "assessment", note=body.credit_remarks)
        if body.advance:
            if case["stage"] != "assessment":
                raise HTTPException(status.HTTP_409_CONFLICT, "The case is not at the assessment stage")
            await _move(conn, case, "verification", staff)
    return await _detail(conn, case_id, staff)


@router.post("/cases/{case_id}/verification", response_model=CaseDetail)
async def save_verification(case_id: UUID, body: VerificationIn, staff=Depends(staff_user),
                            conn: asyncpg.Connection = Depends(get_db)):
    _require(staff, rules.VERIFICATION_ROLES, "complete verification")
    async with conn.transaction():
        case = await _locked_case(conn, case_id)
        await conn.execute(
            "UPDATE cases SET verification_remarks = $2, updated_at = now() WHERE id = $1",
            case_id, body.remarks.strip(),
        )
        if body.complete:
            if case["stage"] != "verification":
                raise HTTPException(status.HTTP_409_CONFLICT, "The case is not at the verification stage")
            profile = await q.fetch_profile(conn, case["customer_id"])
            docs = await q.latest_documents(conn, case["customer_id"])
            missing = [t for t in rules.required_documents(profile.applicant_type)
                       if t not in docs or docs[t]["status"] != "verified"]
            if missing:
                raise HTTPException(
                    status.HTTP_409_CONFLICT,
                    "Verify every required document first: " + ", ".join(missing).replace("_", " "),
                )
            await conn.execute(
                "UPDATE cases SET verified_by = $2, verified_at = now() WHERE id = $1", case_id, staff["id"]
            )
            # Verification done; the case waits for operations to submit it to a lender.
            await q.add_event(conn, case_id, staff["id"], "note", note="Verification complete. " + body.remarks)
    return await _detail(conn, case_id, staff)


# ---- documents ----

@router.post("/documents/{doc_id}/review", response_model=DocumentOut)
async def review_document(doc_id: UUID, body: DocumentReview, staff=Depends(staff_user),
                          conn: asyncpg.Connection = Depends(get_db)):
    _require(staff, rules.VERIFICATION_ROLES, "review documents")
    row = await conn.fetchrow(
        f"""
        UPDATE customer_documents SET status = $2, review_note = $3, reviewed_by = $4, reviewed_at = now()
        WHERE id = $1 RETURNING {q.DOC_COLUMNS}, customer_id
        """,
        doc_id, body.status, body.note.strip(), staff["id"],
    )
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Document not found")
    # Record it on the customer's open cases so it shows in their timelines.
    open_cases = await conn.fetch(
        "SELECT id FROM cases WHERE customer_id = $1 AND stage NOT IN ('disbursed', 'rejected', 'withdrawn')",
        row["customer_id"],
    )
    for c in open_cases:
        await q.add_event(conn, c["id"], staff["id"], "document", row["doc_type"], body.status, body.note)
    return DocumentOut(**{k: row[k] for k in DocumentOut.model_fields})


@router.get("/documents/{doc_id}/file")
async def document_file(doc_id: UUID, conn: asyncpg.Connection = Depends(get_db)):
    row = await conn.fetchrow("SELECT filename, mime_type, data FROM customer_documents WHERE id = $1", doc_id)
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Document not found")
    return Response(
        row["data"], media_type=row["mime_type"],
        headers={"Cache-Control": "private, no-store", "Content-Disposition": f'inline; filename="{row["filename"]}"'},
    )


# ---- agents (connectors) ----

@router.get("/agents", response_model=list[UserOut])
async def agents(status_filter: UserStatus | None = Query(default=None, alias="status"),
                 conn: asyncpg.Connection = Depends(get_db)):
    rows = await conn.fetch(
        f"""
        SELECT {USER_COLUMNS} FROM users
        WHERE role = 'agent' AND ($1::user_status IS NULL OR status = $1::user_status)
        ORDER BY (status = 'pending') DESC, created_at DESC
        """,
        status_filter,
    )
    return [user_out(r) for r in rows]


@router.post("/agents/{agent_id}/status", response_model=UserOut)
async def set_agent_status(agent_id: UUID, body: AgentStatusChange, staff=Depends(staff_user),
                           conn: asyncpg.Connection = Depends(get_db)):
    _require(staff, rules.AGENT_ADMIN_ROLES, "approve or suspend agents")
    if body.status == "active" and not await conn.fetchval(
        "SELECT 1 FROM agent_profiles WHERE user_id = $1", agent_id
    ):
        raise HTTPException(status.HTTP_409_CONFLICT, "This agent has not submitted the empanelment form yet")
    row = await conn.fetchrow(
        f"""
        UPDATE users SET status = $2::user_status, updated_at = now()
        WHERE id = $1 AND role = 'agent' RETURNING {USER_COLUMNS}
        """,
        agent_id, body.status,
    )
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Agent not found")
    if body.status == "suspended":
        await conn.execute(
            "UPDATE refresh_tokens SET revoked_at = now() WHERE user_id = $1 AND revoked_at IS NULL", agent_id
        )
    return user_out(row)


@router.get("/agents/{agent_id}/profile", response_model=AgentProfileOut)
async def agent_profile(agent_id: UUID, conn: asyncpg.Connection = Depends(get_db)):
    row = await conn.fetchrow(
        """
        SELECT p.*, u.phone, u.status::text AS status,
               EXISTS (SELECT 1 FROM agent_documents d WHERE d.user_id = p.user_id AND d.kind = 'selfie') AS has_selfie
        FROM agent_profiles p JOIN users u ON u.id = p.user_id
        WHERE p.user_id = $1
        """,
        agent_id,
    )
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "This agent has not submitted the empanelment form yet")
    data = {k: row[k] for k in AgentProfileOut.model_fields if k in row.keys()}
    # Staff see the full PAN to check it against the PAN card; the bank account stays masked.
    data["pan"] = crypto.decrypt(row["pan_enc"])
    data["bank_account_masked"] = "XXXXXX" + row["bank_account_last4"]
    data["comm_address"] = None if row["comm_same_as_aadhaar"] else CommAddress(
        line1=row["comm_address_line1"], line2=row["comm_address_line2"] or "",
        city=row["comm_city"], state=row["comm_state"], pincode=row["comm_pincode"],
    )
    return AgentProfileOut(**data)


@router.get("/agents/{agent_id}/selfie")
async def agent_selfie(agent_id: UUID, conn: asyncpg.Connection = Depends(get_db)):
    row = await conn.fetchrow(
        "SELECT mime_type, data FROM agent_documents WHERE user_id = $1 AND kind = 'selfie' "
        "ORDER BY created_at DESC LIMIT 1",
        agent_id,
    )
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "No selfie on file")
    return Response(row["data"], media_type=row["mime_type"], headers={"Cache-Control": "private, no-store"})

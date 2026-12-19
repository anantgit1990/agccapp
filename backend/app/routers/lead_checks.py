"""CIBIL score and Average Bank Balance for a lead, started by its agent or by the team.

The agent or team member never consents for the customer. The customer consents on their own
phone: for CIBIL and a statement upload, with an OTP texted to them that they read out only if
they agree; for the Account Aggregator, on the AA's approval screen, whose link is texted to
them. Each OTP authorises one check.

Mounted twice: /api/agent/leads/{case_id}/checks (the lead's own agent) and
/api/team/cases/{case_id}/checks (team roles in CHECK_ROLES)."""
from collections.abc import Callable
from uuid import UUID

import asyncpg
from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status

from .. import case_queries as q
from .. import cases as rules
from .. import checks
from ..case_schemas import (
    AaConsentOut,
    AssistedCreditScoreIn,
    BankCheckOut,
    ConsentOtpIn,
    ConsentOtpOut,
    CreditScoreOut,
    LeadChecksOut,
)
from ..db import get_db
from ..deps import require_active_agent, require_role


def _router(prefix: str, tag: str, actor_dep: Callable, can_access: Callable[[asyncpg.Record, asyncpg.Record], bool]):
    router = APIRouter(prefix=prefix, tags=[tag])

    async def lead(
        case_id: UUID, actor=Depends(actor_dep), conn: asyncpg.Connection = Depends(get_db)
    ) -> tuple[asyncpg.Record, asyncpg.Record]:
        row = await q.get_case_row(conn, case_id)
        if not can_access(row, actor):
            raise HTTPException(status.HTTP_404_NOT_FOUND, "Lead not found")
        return row, actor

    async def _release(conn: asyncpg.Connection, consent_id: UUID) -> None:
        """The check failed after the OTP was accepted: let the customer's OTP be used again."""
        await conn.execute("UPDATE customer_consents SET consented_at = NULL WHERE id = $1", consent_id)

    @router.get("", response_model=LeadChecksOut)
    async def get_checks(ctx=Depends(lead), conn: asyncpg.Connection = Depends(get_db)):
        row, _ = ctx
        return LeadChecksOut(
            customer_name=row["customer_name"],
            masked_phone=checks.masked_phone(row["customer_phone"]),
            credit_score=await q.latest_credit_score(conn, row["customer_id"]),
            bank_check=await q.latest_bank_check(conn, row["customer_id"]),
        )

    @router.post("/consent-otp", response_model=ConsentOtpOut)
    async def consent_otp(body: ConsentOtpIn, ctx=Depends(lead), conn: asyncpg.Connection = Depends(get_db)):
        row, actor = ctx
        consent_id, expires_in = await checks.send_consent_otp(conn, case=row, purpose=body.purpose, requested_by=actor)
        return ConsentOtpOut(
            consent_request_id=consent_id, masked_phone=checks.masked_phone(row["customer_phone"]),
            expires_in=expires_in,
        )

    @router.post("/credit-score", response_model=CreditScoreOut)
    async def credit_score(
        body: AssistedCreditScoreIn, ctx=Depends(lead), conn: asyncpg.Connection = Depends(get_db)
    ):
        row, actor = ctx
        consent_id = await checks.use_consent_otp(
            conn, case=row, purpose="credit_score", consent_request_id=body.consent_request_id, otp=body.otp
        )
        try:
            return await checks.pull_credit_score(
                conn, customer_id=row["customer_id"], phone=row["customer_phone"], details=body,
                requested_by=actor["id"], customer_consent_id=consent_id,
            )
        except HTTPException:
            await _release(conn, consent_id)
            raise

    @router.post("/aa-consents", response_model=AaConsentOut, status_code=status.HTTP_201_CREATED)
    async def aa_consent(ctx=Depends(lead), conn: asyncpg.Connection = Depends(get_db)):
        row, actor = ctx
        return await checks.start_aa_consent(
            conn, customer_id=row["customer_id"], phone=row["customer_phone"],
            requested_by=actor["id"], case_number=row["case_number"],
        )

    @router.post("/aa-consents/{consent_id}/refresh", response_model=AaConsentOut)
    async def aa_refresh(consent_id: UUID, ctx=Depends(lead), conn: asyncpg.Connection = Depends(get_db)):
        row, _ = ctx
        return await checks.refresh_aa_consent(conn, consent_id=consent_id, customer_id=row["customer_id"])

    @router.post("/statement", response_model=BankCheckOut, status_code=status.HTTP_201_CREATED)
    async def statement(
        file: UploadFile = File(...),
        consent_request_id: UUID = Form(...),
        otp: str = Form(..., pattern=r"^[0-9]{6}$"),
        ctx=Depends(lead),
        conn: asyncpg.Connection = Depends(get_db),
    ):
        row, actor = ctx
        content = await checks.read_statement(file)
        consent_id = await checks.use_consent_otp(
            conn, case=row, purpose="bank_statement", consent_request_id=consent_request_id, otp=otp
        )
        try:
            return await checks.save_statement(
                conn, customer_id=row["customer_id"], content=content,
                requested_by=actor["id"], customer_consent_id=consent_id,
            )
        except HTTPException:
            await _release(conn, consent_id)
            raise

    return router


agent_router = _router(
    "/api/agent/leads/{case_id}/checks", "agent", require_active_agent,
    lambda case, agent: case["agent_id"] == agent["id"],
)
def _team_access(case: asyncpg.Record, staff: asyncpg.Record) -> bool:
    if not rules.can(staff["staff_role"], rules.CHECK_ROLES):
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Your team role cannot run credit checks")
    return True


team_router = _router("/api/team/cases/{case_id}/checks", "team", require_role("staff"), _team_access)

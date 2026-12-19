"""Agent (connector) leads: an approved agent submits a requirement on a customer's behalf. The
lead lands in the team's Lead Inbox, and the customer can sign in with that mobile number to
track it."""
from uuid import UUID

import asyncpg
from fastapi import APIRouter, Depends, HTTPException, status

from .. import case_queries as q
from ..case_schemas import AgentLeadCreate, CaseSummary, CustomerCaseOut
from ..db import get_db
from ..deps import require_active_agent, require_role

router = APIRouter(prefix="/api/agent", tags=["agent"])


class AgentLeadOut(CustomerCaseOut):
    customer_name: str
    customer_phone: str | None


def _lead(row: asyncpg.Record) -> AgentLeadOut:
    return AgentLeadOut(
        **q.customer_case(row).model_dump(),
        customer_name=row["customer_name"],
        customer_phone=row["customer_phone"],
    )


@router.post("/leads", response_model=AgentLeadOut, status_code=status.HTTP_201_CREATED)
async def submit_lead(
    body: AgentLeadCreate, agent=Depends(require_active_agent), conn: asyncpg.Connection = Depends(get_db)
):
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
        case_id = await q.create_case(conn, body, customer_id=customer_id, actor_id=agent["id"], agent_id=agent["id"])
    return _lead(await q.get_case_row(conn, case_id))


@router.get("/leads", response_model=list[AgentLeadOut])
async def my_leads(agent=Depends(require_role("agent")), conn: asyncpg.Connection = Depends(get_db)):
    rows = await conn.fetch(f"{q.CASE_SELECT} WHERE c.agent_id = $1 ORDER BY c.created_at DESC", agent["id"])
    return [_lead(r) for r in rows]


@router.get("/leads/{case_id}", response_model=AgentLeadOut)
async def lead(case_id: UUID, agent=Depends(require_role("agent")), conn: asyncpg.Connection = Depends(get_db)):
    row = await q.get_case_row(conn, case_id)
    if row["agent_id"] != agent["id"]:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Lead not found")
    return _lead(row)

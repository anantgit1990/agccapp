"""Customer app: Average Bank Balance from an Account Aggregator consent or a bank statement."""
from uuid import UUID

import asyncpg
from fastapi import APIRouter, Depends, File, UploadFile, status

from .. import case_queries as q
from .. import checks
from ..case_schemas import AaConsentOut, BankCheckOut
from ..db import get_db
from ..deps import require_role

router = APIRouter(prefix="/api/customer/bank", tags=["customer"])
customer_user = require_role("customer")


@router.get("/abb", response_model=BankCheckOut | None)
async def get_abb(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    """The customer's latest bank balance check, or null if they have not done one."""
    return await q.latest_bank_check(conn, user["id"])


@router.post("/aa/consents", response_model=AaConsentOut, status_code=status.HTTP_201_CREATED)
async def create_consent(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    """The customer approves it on the AA's screen at `url`, then the app polls refresh."""
    return await checks.start_aa_consent(conn, customer_id=user["id"], phone=user["phone"])


@router.post("/aa/consents/{consent_id}/refresh", response_model=AaConsentOut)
async def refresh_consent(consent_id: UUID, user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    return await checks.refresh_aa_consent(conn, consent_id=consent_id, customer_id=user["id"])


@router.post("/statement", response_model=BankCheckOut, status_code=status.HTTP_201_CREATED)
async def upload_statement(
    file: UploadFile = File(...), user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)
):
    """Fallback when the customer's bank is not on the AA network or they prefer not to use it."""
    content = await checks.read_statement(file)
    return await checks.save_statement(conn, customer_id=user["id"], content=content)

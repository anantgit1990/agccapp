"""CIBIL score and Average Bank Balance checks for a customer, shared by the customer app (the
customer consents in the app) and the agent / team apps (the customer consents on their own
phone: an OTP texted to them, or the Account Aggregator's approval screen).

`requested_by` is the agent or team member who started a check, or None for the customer."""
import json
from datetime import datetime, timedelta, timezone
from uuid import UUID

import asyncpg
from fastapi import HTTPException, status

from . import bank_data, bureau
from . import case_queries as q
from .case_schemas import AaConsentOut, BankCheckOut, CreditScoreDetails, CreditScoreOut
from .config import get_settings
from .crypto import encrypt, keyed_hash
from .security import hash_otp, new_otp
from .sms import send_sms

MAX_DOCUMENT_BYTES = 10 * 1024 * 1024
_FILE_MAGIC = {
    bytes.fromhex("25504446"): "application/pdf",  # %PDF
    bytes.fromhex("ffd8ff"): "image/jpeg",
    bytes.fromhex("89504e470d0a1a0a"): "image/png",
}


def detect_mime(content: bytes) -> str:
    """By file content, not name."""
    for magic, mime in _FILE_MAGIC.items():
        if content.startswith(magic):
            return mime
    raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Upload a PDF, JPG or PNG file")


def mobile_10(phone: str | None) -> str:
    mobile = (phone or "").removeprefix("+91")
    if len(mobile) != 10:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "The customer's mobile number is missing")
    return mobile


def masked_phone(phone: str | None) -> str:
    mobile = (phone or "").removeprefix("+91")
    return f"+91 ••••••{mobile[-4:]}" if len(mobile) == 10 else ""


# ---- customer consent by OTP (agent / team) ----

_PURPOSE_TEXT = {
    "credit_score": "fetch your CIBIL score (soft enquiry, does not affect your score)",
    "bank_statement": "use your bank statement to check your average bank balance",
}


async def send_consent_otp(
    conn: asyncpg.Connection, *, case: asyncpg.Record, purpose: str, requested_by: asyncpg.Record
) -> tuple[UUID, int]:
    """Texts the customer an OTP that authorises one check. They read it out only if they agree."""
    s = get_settings()
    too_soon = await conn.fetchval(
        """
        SELECT 1 FROM customer_consents
        WHERE case_id = $1 AND purpose = $2 AND created_at > now() - make_interval(secs => $3)
        """,
        case["id"], purpose, float(s.otp_resend_seconds),
    )
    if too_soon:
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS, f"Please wait {s.otp_resend_seconds} seconds before sending another OTP"
        )
    phone = case["customer_phone"]
    mobile_10(phone)
    code = new_otp()
    consent_id = await conn.fetchval(
        """
        INSERT INTO customer_consents (customer_id, case_id, purpose, requested_by, code_hash, expires_at)
        VALUES ($1, $2, $3, $4, $5, $6) RETURNING id
        """,
        case["customer_id"], case["id"], purpose, requested_by["id"],
        hash_otp(phone, f"consent:{purpose}", code),
        datetime.now(timezone.utc) + timedelta(seconds=s.otp_ttl_seconds),
    )
    who = requested_by["full_name"] or "AG Capital Connect"
    await send_sms(
        phone,
        f"{code} is your OTP to allow AG Capital Connect to {_PURPOSE_TEXT[purpose]} for application "
        f"{case['case_number']}, requested by {who}. Share it only if you agree. "
        f"Valid for {s.otp_ttl_seconds // 60} minutes.",
        dev_tag="CONSENT-OTP",
    )
    return consent_id, s.otp_ttl_seconds


async def use_consent_otp(
    conn: asyncpg.Connection, *, case: asyncpg.Record, purpose: str, consent_request_id: UUID, otp: str
) -> UUID:
    """Checks the customer's OTP and marks the consent used, so it authorises one check only."""
    s = get_settings()
    row = await conn.fetchrow(
        """
        SELECT * FROM customer_consents
        WHERE id = $1 AND case_id = $2 AND purpose = $3 AND consented_at IS NULL AND expires_at > now()
        FOR UPDATE
        """,
        consent_request_id, case["id"], purpose,
    )
    if row is None:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "This OTP has expired. Send a new one to the customer.")
    if row["attempts"] >= s.otp_max_attempts:
        raise HTTPException(status.HTTP_429_TOO_MANY_REQUESTS, "Too many wrong attempts. Send a new OTP.")
    if row["code_hash"] != hash_otp(case["customer_phone"], f"consent:{purpose}", otp):
        await conn.execute("UPDATE customer_consents SET attempts = attempts + 1 WHERE id = $1", row["id"])
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Incorrect OTP")
    await conn.execute("UPDATE customer_consents SET consented_at = now() WHERE id = $1", row["id"])
    return row["id"]


# ---- CIBIL score ----

async def pull_credit_score(
    conn: asyncpg.Connection, *, customer_id: UUID, phone: str | None, details: CreditScoreDetails,
    requested_by: UUID | None = None, customer_consent_id: UUID | None = None,
) -> CreditScoreOut:
    """Soft pull. A pull with the same PAN, name and gender in the last CREDIT_SCORE_REUSE_DAYS is
    returned as is, so revisiting costs nothing; corrected details make a new pull."""
    s = get_settings()
    pan_hash = keyed_hash("pan", details.pan)
    recent = await conn.fetchrow(
        f"""
        SELECT {q.CREDIT_SCORE_COLUMNS} FROM credit_score_pulls
        WHERE user_id = $1 AND pan_hash = $2 AND name = $3 AND gender = $4
          AND created_at > now() - make_interval(days => $5)
        ORDER BY created_at DESC LIMIT 1
        """,
        customer_id, pan_hash, details.full_name, details.gender, s.credit_score_reuse_days,
    )
    if recent:
        return q.credit_score(recent)
    pulls_today = await conn.fetchval(
        "SELECT count(*) FROM credit_score_pulls WHERE user_id = $1 AND created_at > now() - interval '1 day'",
        customer_id,
    )
    if pulls_today >= s.credit_score_daily_limit:
        raise HTTPException(status.HTTP_429_TOO_MANY_REQUESTS, "Too many score checks today. Please try again tomorrow.")
    mobile = mobile_10(phone)

    provider = bureau.get_provider()
    consent_at = await conn.fetchval("SELECT now()")
    try:
        result = await provider.fetch_score(bureau.BureauRequest(
            pan=details.pan, name=details.full_name, mobile=mobile,
            gender=details.gender, date_of_birth=details.date_of_birth,
        ))
    except bureau.BureauError as e:
        raise HTTPException(status.HTTP_502_BAD_GATEWAY, str(e)) from e
    row = await conn.fetchrow(
        f"""
        INSERT INTO credit_score_pulls
            (user_id, provider, pan_enc, pan_hash, pan_last4, name, gender, date_of_birth, score, reference,
             consent_at, requested_by, customer_consent_id)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
        RETURNING {q.CREDIT_SCORE_COLUMNS}
        """,
        customer_id, provider.name, encrypt(details.pan), pan_hash, details.pan[-4:], details.full_name,
        details.gender, details.date_of_birth, result.score, result.reference, consent_at,
        requested_by, customer_consent_id,
    )
    return q.credit_score(row)


# ---- Average Bank Balance ----

async def _save_check(
    conn: asyncpg.Connection, customer_id: UUID, *, source: str, provider: str,
    accounts: list[bank_data.Account] | None, start, end, consent_id: UUID | None = None,
    document_id: UUID | None = None, requested_by: UUID | None = None, customer_consent_id: UUID | None = None,
) -> BankCheckOut:
    result = bank_data.compute_abb(accounts, start, end) if accounts else None
    row = await conn.fetchrow(
        f"""
        INSERT INTO bank_balance_checks
            (user_id, source, provider, consent_id, document_id, status, abb, period_from, period_to, monthly,
             accounts, requested_by, customer_consent_id)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
        RETURNING {q.BANK_CHECK_COLUMNS}
        """,
        customer_id, source, provider, consent_id, document_id,
        "completed" if result else "pending_review",
        result.abb if result else None,
        result.period_from if result else None,
        result.period_to if result else None,
        json.dumps(result.monthly if result else []),
        json.dumps([{"masked": a.masked, "bank": a.bank} for a in accounts or []]),
        requested_by, customer_consent_id,
    )
    return q.bank_check(row)


async def start_aa_consent(
    conn: asyncpg.Connection, *, customer_id: UUID, phone: str | None,
    requested_by: UUID | None = None, case_number: str | None = None,
) -> AaConsentOut:
    """Starts an Account Aggregator consent for the last BANK_DATA_MONTHS of deposit-account data.
    The customer approves it on the AA's screen. When an agent or team member starts it, the
    approval link is texted to the customer, so only the customer can approve."""
    mobile = mobile_10(phone)
    provider = bank_data.get_aa_provider()
    start, end = bank_data.data_period()
    try:
        consent_ref, url = await provider.create_consent(mobile, start, end)
    except bank_data.BankDataError as e:
        raise HTTPException(status.HTTP_502_BAD_GATEWAY, str(e)) from e
    consent_id = await conn.fetchval(
        """
        INSERT INTO aa_consents (user_id, provider, provider_consent_id, data_from, data_to, requested_by)
        VALUES ($1, $2, $3, $4, $5, $6) RETURNING id
        """,
        customer_id, provider.name, consent_ref, start, end, requested_by,
    )
    if requested_by is None:
        return AaConsentOut(id=consent_id, status="pending", url=url)
    if url:
        await send_sms(
            phone,
            f"AG Capital Connect requests your consent to view your bank statements for application "
            f"{case_number}. Review and approve only if you agree: {url}",
            dev_tag="AA-LINK",
        )
    # The link is the customer's to open; the agent / team member never gets it.
    return AaConsentOut(id=consent_id, status="pending", sent_to=masked_phone(phone))


async def refresh_aa_consent(conn: asyncpg.Connection, *, consent_id: UUID, customer_id: UUID) -> AaConsentOut:
    """Moves the consent along: approved -> start the data fetch -> data ready -> compute ABB.
    Safe to call repeatedly; the apps poll it while the customer approves on the AA screen."""
    async with conn.transaction():
        row = await conn.fetchrow(
            "SELECT * FROM aa_consents WHERE id = $1 AND user_id = $2 FOR UPDATE", consent_id, customer_id
        )
        if row is None:
            raise HTTPException(status.HTTP_404_NOT_FOUND, "Consent not found")
        state = row["status"]
        if state in ("rejected", "failed"):
            return AaConsentOut(id=consent_id, status=state)
        if state == "completed":
            check = await conn.fetchrow(
                f"""
                SELECT {q.BANK_CHECK_COLUMNS} FROM bank_balance_checks
                WHERE consent_id = $1 ORDER BY created_at DESC LIMIT 1
                """,
                consent_id,
            )
            return AaConsentOut(id=consent_id, status=state, check=q.bank_check(check) if check else None)

        provider = bank_data.get_aa_provider()
        if provider.name != row["provider"]:
            raise HTTPException(status.HTTP_409_CONFLICT, "This consent was made with another provider. Start again.")
        session_ref = row["provider_session_id"]
        check = None
        try:
            if state == "pending":
                consent = await provider.consent_status(row["provider_consent_id"])
                if consent == "rejected":
                    state = "rejected"
                elif consent == "active":
                    session_ref = await provider.create_session(
                        row["provider_consent_id"], row["data_from"], row["data_to"]
                    )
                    state = "fetching"
            if state == "fetching":
                fetched, accounts = await provider.fetch_session(session_ref)
                # Delivered but without usable balances (e.g. no deposit account) counts as failed,
                # so the customer is offered the statement upload instead.
                if fetched == "failed" or (
                    fetched == "ready" and not bank_data.compute_abb(accounts, row["data_from"], row["data_to"])
                ):
                    state = "failed"
                elif fetched == "ready":
                    check = await _save_check(
                        conn, customer_id, source="account_aggregator", provider=provider.name,
                        accounts=accounts, start=row["data_from"], end=row["data_to"], consent_id=consent_id,
                        requested_by=row["requested_by"],
                    )
                    state = "completed"
        except bank_data.BankDataError as e:
            raise HTTPException(status.HTTP_502_BAD_GATEWAY, str(e)) from e
        await conn.execute(
            """
            UPDATE aa_consents SET status = $2, provider_session_id = $3, updated_at = now() WHERE id = $1
            """,
            consent_id, state, session_ref,
        )
    return AaConsentOut(id=consent_id, status=state, check=check)


async def read_statement(file) -> bytes:
    content = await file.read(MAX_DOCUMENT_BYTES + 1)
    if len(content) > MAX_DOCUMENT_BYTES:
        raise HTTPException(status.HTTP_413_CONTENT_TOO_LARGE, "File must be under 10 MB")
    if not content:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "The file is empty")
    if detect_mime(content) != "application/pdf":
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Upload the bank statement as a PDF")
    return content


async def save_statement(
    conn: asyncpg.Connection, *, customer_id: UUID, content: bytes,
    requested_by: UUID | None = None, customer_consent_id: UUID | None = None,
) -> BankCheckOut:
    """The statement is saved as the customer's bank statement document, then analysed if an
    analyser is set up."""
    analyser = bank_data.get_statement_analyser()
    accounts = await analyser.analyse(content)
    start, end = bank_data.data_period()
    async with conn.transaction():
        document_id = await conn.fetchval(
            """
            INSERT INTO customer_documents (customer_id, doc_type, filename, mime_type, size_bytes, data)
            VALUES ($1, 'bank_statement', 'bank_statement.pdf', 'application/pdf', $2, $3) RETURNING id
            """,
            customer_id, len(content), content,
        )
        return await _save_check(
            conn, customer_id, source="bank_statement", provider=analyser.name, accounts=accounts,
            start=start, end=end, document_id=document_id,
            requested_by=requested_by, customer_consent_id=customer_consent_id,
        )

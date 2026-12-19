"""Connector (agent) empanelment: Aadhaar e-KYC, IFSC lookup and profile submission."""
import json
import secrets
from datetime import date, datetime, timedelta, timezone
from uuid import UUID

import asyncpg
import httpx
from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from pydantic import ValidationError

from .. import crypto
from ..config import get_settings
from ..db import get_db
from ..deps import get_current_user, require_role
from ..kyc import KycOtpError, get_provider, parse_aadhaar_or_vid
from ..schemas import (
    FIELD_MESSAGES,
    IFSC_RE,
    AadhaarOtpRequest,
    AadhaarOtpResponse,
    AadhaarVerify,
    IfscOut,
    KycDetailsOut,
    OnboardingStatusOut,
    OnboardingSubmit,
)

router = APIRouter(prefix="/api", tags=["agent onboarding"])
agent_user = require_role("agent")

# How long a verified e-KYC can be used to submit the form.
KYC_VALID_FOR = timedelta(hours=24)
_IMAGE_MAGIC = {"image/jpeg": b"\xff\xd8\xff", "image/png": b"\x89PNG\r\n\x1a\n"}

# Postgres constraint name -> (form field or None, message) for duplicate registrations.
_DUPLICATES = {
    "agent_profiles_aadhaar_hash_key": (None, "This Aadhaar is already registered with another connector"),
    "agent_profiles_pan_hash_key": ("pan", "This PAN is already registered with another connector"),
    "agent_profiles_pkey": (None, "Your empanelment form is already submitted"),
    "users_email_uq": ("email", "This email is already in use. Please use a different email."),
}


def _form_errors(status_code: int, errors: list[tuple[str | None, str]]) -> HTTPException:
    """Errors in FastAPI's validation shape, with loc pointing at the form field so the app can
    show each message on its field. A None field is a form-level error."""
    return HTTPException(
        status_code,
        [
            {"loc": ["body", "data", *(field.split(".") if field else [])], "msg": msg, "type": "value_error"}
            for field, msg in errors
        ],
    )


async def _ensure_not_submitted(conn: asyncpg.Connection, user_id: UUID) -> None:
    if await conn.fetchval("SELECT 1 FROM agent_profiles WHERE user_id = $1", user_id):
        raise HTTPException(status.HTTP_409_CONFLICT, _DUPLICATES["agent_profiles_pkey"][1])


@router.post("/agent/kyc/aadhaar/otp", response_model=AadhaarOtpResponse)
async def aadhaar_send_otp(
    body: AadhaarOtpRequest,
    user: asyncpg.Record = Depends(agent_user),
    conn: asyncpg.Connection = Depends(get_db),
):
    s = get_settings()
    try:
        number, id_type = parse_aadhaar_or_vid(body.aadhaar_or_vid)
    except ValueError as e:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, str(e))
    await _ensure_not_submitted(conn, user["id"])

    too_soon = await conn.fetchval(
        "SELECT 1 FROM aadhaar_kyc_sessions WHERE user_id = $1 AND created_at > now() - make_interval(secs => $2)",
        user["id"], float(s.otp_resend_seconds),
    )
    if too_soon:
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS,
            f"Please wait {s.otp_resend_seconds} seconds before requesting another OTP",
        )

    aadhaar_hash = crypto.keyed_hash("aadhaar", number)
    if await conn.fetchval("SELECT 1 FROM agent_profiles WHERE aadhaar_hash = $1", aadhaar_hash):
        raise HTTPException(status.HTTP_409_CONFLICT, _DUPLICATES["agent_profiles_aadhaar_hash_key"][1])

    provider = get_provider()
    ref = await provider.send_otp(number)
    session_id = await conn.fetchval(
        """
        INSERT INTO aadhaar_kyc_sessions
            (user_id, aadhaar_hash, aadhaar_last4, id_type, provider, provider_ref, expires_at, consent_at)
        VALUES ($1, $2, $3, $4, $5, $6, $7, now()) RETURNING id
        """,
        user["id"], aadhaar_hash, number[-4:], id_type, provider.name, ref,
        datetime.now(timezone.utc) + timedelta(seconds=s.otp_ttl_seconds),
    )
    # The sandbox has no Aadhaar-linked mobile, so it shows the sign-in number instead.
    phone = user["phone"] or ""
    return AadhaarOtpResponse(
        session_id=session_id,
        masked_mobile="XXXXXX" + phone[-4:],
        expires_in=s.otp_ttl_seconds,
        provider=provider.name,
    )


@router.post("/agent/kyc/aadhaar/verify", response_model=KycDetailsOut)
async def aadhaar_verify_otp(
    body: AadhaarVerify,
    user: asyncpg.Record = Depends(agent_user),
    conn: asyncpg.Connection = Depends(get_db),
):
    s = get_settings()
    session = await conn.fetchrow(
        """
        SELECT * FROM aadhaar_kyc_sessions
        WHERE id = $1 AND user_id = $2 AND verified_at IS NULL AND expires_at > now()
        """,
        body.session_id, user["id"],
    )
    if session is None:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "OTP expired. Please request a new one.")
    if session["attempts"] >= s.otp_max_attempts:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Too many wrong attempts. Please request a new OTP.")

    try:
        details = await get_provider().verify(session["provider_ref"], body.otp)
    except KycOtpError as e:
        await conn.execute("UPDATE aadhaar_kyc_sessions SET attempts = attempts + 1 WHERE id = $1", session["id"])
        raise HTTPException(status.HTTP_400_BAD_REQUEST, str(e))

    kyc_data = {
        "name": details.name,
        "date_of_birth": details.date_of_birth.isoformat(),
        "address": details.address,
    }
    await conn.execute(
        "UPDATE aadhaar_kyc_sessions SET verified_at = now(), kyc_data = $2::jsonb WHERE id = $1",
        session["id"], json.dumps(kyc_data),
    )
    return KycDetailsOut(
        session_id=session["id"],
        name=details.name,
        date_of_birth=details.date_of_birth,
        address=details.address,
        aadhaar_last4=session["aadhaar_last4"],
        provider=session["provider"],
    )


@router.get("/ifsc/{code}", response_model=IfscOut, dependencies=[Depends(get_current_user)])
async def ifsc_lookup(code: str):
    code = code.strip().upper()
    if not IFSC_RE.match(code):
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Enter a valid 11-character IFSC")
    try:
        async with httpx.AsyncClient(timeout=8) as client:
            res = await client.get(f"{get_settings().ifsc_api_url}/{code}")
    except httpx.HTTPError:
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "IFSC lookup is unavailable. Select your bank manually.")
    if res.status_code == 404:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "IFSC not found. Please check the code.")
    if res.status_code != 200:
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "IFSC lookup is unavailable. Select your bank manually.")
    d = res.json()
    return IfscOut(
        ifsc=code,
        bank=d.get("BANK", ""),
        branch=d.get("BRANCH", ""),
        city=d.get("CITY", ""),
        state=d.get("STATE", ""),
    )


@router.get("/agent/onboarding", response_model=OnboardingStatusOut)
async def onboarding_status(
    user: asyncpg.Record = Depends(agent_user), conn: asyncpg.Connection = Depends(get_db)
):
    row = await conn.fetchrow(
        "SELECT connector_code, submitted_at FROM agent_profiles WHERE user_id = $1", user["id"]
    )
    if row is None:
        return OnboardingStatusOut(submitted=False)
    return OnboardingStatusOut(submitted=True, **dict(row))


def _parse_submission(data: str) -> OnboardingSubmit:
    try:
        body = OnboardingSubmit.model_validate_json(data)
    except ValidationError as e:
        errors = []
        for err in e.errors(include_url=False):
            field = ".".join(str(part) for part in err["loc"]) or None
            if err["type"] == "value_error":
                msg = err["msg"].removeprefix("Value error, ")
            else:
                msg = FIELD_MESSAGES.get(field or "", "Please check this field")
            errors.append((field, msg))
        raise _form_errors(status.HTTP_422_UNPROCESSABLE_CONTENT, errors)
    if errors := body.conditional_errors():
        raise _form_errors(status.HTTP_422_UNPROCESSABLE_CONTENT, errors)
    return body


async def _read_selfie(selfie: UploadFile) -> tuple[bytes, str]:
    max_bytes = get_settings().max_selfie_bytes
    content = await selfie.read(max_bytes + 1)
    if len(content) > max_bytes:
        raise HTTPException(status.HTTP_413_CONTENT_TOO_LARGE, "Selfie must be under 5 MB")
    # Trust the bytes, not the client-declared content type.
    for mime, magic in _IMAGE_MAGIC.items():
        if content.startswith(magic):
            return content, mime
    raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Selfie must be a JPEG or PNG photo")


def _new_connector_code() -> str:
    return f"CONN-{secrets.randbelow(900_000) + 100_000}"


@router.post("/agent/onboarding", response_model=OnboardingStatusOut, status_code=status.HTTP_201_CREATED)
async def submit_onboarding(
    data: str = Form(..., description="OnboardingSubmit as JSON"),
    selfie: UploadFile = File(...),
    user: asyncpg.Record = Depends(agent_user),
    conn: asyncpg.Connection = Depends(get_db),
):
    body = _parse_submission(data)
    photo, mime = await _read_selfie(selfie)
    await _ensure_not_submitted(conn, user["id"])

    kyc = await conn.fetchrow(
        "SELECT * FROM aadhaar_kyc_sessions WHERE id = $1 AND user_id = $2 AND verified_at IS NOT NULL",
        body.kyc_session_id, user["id"],
    )
    if kyc is None:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Please complete Aadhaar verification first")
    if kyc["verified_at"] < datetime.now(timezone.utc) - KYC_VALID_FOR:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Aadhaar verification has expired. Please verify again.")
    kyc_data = json.loads(kyc["kyc_data"])
    addr = body.comm_address

    async with conn.transaction():
        try:
            for attempt in range(5):
                code = _new_connector_code()
                try:
                    async with conn.transaction():
                        await conn.execute(
                            """
                            INSERT INTO agent_profiles (
                                user_id, connector_code, kyc_session_id, aadhaar_hash, aadhaar_last4,
                                aadhaar_name, date_of_birth, aadhaar_address, comm_same_as_aadhaar,
                                comm_address_line1, comm_address_line2, comm_city, comm_state, comm_pincode,
                                email, nature_of_business, pan_enc, pan_hash, pan_last4, pan_name,
                                entity_type, entity_name, gst_registered, gstin,
                                bank_account_enc, bank_account_hash, bank_account_last4, bank_name, ifsc,
                                primary_product, referral_code, tnc_accepted_at
                            ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16,
                                      $17, $18, $19, $20, $21, $22, $23, $24, $25, $26, $27, $28, $29, $30,
                                      $31, now())
                            """,
                            user["id"], code, kyc["id"], kyc["aadhaar_hash"], kyc["aadhaar_last4"],
                            kyc_data["name"], date.fromisoformat(kyc_data["date_of_birth"]), kyc_data["address"],
                            body.comm_same_as_aadhaar,
                            addr.line1 if addr else None, addr.line2 if addr else None,
                            addr.city if addr else None, addr.state if addr else None,
                            addr.pincode if addr else None,
                            body.email.lower(), body.nature_of_business,
                            crypto.encrypt(body.pan), crypto.keyed_hash("pan", body.pan), body.pan[-4:],
                            body.pan_name.strip(),
                            body.entity_type, body.entity_name, body.gst_registered, body.gstin,
                            crypto.encrypt(body.bank_account), crypto.keyed_hash("bank", body.bank_account),
                            body.bank_account[-4:], body.bank_name.strip(), body.ifsc,
                            body.primary_product, body.referral_code,
                        )
                    break
                except asyncpg.UniqueViolationError as e:
                    if e.constraint_name != "agent_profiles_connector_code_key" or attempt == 4:
                        raise
            await conn.execute(
                "INSERT INTO agent_documents (user_id, kind, mime_type, data) VALUES ($1, 'selfie', $2, $3)",
                user["id"], mime, photo,
            )
            row = await conn.fetchrow(
                """
                UPDATE users SET full_name = $2, email = $3, preferred_language = $4, updated_at = now()
                WHERE id = $1 RETURNING id
                """,
                user["id"], kyc_data["name"], body.email.lower(), body.preferred_language,
            )
        except asyncpg.UniqueViolationError as e:
            if e.constraint_name not in _DUPLICATES:
                raise
            raise _form_errors(status.HTTP_409_CONFLICT, [_DUPLICATES[e.constraint_name]])

    submitted_at = await conn.fetchval("SELECT submitted_at FROM agent_profiles WHERE user_id = $1", row["id"])
    return OnboardingStatusOut(submitted=True, connector_code=code, submitted_at=submitted_at)

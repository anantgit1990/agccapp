import hmac
from datetime import datetime, timedelta, timezone

import asyncpg
from fastapi import APIRouter, Depends, HTTPException, Response, status

from ..config import get_settings
from ..db import get_db
from ..deps import get_current_user
from ..schemas import (
    OtpRequest,
    OtpRequestResponse,
    OtpVerify,
    ProfileUpdate,
    RefreshRequest,
    StaffLogin,
    TokenResponse,
    UserOut,
    normalize_phone,
)
from ..security import create_access_token, hash_otp, new_otp, new_refresh_token, sha256, verify_password
from ..sms import send_otp

router = APIRouter(prefix="/api", tags=["auth"])

USER_COLUMNS = "id, role::text AS role, phone, email, full_name, status::text AS status, staff_role, created_at"


def user_out(row: asyncpg.Record) -> UserOut:
    return UserOut(**{k: row[k] for k in UserOut.model_fields})


async def issue_tokens(conn: asyncpg.Connection, user: asyncpg.Record) -> TokenResponse:
    refresh = new_refresh_token()
    expires = datetime.now(timezone.utc) + timedelta(days=get_settings().refresh_token_days)
    await conn.execute(
        "INSERT INTO refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)",
        user["id"], sha256(refresh), expires,
    )
    return TokenResponse(
        access_token=create_access_token(str(user["id"]), user["role"]),
        refresh_token=refresh,
        user=user_out(user),
    )


@router.post("/auth/otp/request", response_model=OtpRequestResponse)
async def request_otp(body: OtpRequest, conn: asyncpg.Connection = Depends(get_db)):
    s = get_settings()
    too_soon = await conn.fetchval(
        """
        SELECT 1 FROM otp_codes
        WHERE phone = $1 AND role = $2::user_role AND created_at > now() - make_interval(secs => $3)
        """,
        body.phone, body.role, float(s.otp_resend_seconds),
    )
    if too_soon:
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS, f"Please wait {s.otp_resend_seconds} seconds before requesting another OTP"
        )

    user_status = await conn.fetchval(
        "SELECT status::text FROM users WHERE role = $1::user_role AND phone = $2", body.role, body.phone
    )
    if user_status == "suspended":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "This account is suspended. Please contact AGCC.")

    code = new_otp()
    await conn.execute(
        "INSERT INTO otp_codes (phone, role, code_hash, expires_at) VALUES ($1, $2::user_role, $3, $4)",
        body.phone, body.role, hash_otp(body.phone, body.role, code),
        datetime.now(timezone.utc) + timedelta(seconds=s.otp_ttl_seconds),
    )
    await send_otp(body.phone, code)
    return OtpRequestResponse(expires_in=s.otp_ttl_seconds, is_new_user=user_status is None)


@router.post("/auth/otp/verify", response_model=TokenResponse)
async def verify_otp(body: OtpVerify, conn: asyncpg.Connection = Depends(get_db)):
    s = get_settings()
    otp = await conn.fetchrow(
        """
        SELECT id, code_hash, attempts FROM otp_codes
        WHERE phone = $1 AND role = $2::user_role AND consumed_at IS NULL AND expires_at > now()
        ORDER BY created_at DESC LIMIT 1
        """,
        body.phone, body.role,
    )
    if otp is None:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "OTP expired. Please request a new one.")
    if otp["attempts"] >= s.otp_max_attempts:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Too many wrong attempts. Please request a new OTP.")
    if not hmac.compare_digest(otp["code_hash"], hash_otp(body.phone, body.role, body.code)):
        await conn.execute("UPDATE otp_codes SET attempts = attempts + 1 WHERE id = $1", otp["id"])
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Incorrect OTP")

    async with conn.transaction():
        consumed = await conn.fetchval(
            "UPDATE otp_codes SET consumed_at = now() WHERE id = $1 AND consumed_at IS NULL RETURNING id",
            otp["id"],
        )
        if consumed is None:
            raise HTTPException(status.HTTP_400_BAD_REQUEST, "OTP already used. Please request a new one.")

        name = (body.full_name or "").strip()
        user = await conn.fetchrow(
            f"SELECT {USER_COLUMNS} FROM users WHERE role = $1::user_role AND phone = $2", body.role, body.phone
        )
        if user is None:
            # New agents must be approved by staff before they can submit leads.
            initial_status = "pending" if body.role == "agent" else "active"
            user = await conn.fetchrow(
                f"""
                INSERT INTO users (role, phone, full_name, status)
                VALUES ($1::user_role, $2, $3, $4::user_status) RETURNING {USER_COLUMNS}
                """,
                body.role, body.phone, name, initial_status,
            )
        elif name and not user["full_name"]:
            user = await conn.fetchrow(
                f"UPDATE users SET full_name = $2, updated_at = now() WHERE id = $1 RETURNING {USER_COLUMNS}",
                user["id"], name,
            )

        if user["status"] == "suspended":
            raise HTTPException(status.HTTP_403_FORBIDDEN, "This account is suspended. Please contact AGCC.")
        return await issue_tokens(conn, user)


_BAD_CREDENTIALS = "Incorrect mobile/email or password"


async def authenticate_staff(conn: asyncpg.Connection, identifier: str, password: str) -> asyncpg.Record:
    """Checks a team member's sign-in, used by the mobile app and the staff web app.

    Repeated wrong passwords for one identifier lock it for the rest of the window
    (staff_login_max_failures within staff_login_window_minutes), whether or not the account
    exists, so the lock reveals nothing about which accounts exist.
    """
    s = get_settings()
    identifier = identifier.strip()
    if "@" in identifier:
        where, value = "lower(email) = $1", identifier.lower()
    else:
        try:
            where, value = "phone = $1", normalize_phone(identifier)
        except ValueError:
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, _BAD_CREDENTIALS)

    window = timedelta(minutes=s.staff_login_window_minutes)
    failures = await conn.fetchval(
        "SELECT count(*) FROM staff_login_failures WHERE identifier = $1 AND created_at > $2",
        value, datetime.now(timezone.utc) - window,
    )
    if failures >= s.staff_login_max_failures:
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS,
            f"Too many failed sign-in attempts. Try again in {s.staff_login_window_minutes} minutes.",
        )

    user = await conn.fetchrow(
        f"SELECT {USER_COLUMNS}, password_hash FROM users WHERE role = 'staff' AND {where}", value
    )
    if user is None or not verify_password(user["password_hash"], password):
        await conn.execute(
            """
            WITH pruned AS (DELETE FROM staff_login_failures WHERE created_at < $2)
            INSERT INTO staff_login_failures (identifier) VALUES ($1)
            """,
            value, datetime.now(timezone.utc) - window,
        )
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, _BAD_CREDENTIALS)
    if user["status"] != "active":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "This account is not active")
    await conn.execute("DELETE FROM staff_login_failures WHERE identifier = $1", value)
    return user


async def rotate_refresh_token(conn: asyncpg.Connection, refresh_token: str) -> TokenResponse:
    """Revokes `refresh_token` and issues a new pair for its user."""
    async with conn.transaction():
        user_id = await conn.fetchval(
            """
            UPDATE refresh_tokens SET revoked_at = now()
            WHERE token_hash = $1 AND revoked_at IS NULL AND expires_at > now()
            RETURNING user_id
            """,
            sha256(refresh_token),
        )
        if user_id is None:
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Session expired. Please sign in again.")
        user = await conn.fetchrow(f"SELECT {USER_COLUMNS} FROM users WHERE id = $1", user_id)
        if user["status"] == "suspended":
            raise HTTPException(status.HTTP_403_FORBIDDEN, "This account is suspended")
        return await issue_tokens(conn, user)


async def revoke_refresh_token(conn: asyncpg.Connection, refresh_token: str) -> None:
    await conn.execute(
        "UPDATE refresh_tokens SET revoked_at = now() WHERE token_hash = $1 AND revoked_at IS NULL",
        sha256(refresh_token),
    )


@router.post("/auth/staff/login", response_model=TokenResponse)
async def staff_login(body: StaffLogin, conn: asyncpg.Connection = Depends(get_db)):
    user = await authenticate_staff(conn, body.identifier, body.password)
    return await issue_tokens(conn, user)


@router.post("/auth/refresh", response_model=TokenResponse)
async def refresh(body: RefreshRequest, conn: asyncpg.Connection = Depends(get_db)):
    # Rotate: the old refresh token is revoked as the new one is issued.
    return await rotate_refresh_token(conn, body.refresh_token)


@router.post("/auth/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(body: RefreshRequest, conn: asyncpg.Connection = Depends(get_db)):
    await revoke_refresh_token(conn, body.refresh_token)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/me", response_model=UserOut)
async def me(user: asyncpg.Record = Depends(get_current_user)):
    return user_out(user)


@router.patch("/me", response_model=UserOut)
async def update_me(
    body: ProfileUpdate,
    user: asyncpg.Record = Depends(get_current_user),
    conn: asyncpg.Connection = Depends(get_db),
):
    try:
        row = await conn.fetchrow(
            f"""
            UPDATE users SET full_name = COALESCE($2, full_name), email = COALESCE($3, email), updated_at = now()
            WHERE id = $1 RETURNING {USER_COLUMNS}
            """,
            user["id"], body.full_name.strip() if body.full_name else None,
            body.email.lower() if body.email else None,
        )
    except asyncpg.UniqueViolationError:
        raise HTTPException(status.HTTP_409_CONFLICT, "That email is already in use")
    return user_out(row)

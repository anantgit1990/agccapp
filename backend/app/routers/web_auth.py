"""Sign-in for the staff web app (staff-web/).

The browser never sees the refresh token: it lives in an httpOnly, SameSite=Strict cookie
scoped to /api/web/auth, so page scripts cannot read it. The short-lived access token is
returned in the body and kept only in memory, then sent as a Bearer token like the mobile app.

Refresh and logout also require the X-AGCC-Web header. A cross-site page cannot add a custom
header without a CORS preflight, so together with SameSite=Strict this stops cross-site
requests from using the cookie (CSRF).
"""
import asyncpg
from fastapi import APIRouter, Depends, Header, HTTPException, Request, Response, status
from pydantic import BaseModel

from ..config import get_settings
from ..db import get_db
from ..schemas import StaffLogin, UserOut
from .auth import authenticate_staff, issue_tokens, revoke_refresh_token, rotate_refresh_token

router = APIRouter(prefix="/api/web/auth", tags=["web-auth"])

COOKIE_PATH = "/api/web/auth"
WEB_HEADER = "X-AGCC-Web"


class WebSession(BaseModel):
    access_token: str
    expires_in: int  # seconds
    user: UserOut


def _require_web_header(x_agcc_web: str | None = Header(default=None, alias=WEB_HEADER)) -> None:
    if x_agcc_web != "1":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Missing web client header")


def _set_cookie(response: Response, refresh_token: str) -> None:
    s = get_settings()
    response.set_cookie(
        s.web_refresh_cookie_name, refresh_token,
        max_age=s.refresh_token_days * 24 * 3600, path=COOKIE_PATH,
        httponly=True, secure=s.web_refresh_cookie_secure, samesite="strict",
    )


def _clear_cookie(response: Response) -> None:
    s = get_settings()
    response.delete_cookie(
        s.web_refresh_cookie_name, path=COOKIE_PATH,
        httponly=True, secure=s.web_refresh_cookie_secure, samesite="strict",
    )


def _session(tokens) -> WebSession:
    return WebSession(
        access_token=tokens.access_token,
        expires_in=get_settings().access_token_minutes * 60,
        user=tokens.user,
    )


@router.post("/login", response_model=WebSession, dependencies=[Depends(_require_web_header)])
async def login(body: StaffLogin, response: Response, conn: asyncpg.Connection = Depends(get_db)):
    user = await authenticate_staff(conn, body.identifier, body.password)
    tokens = await issue_tokens(conn, user)
    _set_cookie(response, tokens.refresh_token)
    return _session(tokens)


@router.post("/refresh", response_model=WebSession, dependencies=[Depends(_require_web_header)])
async def refresh(request: Request, response: Response, conn: asyncpg.Connection = Depends(get_db)):
    token = request.cookies.get(get_settings().web_refresh_cookie_name)
    if not token:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Not signed in")
    try:
        tokens = await rotate_refresh_token(conn, token)
        if tokens.user.role != "staff" or tokens.user.status != "active":
            await revoke_refresh_token(conn, tokens.refresh_token)
            raise HTTPException(status.HTTP_403_FORBIDDEN, "This account cannot use the team web app")
    except HTTPException as e:
        # FastAPI builds a fresh response for errors, so the cookie is cleared on that one.
        raise HTTPException(
            e.status_code, e.detail,
            headers={"Set-Cookie": _expired_cookie_header()},
        ) from None
    _set_cookie(response, tokens.refresh_token)
    return _session(tokens)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT, dependencies=[Depends(_require_web_header)])
async def logout(request: Request, conn: asyncpg.Connection = Depends(get_db)):
    token = request.cookies.get(get_settings().web_refresh_cookie_name)
    if token:
        await revoke_refresh_token(conn, token)
    response = Response(status_code=status.HTTP_204_NO_CONTENT)
    _clear_cookie(response)
    return response


def _expired_cookie_header() -> str:
    response = Response()
    _clear_cookie(response)
    return response.headers["set-cookie"]

import asyncpg
import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from .db import get_db
from .security import decode_access_token

_bearer = HTTPBearer(auto_error=False)


async def get_current_user(
    creds: HTTPAuthorizationCredentials | None = Depends(_bearer),
    conn: asyncpg.Connection = Depends(get_db),
) -> asyncpg.Record:
    if creds is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Not authenticated")
    try:
        payload = decode_access_token(creds.credentials)
    except jwt.PyJWTError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid or expired token")

    user = await conn.fetchrow("SELECT * FROM users WHERE id = $1::uuid", payload["sub"])
    if user is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "User not found")
    if user["status"] == "suspended":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Account suspended")
    return user


def require_role(*roles: str):
    async def checker(user: asyncpg.Record = Depends(get_current_user)) -> asyncpg.Record:
        if user["role"] not in roles:
            raise HTTPException(status.HTTP_403_FORBIDDEN, "Not allowed for this account type")
        return user

    return checker


async def require_active_agent(user: asyncpg.Record = Depends(require_role("agent"))) -> asyncpg.Record:
    if user["status"] != "active":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Agent account is awaiting approval")
    return user

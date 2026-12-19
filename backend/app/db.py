from collections.abc import AsyncIterator
from typing import Any
from urllib.parse import urlparse

import asyncpg

from .config import get_settings

pool: asyncpg.Pool | None = None


def connect_options(dsn: str) -> dict[str, Any]:
    """Extra asyncpg options for a DSN. Neon's pooled endpoint ("-pooler" host) runs PgBouncer in
    transaction mode, where a server connection is shared between clients, so asyncpg's named
    prepared-statement cache is turned off there."""
    if "-pooler" in (urlparse(dsn).hostname or ""):
        return {"statement_cache_size": 0}
    return {}


async def connect(dsn: str | None = None) -> None:
    global pool
    dsn = dsn or get_settings().database_url
    pool = await asyncpg.create_pool(dsn, min_size=1, max_size=10, **connect_options(dsn))


async def disconnect() -> None:
    global pool
    if pool is not None:
        await pool.close()
        pool = None


async def get_db() -> AsyncIterator[asyncpg.Connection]:
    if pool is None:
        raise RuntimeError("Database pool is not initialised")
    async with pool.acquire() as conn:
        yield conn

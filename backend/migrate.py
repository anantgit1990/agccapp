"""Applies backend/migrations/*.sql in filename order, each once, each in its own transaction.

Usage:  python migrate.py            (uses DATABASE_URL_UNPOOLED, the direct Neon URL, else DATABASE_URL)
        python migrate.py <dsn>      (e.g. a test database)
"""
import asyncio
import sys
from pathlib import Path

import asyncpg

MIGRATIONS_DIR = Path(__file__).resolve().parent / "migrations"


async def migrate(dsn: str) -> list[str]:
    conn = await asyncpg.connect(dsn)
    applied_now: list[str] = []
    try:
        await conn.execute(
            "CREATE TABLE IF NOT EXISTS schema_migrations ("
            " name text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())"
        )
        applied = {r["name"] for r in await conn.fetch("SELECT name FROM schema_migrations")}
        for path in sorted(MIGRATIONS_DIR.glob("*.sql")):
            if path.name in applied:
                continue
            async with conn.transaction():
                await conn.execute(path.read_text(encoding="utf-8"))
                await conn.execute("INSERT INTO schema_migrations (name) VALUES ($1)", path.name)
            applied_now.append(path.name)
    finally:
        await conn.close()
    return applied_now


def main() -> None:
    if len(sys.argv) > 1:
        dsn = sys.argv[1]
    else:
        from app.config import get_settings

        dsn = get_settings().direct_database_url
    applied = asyncio.run(migrate(dsn))
    for name in applied:
        print(f"applied {name}")
    if not applied:
        print("database is up to date")


if __name__ == "__main__":
    main()

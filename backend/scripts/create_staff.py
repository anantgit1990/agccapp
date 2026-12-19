"""Creates a team (staff) account, or updates its name, role, phone and password if the email
already exists.

Usage (from backend/):
  python -m scripts.create_staff --email admin@agcc.in --name "Admin"
  python -m scripts.create_staff --email priya@agcc.in --name "Priya" --role credit --phone 9876543210

Roles: sales, credit, verification, operations, collections, management (can do everything).
The password is prompted for, so it never lands in shell history.
"""
import argparse
import asyncio
import getpass

import asyncpg

from app.config import get_settings
from app.schemas import normalize_phone
from app.security import hash_password

ROLES = ["sales", "credit", "verification", "operations", "collections", "management"]


async def run(email: str, name: str, role: str, phone: str | None, password: str) -> None:
    conn = await asyncpg.connect(get_settings().direct_database_url)
    try:
        row = await conn.fetchrow(
            """
            INSERT INTO users (role, email, phone, full_name, password_hash, staff_role, status)
            VALUES ('staff', $1, $2, $3, $4, $5, 'active')
            ON CONFLICT (lower(email)) WHERE email IS NOT NULL
            DO UPDATE SET password_hash = EXCLUDED.password_hash,
                          full_name = EXCLUDED.full_name,
                          staff_role = EXCLUDED.staff_role,
                          phone = COALESCE(EXCLUDED.phone, users.phone),
                          updated_at = now()
            RETURNING id, (xmax = 0) AS inserted
            """,
            email.strip().lower(), phone, name.strip(), hash_password(password), role,
        )
    except asyncpg.UniqueViolationError:
        raise SystemExit("That mobile number already belongs to another team member")
    finally:
        await conn.close()
    print(("created" if row["inserted"] else "updated") + f" {role} team member {email} ({row['id']})")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--email", required=True)
    parser.add_argument("--name", required=True)
    parser.add_argument("--role", default="management", choices=ROLES)
    parser.add_argument("--phone", help="10-digit mobile number, to also sign in with it")
    args = parser.parse_args()
    phone = None
    if args.phone:
        try:
            phone = normalize_phone(args.phone)
        except ValueError as e:
            raise SystemExit(str(e))
    password = getpass.getpass("Password (min 10 chars): ")
    if len(password) < 10:
        raise SystemExit("Password must be at least 10 characters")
    if password != getpass.getpass("Repeat password: "):
        raise SystemExit("Passwords do not match")
    asyncio.run(run(args.email, args.name, args.role, phone, password))


if __name__ == "__main__":
    main()

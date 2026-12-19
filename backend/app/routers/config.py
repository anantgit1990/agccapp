"""Admin dynamic master configuration: Business Types and Business Activities.

Management-only CRUD under /api/admin, plus authenticated lookup endpoints under
/api/lookups that the loan application forms (customer, agent, staff) consume."""
from uuid import UUID

import asyncpg
from fastapi import APIRouter, Depends, HTTPException, Query, status

from ..config_schemas import (
    BusinessActivityIn,
    BusinessActivityOut,
    BusinessActivityUpdate,
    BusinessTypeIn,
    BusinessTypeOut,
    BusinessTypeUpdate,
    ConfigCategory,
    ConfigOptionIn,
    ConfigOptionOut,
    ConfigOptionUpdate,
    LookupItem,
    ProductRateOut,
    ProductRateUpdate,
)
from ..db import get_db
from ..deps import get_current_user, require_role

_staff = require_role("staff")


async def admin_user(user: asyncpg.Record = Depends(_staff)) -> asyncpg.Record:
    """Configuration is restricted to management (admin) staff."""
    if user["staff_role"] != "management":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Configuration is for admin staff only")
    return user


# The dropdown lists admins can manage, in display order. Keys are also the lookup categories
# the loan forms request.
CONFIG_CATEGORIES: list[tuple[str, str]] = [
    ("property_ownership_type", "Property Ownership Type"),
    ("home_property_type", "Property Type (Home Loan)"),
    ("loan_purpose", "Purpose of Loan"),
    ("loan_tenure", "Loan Tenure"),
    ("property_location", "Property Location"),
    ("employment_type", "Applicant / Employment Type"),
    ("salaried_category", "Salaried — Employment Type"),
    ("self_employed_category", "Self-Employed Category"),
    ("professional_occupation", "Occupation — Professional"),
    ("non_professional_occupation", "Occupation — Non-Professional"),
    ("business_constitution", "Business Constitution"),
    ("coapplicant_relationship", "Co-Applicant Relationship"),
    ("vehicle_brand", "Vehicle Brand"),
    ("owner_type", "Vehicle Owner Type"),
]
_CATEGORY_KEYS = {key for key, _ in CONFIG_CATEGORIES}

router = APIRouter(prefix="/api/admin", tags=["admin-config"], dependencies=[Depends(admin_user)])

_TYPE_COLUMNS = """
    bt.id, bt.name, bt.is_active, bt.created_at, bt.updated_at,
    (SELECT count(*) FROM business_activities ba WHERE ba.business_type_id = bt.id) AS activity_count
"""
_ACTIVITY_COLUMNS = """
    ba.id, ba.business_type_id, bt.name AS business_type_name,
    ba.name, ba.is_active, ba.created_at, ba.updated_at
"""


# ---- business types ----

@router.get("/business-types", response_model=list[BusinessTypeOut])
async def list_business_types(
    search: str | None = Query(default=None, max_length=120),
    status_filter: str | None = Query(default=None, alias="status", pattern="^(active|inactive)$"),
    conn: asyncpg.Connection = Depends(get_db),
):
    where, args = [], []
    if search:
        args.append(f"%{search.strip()}%")
        where.append(f"bt.name ILIKE ${len(args)}")
    if status_filter:
        args.append(status_filter == "active")
        where.append(f"bt.is_active = ${len(args)}")
    clause = f"WHERE {' AND '.join(where)}" if where else ""
    rows = await conn.fetch(
        f"SELECT {_TYPE_COLUMNS} FROM business_types bt {clause} ORDER BY bt.name", *args
    )
    return [BusinessTypeOut(**dict(r)) for r in rows]


@router.post("/business-types", response_model=BusinessTypeOut, status_code=status.HTTP_201_CREATED)
async def create_business_type(body: BusinessTypeIn, conn: asyncpg.Connection = Depends(get_db)):
    try:
        row = await conn.fetchrow(
            f"""
            WITH ins AS (
                INSERT INTO business_types (name, is_active) VALUES ($1, $2) RETURNING *
            )
            SELECT {_TYPE_COLUMNS} FROM ins bt
            """,
            body.name.strip(), body.is_active,
        )
    except asyncpg.UniqueViolationError:
        raise HTTPException(status.HTTP_409_CONFLICT, "A business type with this name already exists")
    return BusinessTypeOut(**dict(row))


@router.put("/business-types/{type_id}", response_model=BusinessTypeOut)
async def update_business_type(
    type_id: UUID, body: BusinessTypeUpdate, conn: asyncpg.Connection = Depends(get_db)
):
    fields = body.model_dump(exclude_unset=True)
    if "name" in fields:
        fields["name"] = fields["name"].strip()
    if not fields:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Nothing to update")
    sets = ", ".join(f"{k} = ${i + 2}" for i, k in enumerate(fields))
    try:
        row = await conn.fetchrow(
            f"""
            WITH upd AS (
                UPDATE business_types SET {sets}, updated_at = now() WHERE id = $1 RETURNING *
            )
            SELECT {_TYPE_COLUMNS} FROM upd bt
            """,
            type_id, *fields.values(),
        )
    except asyncpg.UniqueViolationError:
        raise HTTPException(status.HTTP_409_CONFLICT, "A business type with this name already exists")
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Business type not found")
    return BusinessTypeOut(**dict(row))


# ---- business activities ----

@router.get("/business-activities", response_model=list[BusinessActivityOut])
async def list_business_activities(
    business_type_id: UUID | None = Query(default=None),
    conn: asyncpg.Connection = Depends(get_db),
):
    where, args = [], []
    if business_type_id:
        args.append(business_type_id)
        where.append(f"ba.business_type_id = ${len(args)}")
    clause = f"WHERE {' AND '.join(where)}" if where else ""
    rows = await conn.fetch(
        f"""
        SELECT {_ACTIVITY_COLUMNS}
        FROM business_activities ba JOIN business_types bt ON bt.id = ba.business_type_id
        {clause} ORDER BY bt.name, ba.name
        """,
        *args,
    )
    return [BusinessActivityOut(**dict(r)) for r in rows]


async def _activity_row(conn: asyncpg.Connection, activity_id: UUID) -> asyncpg.Record:
    return await conn.fetchrow(
        f"""
        SELECT {_ACTIVITY_COLUMNS}
        FROM business_activities ba JOIN business_types bt ON bt.id = ba.business_type_id
        WHERE ba.id = $1
        """,
        activity_id,
    )


@router.post("/business-activities", response_model=BusinessActivityOut, status_code=status.HTTP_201_CREATED)
async def create_business_activity(body: BusinessActivityIn, conn: asyncpg.Connection = Depends(get_db)):
    parent = await conn.fetchval("SELECT id FROM business_types WHERE id = $1", body.business_type_id)
    if parent is None:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Select a valid business type")
    try:
        activity_id = await conn.fetchval(
            "INSERT INTO business_activities (business_type_id, name, is_active) VALUES ($1, $2, $3) RETURNING id",
            body.business_type_id, body.name.strip(), body.is_active,
        )
    except asyncpg.UniqueViolationError:
        raise HTTPException(status.HTTP_409_CONFLICT, "This activity already exists for the selected business type")
    return BusinessActivityOut(**dict(await _activity_row(conn, activity_id)))


@router.put("/business-activities/{activity_id}", response_model=BusinessActivityOut)
async def update_business_activity(
    activity_id: UUID, body: BusinessActivityUpdate, conn: asyncpg.Connection = Depends(get_db)
):
    fields = body.model_dump(exclude_unset=True)
    if "name" in fields:
        fields["name"] = fields["name"].strip()
    if "business_type_id" in fields:
        parent = await conn.fetchval("SELECT id FROM business_types WHERE id = $1", fields["business_type_id"])
        if parent is None:
            raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Select a valid business type")
    if not fields:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Nothing to update")
    sets = ", ".join(f"{k} = ${i + 2}" for i, k in enumerate(fields))
    try:
        updated = await conn.fetchval(
            f"UPDATE business_activities SET {sets}, updated_at = now() WHERE id = $1 RETURNING id",
            activity_id, *fields.values(),
        )
    except asyncpg.UniqueViolationError:
        raise HTTPException(status.HTTP_409_CONFLICT, "This activity already exists for the selected business type")
    if updated is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Business activity not found")
    return BusinessActivityOut(**dict(await _activity_row(conn, activity_id)))


# ---- generic dropdown lists (option sets) ----

_OPTION_COLUMNS = "id, category, name, is_active, sort_order, created_at, updated_at"


@router.get("/config-categories", response_model=list[ConfigCategory])
async def config_categories():
    return [ConfigCategory(key=k, label=label) for k, label in CONFIG_CATEGORIES]


@router.get("/config-options", response_model=list[ConfigOptionOut])
async def list_config_options(
    category: str = Query(..., max_length=60), conn: asyncpg.Connection = Depends(get_db)
):
    rows = await conn.fetch(
        f"SELECT {_OPTION_COLUMNS} FROM config_options WHERE category = $1 ORDER BY sort_order, name",
        category,
    )
    return [ConfigOptionOut(**dict(r)) for r in rows]


@router.post("/config-options", response_model=ConfigOptionOut, status_code=status.HTTP_201_CREATED)
async def create_config_option(body: ConfigOptionIn, conn: asyncpg.Connection = Depends(get_db)):
    if body.category not in _CATEGORY_KEYS:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Unknown list")
    try:
        row = await conn.fetchrow(
            f"INSERT INTO config_options (category, name, is_active, sort_order) "
            f"VALUES ($1, $2, $3, $4) RETURNING {_OPTION_COLUMNS}",
            body.category, body.name.strip(), body.is_active, body.sort_order,
        )
    except asyncpg.UniqueViolationError:
        raise HTTPException(status.HTTP_409_CONFLICT, "This option already exists in the list")
    return ConfigOptionOut(**dict(row))


@router.put("/config-options/{option_id}", response_model=ConfigOptionOut)
async def update_config_option(
    option_id: UUID, body: ConfigOptionUpdate, conn: asyncpg.Connection = Depends(get_db)
):
    fields = body.model_dump(exclude_unset=True)
    if "name" in fields:
        fields["name"] = fields["name"].strip()
    if not fields:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Nothing to update")
    sets = ", ".join(f"{k} = ${i + 2}" for i, k in enumerate(fields))
    try:
        row = await conn.fetchrow(
            f"UPDATE config_options SET {sets}, updated_at = now() WHERE id = $1 RETURNING {_OPTION_COLUMNS}",
            option_id, *fields.values(),
        )
    except asyncpg.UniqueViolationError:
        raise HTTPException(status.HTTP_409_CONFLICT, "This option already exists in the list")
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Option not found")
    return ConfigOptionOut(**dict(row))


# ---- per-product interest rates ----

@router.get("/product-rates", response_model=list[ProductRateOut])
async def list_product_rates(conn: asyncpg.Connection = Depends(get_db)):
    rows = await conn.fetch("SELECT requirement, annual_rate_pct FROM product_rates ORDER BY requirement")
    return [ProductRateOut(**dict(r)) for r in rows]


@router.put("/product-rates/{requirement}", response_model=ProductRateOut)
async def update_product_rate(
    requirement: str, body: ProductRateUpdate, conn: asyncpg.Connection = Depends(get_db)
):
    row = await conn.fetchrow(
        "UPDATE product_rates SET annual_rate_pct = $2, updated_at = now() "
        "WHERE requirement = $1 RETURNING requirement, annual_rate_pct",
        requirement, body.annual_rate_pct,
    )
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Unknown product")
    return ProductRateOut(**dict(row))


# ---- lookups (any authenticated user; loan forms) ----

lookups_router = APIRouter(
    prefix="/api/lookups", tags=["lookups"], dependencies=[Depends(get_current_user)]
)


@lookups_router.get("/business-types", response_model=list[LookupItem])
async def lookup_business_types(conn: asyncpg.Connection = Depends(get_db)):
    rows = await conn.fetch(
        "SELECT id, name FROM business_types WHERE is_active ORDER BY name"
    )
    return [LookupItem(**dict(r)) for r in rows]


@lookups_router.get("/business-activities", response_model=list[LookupItem])
async def lookup_business_activities(
    business_type_id: UUID = Query(...), conn: asyncpg.Connection = Depends(get_db)
):
    rows = await conn.fetch(
        """
        SELECT ba.id, ba.name FROM business_activities ba
        JOIN business_types bt ON bt.id = ba.business_type_id
        WHERE ba.business_type_id = $1 AND ba.is_active AND bt.is_active
        ORDER BY ba.name
        """,
        business_type_id,
    )
    return [LookupItem(**dict(r)) for r in rows]


@lookups_router.get("/config-options", response_model=list[LookupItem])
async def lookup_config_options(
    category: str = Query(..., max_length=60), conn: asyncpg.Connection = Depends(get_db)
):
    rows = await conn.fetch(
        "SELECT id, name FROM config_options WHERE category = $1 AND is_active ORDER BY sort_order, name",
        category,
    )
    return [LookupItem(**dict(r)) for r in rows]


@lookups_router.get("/product-rates", response_model=list[ProductRateOut])
async def lookup_product_rates(conn: asyncpg.Connection = Depends(get_db)):
    rows = await conn.fetch("SELECT requirement, annual_rate_pct FROM product_rates")
    return [ProductRateOut(**dict(r)) for r in rows]

"""Request/response models for the admin configuration module (business types and activities)
and the authenticated lookup endpoints the loan forms consume."""
from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field


# ---- business types ----

class BusinessTypeIn(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    is_active: bool = True


class BusinessTypeUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    is_active: bool | None = None


class BusinessTypeOut(BaseModel):
    id: UUID
    name: str
    is_active: bool
    activity_count: int
    created_at: datetime
    updated_at: datetime


# ---- business activities ----

class BusinessActivityIn(BaseModel):
    business_type_id: UUID
    name: str = Field(min_length=1, max_length=120)
    is_active: bool = True


class BusinessActivityUpdate(BaseModel):
    business_type_id: UUID | None = None
    name: str | None = Field(default=None, min_length=1, max_length=120)
    is_active: bool | None = None


class BusinessActivityOut(BaseModel):
    id: UUID
    business_type_id: UUID
    business_type_name: str
    name: str
    is_active: bool
    created_at: datetime
    updated_at: datetime


# ---- generic dropdown lists (option sets) ----

class ConfigOptionIn(BaseModel):
    category: str = Field(min_length=1, max_length=60)
    name: str = Field(min_length=1, max_length=120)
    is_active: bool = True
    sort_order: int = Field(default=0, ge=0, le=9999)


class ConfigOptionUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    is_active: bool | None = None
    sort_order: int | None = Field(default=None, ge=0, le=9999)


class ConfigOptionOut(BaseModel):
    id: UUID
    category: str
    name: str
    is_active: bool
    sort_order: int
    created_at: datetime
    updated_at: datetime


class ConfigCategory(BaseModel):
    key: str
    label: str


# ---- per-product interest rates (for the EMI estimate) ----

class ProductRateOut(BaseModel):
    requirement: str
    annual_rate_pct: float


class ProductRateUpdate(BaseModel):
    annual_rate_pct: float = Field(ge=0, le=100)


# ---- lookups (consumed by loan forms) ----

class LookupItem(BaseModel):
    id: UUID
    name: str

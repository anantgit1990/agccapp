import re
from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, EmailStr, Field, field_validator, model_validator

Role = Literal["customer", "agent", "staff"]
OtpRole = Literal["customer", "agent"]
UserStatus = Literal["active", "pending", "suspended"]

_PHONE_RE = re.compile(r"^[6-9]\d{9}$")


def normalize_phone(value: str) -> str:
    """Accepts Indian mobile numbers like 98765 43210, 098765..., +91 98765... and returns +919876543210."""
    digits = re.sub(r"[\s\-()]", "", value)
    if digits.startswith("+91"):
        digits = digits[3:]
    elif digits.startswith("91") and len(digits) == 12:
        digits = digits[2:]
    elif digits.startswith("0") and len(digits) == 11:
        digits = digits[1:]
    if not _PHONE_RE.match(digits):
        raise ValueError("Enter a valid 10-digit Indian mobile number")
    return "+91" + digits


class PhoneModel(BaseModel):
    phone: str

    @field_validator("phone")
    @classmethod
    def _phone(cls, v: str) -> str:
        return normalize_phone(v)


# ---- auth ----

class OtpRequest(PhoneModel):
    role: OtpRole


class OtpRequestResponse(BaseModel):
    expires_in: int
    is_new_user: bool


class OtpVerify(PhoneModel):
    role: OtpRole
    code: str = Field(pattern=r"^\d{6}$")
    full_name: str | None = Field(default=None, max_length=120)


class StaffLogin(BaseModel):
    # Work email or 10-digit mobile number.
    identifier: str = Field(min_length=3, max_length=200)
    password: str = Field(min_length=1, max_length=200)


class RefreshRequest(BaseModel):
    refresh_token: str


class UserOut(BaseModel):
    id: UUID
    role: Role
    phone: str | None
    email: str | None
    full_name: str
    status: UserStatus
    staff_role: str | None = None
    created_at: datetime


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    user: UserOut


class ProfileUpdate(BaseModel):
    full_name: str | None = Field(default=None, min_length=1, max_length=120)
    email: EmailStr | None = None


class AgentStatusChange(BaseModel):
    status: Literal["active", "suspended"]


# ---- agent (connector) empanelment ----

NatureOfBusiness = Literal["dsa", "self_employed", "salaried", "corporate_connector", "freelancer"]
EntityType = Literal["individual", "proprietorship", "partnership", "private_limited", "public_limited"]
SourcingProduct = Literal[
    "personal_loan", "unsecured_business_loan", "secured_business_loan",
    "housing_loan", "loan_against_property", "gold_loan", "vehicle_loan",
]
LanguageCode = Literal["en", "hi", "bn", "ta", "mr", "gu", "kn", "ml", "or", "pa", "te"]

PAN_RE = re.compile(r"^[A-Z]{5}[0-9]{4}[A-Z]$")
IFSC_RE = re.compile(r"^[A-Z]{4}0[A-Z0-9]{6}$")
GSTIN_RE = re.compile(r"^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$")
_GST_CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"


def gstin_checksum_valid(gstin: str) -> bool:
    total = 0
    for i, ch in enumerate(gstin[:14]):
        product = _GST_CHARS.index(ch) * (1 if i % 2 == 0 else 2)
        total += product // 36 + product % 36
    return _GST_CHARS[(36 - total % 36) % 36] == gstin[14]


def _upper_strip(v: str | None) -> str | None:
    return re.sub(r"\s", "", v).upper() if v is not None else None


# Shown when a field is missing or the wrong type, instead of Pydantic's generic wording.
FIELD_MESSAGES = {
    "kyc_session_id": "Please complete Aadhaar verification first",
    "comm_address.line1": "Enter address line 1",
    "comm_address.city": "Enter the city",
    "comm_address.state": "Enter the state",
    "comm_address.pincode": "Enter a valid 6-digit PIN code",
    "email": "Enter a valid email ID",
    "nature_of_business": "Select the nature of business",
    "pan": "Enter a valid PAN, e.g. ABCDE1234F",
    "pan_name": "Enter the name as per your PAN card",
    "entity_type": "Select the entity type",
    "entity_name": "Enter the entity name",
    "gstin": "Enter a valid 15-character GST number",
    "bank_account": "Enter a valid account number (9 to 18 digits)",
    "bank_name": "Select your bank",
    "ifsc": "Enter a valid 11-character IFSC, e.g. HDFC0001234",
    "primary_product": "Select the primary sourcing product",
    "referral_code": "Use only letters, digits and '-' (4 to 20 characters)",
    "tnc_accepted": "Please accept the terms and conditions",
}


class AadhaarOtpRequest(BaseModel):
    aadhaar_or_vid: str
    consent: bool

    @field_validator("consent")
    @classmethod
    def _consent(cls, v: bool) -> bool:
        if not v:
            raise ValueError("Aadhaar consent is required")
        return v


class AadhaarOtpResponse(BaseModel):
    session_id: UUID
    masked_mobile: str
    expires_in: int
    provider: str


class AadhaarVerify(BaseModel):
    session_id: UUID
    otp: str = Field(pattern=r"^\d{6}$")


class KycDetailsOut(BaseModel):
    session_id: UUID
    name: str
    date_of_birth: date
    address: str
    aadhaar_last4: str
    provider: str


class IfscOut(BaseModel):
    ifsc: str
    bank: str
    branch: str
    city: str
    state: str


class CommAddress(BaseModel):
    line1: str = Field(min_length=1, max_length=200)
    line2: str = Field(default="", max_length=200)
    city: str = Field(min_length=1, max_length=80)
    state: str = Field(min_length=1, max_length=80)
    pincode: str = Field(pattern=r"^[1-9][0-9]{5}$")


class OnboardingSubmit(BaseModel):
    kyc_session_id: UUID
    comm_same_as_aadhaar: bool = True
    comm_address: CommAddress | None = None
    email: EmailStr
    nature_of_business: NatureOfBusiness
    pan: str
    pan_name: str = Field(min_length=1, max_length=120)
    entity_type: EntityType
    entity_name: str | None = Field(default=None, max_length=200)
    gst_registered: bool = False
    gstin: str | None = None
    bank_account: str = Field(pattern=r"^\d{9,18}$")
    bank_name: str = Field(min_length=1, max_length=120)
    ifsc: str
    primary_product: SourcingProduct
    referral_code: str | None = None
    preferred_language: LanguageCode = "en"
    tnc_accepted: bool

    @field_validator("pan", "ifsc", mode="before")
    @classmethod
    def _normalise_required(cls, v):
        return _upper_strip(v) if isinstance(v, str) else v

    @field_validator("gstin", "referral_code", mode="before")
    @classmethod
    def _normalise_optional(cls, v):
        return (_upper_strip(v) or None) if isinstance(v, str) else v

    @field_validator("pan")
    @classmethod
    def _pan(cls, v: str) -> str:
        if not PAN_RE.match(v):
            raise ValueError("Enter a valid PAN, e.g. ABCDE1234F")
        return v

    @field_validator("ifsc")
    @classmethod
    def _ifsc(cls, v: str) -> str:
        if not IFSC_RE.match(v):
            raise ValueError("Enter a valid 11-character IFSC, e.g. HDFC0001234")
        return v

    @field_validator("referral_code")
    @classmethod
    def _referral(cls, v: str | None) -> str | None:
        if v is not None and not re.fullmatch(r"[A-Z0-9-]{4,20}", v):
            raise ValueError("Referral code can only contain letters, digits and '-'")
        return v

    @field_validator("tnc_accepted")
    @classmethod
    def _tnc(cls, v: bool) -> bool:
        if not v:
            raise ValueError("Please accept the terms and conditions")
        return v

    @model_validator(mode="after")
    def _drop_hidden_fields(self):
        # Values for fields the form hides are ignored rather than stored.
        if self.comm_same_as_aadhaar:
            self.comm_address = None
        if self.entity_type == "individual":
            self.entity_name = None
        elif self.entity_name is not None:
            self.entity_name = self.entity_name.strip() or None
        if not self.gst_registered:
            self.gstin = None
        return self

    def conditional_errors(self) -> list[tuple[str, str]]:
        """(field, message) for fields that are required only because of another field's value."""
        errors = []
        if not self.comm_same_as_aadhaar and self.comm_address is None:
            errors.append(("comm_address.line1", FIELD_MESSAGES["comm_address.line1"]))
        if self.entity_type != "individual" and not self.entity_name:
            errors.append(("entity_name", FIELD_MESSAGES["entity_name"]))
        if self.gst_registered and not (
            self.gstin and GSTIN_RE.match(self.gstin) and gstin_checksum_valid(self.gstin)
        ):
            errors.append(("gstin", FIELD_MESSAGES["gstin"]))
        return errors


class OnboardingStatusOut(BaseModel):
    submitted: bool
    connector_code: str | None = None
    submitted_at: datetime | None = None


class AgentProfileOut(BaseModel):
    user_id: UUID
    connector_code: str
    phone: str | None
    status: UserStatus
    aadhaar_last4: str
    aadhaar_name: str
    date_of_birth: date
    aadhaar_address: str
    comm_same_as_aadhaar: bool
    comm_address: CommAddress | None
    email: str
    nature_of_business: NatureOfBusiness
    pan: str
    pan_name: str
    entity_type: EntityType
    entity_name: str | None
    gst_registered: bool
    gstin: str | None
    bank_account_masked: str
    bank_name: str
    ifsc: str
    primary_product: SourcingProduct
    referral_code: str | None
    has_selfie: bool
    submitted_at: datetime

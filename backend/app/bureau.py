"""Credit bureau (CIBIL) score, fetched as a soft pull with the customer's consent.

A provider has one call:
  fetch_score(request) -> BureauScore    returns the CIBIL score (300-900), or None when the
                                         bureau has no history for the person ("NTC", new to credit)

Two providers exist, selected with BUREAU_PROVIDER:
  sandbox    no network call; returns a stable sample score derived from the PAN
  surepass   Surepass CIBIL credit report API (bearer token in SUREPASS_API_TOKEN)

Add a provider class here for a direct TransUnion CIBIL membership once the NBFC has one.
"""
import hashlib
from dataclasses import dataclass
from datetime import date

import httpx

from .config import get_settings

MIN_SCORE, MAX_SCORE = 300, 900


@dataclass
class BureauRequest:
    pan: str
    name: str
    mobile: str  # 10 digits, no country code
    gender: str  # 'male' | 'female' | 'other'
    date_of_birth: date | None = None


@dataclass
class BureauScore:
    score: int | None
    reference: str | None


class BureauError(Exception):
    """The provider rejected the request or could not be reached. The message is safe to show."""


class SandboxBureauProvider:
    name = "sandbox"

    async def fetch_score(self, req: BureauRequest) -> BureauScore:
        digest = hashlib.sha256(req.pan.encode()).digest()
        # PANs whose 4 digits end in 0 behave as "new to credit", to exercise that path.
        if req.pan[8] == "0":
            return BureauScore(score=None, reference=f"SBX-{digest.hex()[:12].upper()}")
        score = 600 + int.from_bytes(digest[:2], "big") % 251  # 600-850
        return BureauScore(score=score, reference=f"SBX-{digest.hex()[:12].upper()}")


class SurepassBureauProvider:
    name = "surepass"

    async def fetch_score(self, req: BureauRequest) -> BureauScore:
        s = get_settings()
        if not s.surepass_api_token:
            raise RuntimeError("SUREPASS_API_TOKEN is not set")
        payload = {
            "name": req.name,
            "mobile": req.mobile,
            "pan": req.pan,
            "gender": req.gender,
            "consent": "Y",
        }
        if req.date_of_birth:
            payload["dob"] = req.date_of_birth.isoformat()
        try:
            async with httpx.AsyncClient(base_url=s.surepass_base_url, timeout=30) as client:
                res = await client.post(
                    s.surepass_cibil_path,
                    json=payload,
                    headers={"Authorization": f"Bearer {s.surepass_api_token}"},
                )
        except httpx.HTTPError as e:
            raise BureauError("The credit bureau could not be reached. Please try again.") from e
        try:
            body = res.json()
        except ValueError:
            body = {}
        if res.status_code >= 400 or not body.get("success", res.status_code < 300):
            # Never echo the provider's message: it may name internal fields or account limits.
            print(f"[BUREAU] surepass {res.status_code}: {str(body.get('message'))[:200]}", flush=True)
            if res.status_code in (400, 404, 422):
                raise BureauError("The bureau could not match these details. Check your PAN, name and gender.")
            raise BureauError("The credit bureau is not available right now. Please try again later.")
        return parse_surepass(body)


def parse_surepass(body: dict) -> BureauScore:
    """Reads the score from a Surepass response. The score sits at data.credit_score; a few
    report variants nest it under data.credit_report instead, so both are checked."""
    data = body.get("data") or {}
    raw = data.get("credit_score")
    if raw in (None, ""):
        report = data.get("credit_report")
        if isinstance(report, list) and report:
            report = report[0]
        if isinstance(report, dict):
            scores = report.get("scores") or report.get("score")
            if isinstance(scores, list) and scores:
                scores = scores[0]
            if isinstance(scores, dict):
                raw = scores.get("score") or scores.get("value")
    return BureauScore(score=_to_score(raw), reference=data.get("client_id"))


def _to_score(raw) -> int | None:
    try:
        value = int(str(raw).strip())
    except (TypeError, ValueError):
        return None
    # CIBIL reports "-1" or "000-1" style values for no history; anything outside 300-900 is NTC.
    return value if MIN_SCORE <= value <= MAX_SCORE else None


def score_band(score: int | None) -> str:
    if score is None:
        return "no_history"
    if score >= 750:
        return "excellent"
    if score >= 700:
        return "good"
    if score >= 650:
        return "fair"
    return "poor"


def get_provider() -> SandboxBureauProvider | SurepassBureauProvider:
    provider = get_settings().bureau_provider
    if provider == "sandbox":
        return SandboxBureauProvider()
    if provider == "surepass":
        return SurepassBureauProvider()
    raise RuntimeError(f"Bureau provider '{provider}' is not implemented")

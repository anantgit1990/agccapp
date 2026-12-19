"""Average Bank Balance (ABB) from real bank data.

Two sources, each behind a provider:

Account Aggregator (RBI AA framework), selected with AA_PROVIDER:
  create_consent(mobile, from, to) -> (consent_ref, url)   url opens the AA consent screen
  consent_status(consent_ref) -> 'pending' | 'active' | 'rejected'
  create_session(consent_ref, from, to) -> session_ref     starts the data fetch
  fetch_session(session_ref) -> ('pending' | 'ready' | 'failed', accounts)
  'sandbox' approves at once and returns sample accounts; 'setu' calls Setu's FIU API.

Bank statement analyser, selected with STATEMENT_ANALYSER:
  analyse(pdf_bytes) -> list[Account] | None               None: needs manual review
  'sandbox' returns sample accounts; 'manual' leaves the statement for the credit team.

ABB is the average of daily closing balances over the period, summed across accounts. A day
with no transactions carries the previous day's closing balance forward.
"""
import hashlib
import random
from collections import defaultdict
from dataclasses import dataclass, field
from datetime import date, datetime, timedelta
from decimal import Decimal, InvalidOperation

import httpx

from .config import get_settings


@dataclass
class Txn:
    at: datetime
    type: str  # 'CREDIT' | 'DEBIT'
    amount: Decimal
    balance: Decimal | None  # balance after this transaction, when the bank reports it


@dataclass
class Account:
    masked: str
    bank: str
    current_balance: Decimal | None = None
    transactions: list[Txn] = field(default_factory=list)


@dataclass
class AbbResult:
    abb: int
    period_from: date
    period_to: date
    monthly: list[dict]  # [{"month": "2026-05", "abb": int, "credits": int}]


class BankDataError(Exception):
    """The provider rejected the request or could not be reached. The message is safe to show."""


def _dec(value) -> Decimal | None:
    try:
        return Decimal(str(value).strip())
    except (InvalidOperation, TypeError, ValueError):
        return None


def _signed(t: Txn) -> Decimal:
    return t.amount if t.type == "CREDIT" else -t.amount


def _daily_closing(account: Account, start: date, end: date) -> dict[date, Decimal]:
    txns = sorted(account.transactions, key=lambda t: t.at)
    if not txns:
        if account.current_balance is None:
            return {}
        return {start + timedelta(d): account.current_balance for d in range((end - start).days + 1)}
    # Some banks omit the running balance; rebuild it backwards from the current balance.
    if any(t.balance is None for t in txns):
        if account.current_balance is None:
            return {}
        bal = account.current_balance
        for t in reversed(txns):
            t.balance = bal
            bal -= _signed(t)
    closing_by_day: dict[date, Decimal] = {}
    for t in txns:
        closing_by_day[t.at.date()] = t.balance
    balance = txns[0].balance - _signed(txns[0])  # opening balance before the first transaction
    out: dict[date, Decimal] = {}
    day = start
    for t in txns:  # carry in transactions dated before the period
        if t.at.date() < start:
            balance = t.balance
    while day <= end:
        balance = closing_by_day.get(day, balance)
        out[day] = balance
        day += timedelta(1)
    return out


def compute_abb(accounts: list[Account], start: date, end: date) -> AbbResult | None:
    totals: dict[date, Decimal] = defaultdict(Decimal)
    credits: dict[str, Decimal] = defaultdict(Decimal)
    any_data = False
    for account in accounts:
        daily = _daily_closing(account, start, end)
        any_data = any_data or bool(daily)
        for day, bal in daily.items():
            totals[day] += bal
        for t in account.transactions:
            if t.type == "CREDIT" and start <= t.at.date() <= end:
                credits[t.at.strftime("%Y-%m")] += t.amount
    if not any_data:
        return None
    by_month: dict[str, list[Decimal]] = defaultdict(list)
    for day, bal in sorted(totals.items()):
        by_month[day.strftime("%Y-%m")].append(bal)
    monthly = [
        {"month": m, "abb": round(sum(v) / len(v)), "credits": round(credits.get(m, Decimal(0)))}
        for m, v in by_month.items()
    ]
    return AbbResult(
        abb=round(sum(totals.values()) / len(totals)), period_from=start, period_to=end, monthly=monthly,
    )


def data_period(today: date | None = None) -> tuple[date, date]:
    """The last BANK_DATA_MONTHS full calendar months."""
    today = today or date.today()
    end = today.replace(day=1) - timedelta(1)
    start = end.replace(day=1)
    for _ in range(get_settings().bank_data_months - 1):
        start = (start - timedelta(1)).replace(day=1)
    return start, end


# ---- sample data for the sandbox providers ----

def _sample_accounts(seed: bytes, start: date, end: date, bank: str) -> list[Account]:
    rng = random.Random(seed)
    base = rng.randrange(80_000, 900_000)
    balance = Decimal(base)
    txns: list[Txn] = []
    day = start
    while day <= end:
        for _ in range(rng.randrange(0, 3)):
            kind = "CREDIT" if rng.random() < 0.45 else "DEBIT"
            amount = Decimal(rng.randrange(2_000, max(3_000, base // 4)))
            if kind == "DEBIT" and amount > balance:
                kind = "CREDIT"
            balance += amount if kind == "CREDIT" else -amount
            at = datetime(day.year, day.month, day.day, rng.randrange(8, 20), rng.randrange(60))
            txns.append(Txn(at=at, type=kind, amount=amount, balance=balance))
        day += timedelta(1)
    last4 = f"{int.from_bytes(seed[:2], 'big') % 10_000:04d}"
    return [Account(masked=f"XXXXXX{last4}", bank=bank, current_balance=balance, transactions=txns)]


class SandboxAaProvider:
    name = "sandbox"

    async def create_consent(self, mobile: str, start: date, end: date) -> tuple[str, str | None]:
        ref = hashlib.sha256(f"{mobile}:{start}:{end}".encode()).hexdigest()[:24]
        return f"sbx-{ref}", None  # no consent screen: approved at once

    async def consent_status(self, consent_ref: str) -> str:
        return "active"

    async def create_session(self, consent_ref: str, start: date, end: date) -> str:
        return f"{consent_ref}:{start}:{end}"

    async def fetch_session(self, session_ref: str) -> tuple[str, list[Account]]:
        consent_ref, start, end = session_ref.split(":")
        return "ready", _sample_accounts(
            consent_ref.encode(), date.fromisoformat(start), date.fromisoformat(end), "Setu FIP (sandbox)",
        )


class SetuAaProvider:
    """Setu Account Aggregator, FIU API (https://docs.setu.co/data/account-aggregator)."""

    name = "setu"
    _ACTIVE = {"ACTIVE", "APPROVED"}
    _REJECTED = {"REJECTED", "REVOKED", "EXPIRED", "PAUSED"}

    async def _call(self, method: str, path: str, body: dict | None = None) -> dict:
        s = get_settings()
        if not (s.setu_client_id and s.setu_client_secret and s.setu_product_instance_id):
            raise RuntimeError("SETU_CLIENT_ID, SETU_CLIENT_SECRET and SETU_PRODUCT_INSTANCE_ID must be set")
        headers = {
            "x-client-id": s.setu_client_id,
            "x-client-secret": s.setu_client_secret,
            "x-product-instance-id": s.setu_product_instance_id,
        }
        try:
            async with httpx.AsyncClient(base_url=s.setu_base_url, timeout=30) as client:
                res = await client.request(method, f"{s.setu_api_prefix}{path}", json=body, headers=headers)
        except httpx.HTTPError as e:
            raise BankDataError("Could not reach the Account Aggregator. Please try again.") from e
        try:
            data = res.json()
        except ValueError:
            data = {}
        if res.status_code >= 400:
            # Never echo the provider's message: it may name internal fields or account limits.
            print(f"[AA] setu {method} {path} {res.status_code}: {str(data.get('errorMsg'))[:200]}", flush=True)
            raise BankDataError("The Account Aggregator could not process this request. Please try again later.")
        return data

    async def create_consent(self, mobile: str, start: date, end: date) -> tuple[str, str | None]:
        data = await self._call("POST", "/consents", {
            "consentDuration": {"unit": "MONTH", "value": "1"},
            "vua": mobile,
            "dataRange": {"from": f"{start.isoformat()}T00:00:00Z", "to": f"{end.isoformat()}T23:59:59Z"},
            "consentMode": "STORE",
            "fetchType": "ONETIME",
            "consentTypes": ["PROFILE", "SUMMARY", "TRANSACTIONS"],
            "fiTypes": ["DEPOSIT"],
            "purpose": {
                "code": "103",
                "refUri": "https://api.rebit.org.in/aa/purpose/103.xml",
                "text": "Aggregated statement",
                "category": {"type": "string"},
            },
            "dataLife": {"unit": "MONTH", "value": 1},
            "frequency": {"unit": "MONTHLY", "value": 1},
            "redirectUrl": get_settings().setu_redirect_url,
            "context": [],
        })
        return data["id"], data.get("url")

    async def consent_status(self, consent_ref: str) -> str:
        status = str((await self._call("GET", f"/consents/{consent_ref}")).get("status", "")).upper()
        if status in self._ACTIVE:
            return "active"
        return "rejected" if status in self._REJECTED else "pending"

    async def create_session(self, consent_ref: str, start: date, end: date) -> str:
        data = await self._call("POST", "/sessions", {
            "consentId": consent_ref,
            "dataRange": {"from": f"{start.isoformat()}T00:00:00Z", "to": f"{end.isoformat()}T23:59:59Z"},
            "format": "json",
        })
        return data["id"]

    async def fetch_session(self, session_ref: str) -> tuple[str, list[Account]]:
        data = await self._call("GET", f"/sessions/{session_ref}")
        status = str(data.get("status", "")).upper()
        if status in ("FAILED", "EXPIRED"):
            return "failed", []
        if status not in ("COMPLETED", "PARTIAL"):
            return "pending", []
        accounts = parse_setu_accounts(data)
        return ("ready", accounts) if accounts else ("failed", [])


def parse_setu_accounts(data: dict) -> list[Account]:
    """Deposit accounts from a Setu data session (GET /sessions/:id). Accounts that the bank did
    not deliver have no data and are skipped. Also accepts the FI_DATA_READY webhook shape."""
    out: list[Account] = []
    for fip in data.get("fips") or data.get("fiData") or []:
        bank = str(fip.get("fipID") or fip.get("fipId") or "")
        for item in fip.get("accounts") or fip.get("data") or []:
            account = ((item.get("data") or item.get("decryptedFI") or {}) or {}).get("account")
            if not isinstance(account, dict):
                continue
            summary = account.get("summary") or {}
            raw = (account.get("transactions") or {}).get("transaction") or []
            txns = []
            for t in raw if isinstance(raw, list) else [raw]:
                amount = _dec(t.get("amount"))
                ts = t.get("transactionTimestamp") or t.get("valueDate")
                if amount is None or not ts:
                    continue
                try:
                    at = datetime.fromisoformat(str(ts).replace("Z", "+00:00"))
                except ValueError:
                    continue
                txns.append(Txn(
                    at=at, type=str(t.get("type", "")).upper(), amount=amount, balance=_dec(t.get("currentBalance")),
                ))
            masked = str(account.get("maskedAccNumber") or item.get("maskedAccNumber") or "")
            out.append(Account(
                masked=masked, bank=bank, current_balance=_dec(summary.get("currentBalance")), transactions=txns,
            ))
    return out


class SandboxStatementAnalyser:
    name = "sandbox"

    async def analyse(self, content: bytes) -> list[Account] | None:
        start, end = data_period()
        return _sample_accounts(hashlib.sha256(content).digest(), start, end, "Bank statement (sandbox)")


class ManualStatementAnalyser:
    """No automatic analysis: the statement goes to the credit team, who enter the ABB."""

    name = "manual"

    async def analyse(self, content: bytes) -> list[Account] | None:
        return None


def get_aa_provider() -> SandboxAaProvider | SetuAaProvider:
    provider = get_settings().aa_provider
    if provider == "sandbox":
        return SandboxAaProvider()
    if provider == "setu":
        return SetuAaProvider()
    raise RuntimeError(f"Account Aggregator provider '{provider}' is not implemented")


def get_statement_analyser() -> SandboxStatementAnalyser | ManualStatementAnalyser:
    analyser = get_settings().statement_analyser
    if analyser == "sandbox":
        return SandboxStatementAnalyser()
    if analyser == "manual":
        return ManualStatementAnalyser()
    raise RuntimeError(f"Statement analyser '{analyser}' is not implemented")

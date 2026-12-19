"""Aadhaar e-KYC.

A provider has two calls, matching how licensed e-KYC APIs work:
  send_otp(number) -> ref       the provider texts an OTP to the Aadhaar-linked mobile and
                                returns a transaction reference
  verify(ref, otp) -> details   the provider checks the OTP and returns the e-KYC details

Only a sandbox provider exists so far. It prints the OTP to the server console and returns
sample details. For production, add a provider class for your licensed KYC partner (an
UIDAI-registered AUA/KUA or a DigiLocker-based service) and select it with KYC_PROVIDER.
"""
import hashlib
import hmac
import re
import secrets
from dataclasses import dataclass
from datetime import date

from .config import get_settings

# Verhoeff checksum tables; every valid Aadhaar number passes this check.
_D = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], [1, 2, 3, 4, 0, 6, 7, 8, 9, 5], [2, 3, 4, 0, 1, 7, 8, 9, 5, 6],
    [3, 4, 0, 1, 2, 8, 9, 5, 6, 7], [4, 0, 1, 2, 3, 9, 5, 6, 7, 8], [5, 9, 8, 7, 6, 0, 4, 3, 2, 1],
    [6, 5, 9, 8, 7, 1, 0, 4, 3, 2], [7, 6, 5, 9, 8, 2, 1, 0, 4, 3], [8, 7, 6, 5, 9, 3, 2, 1, 0, 4],
    [9, 8, 7, 6, 5, 4, 3, 2, 1, 0],
]
_P = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], [1, 5, 7, 6, 2, 8, 3, 0, 9, 4], [5, 8, 0, 3, 7, 9, 6, 1, 4, 2],
    [8, 9, 1, 6, 0, 4, 3, 5, 2, 7], [9, 4, 5, 3, 1, 2, 6, 8, 7, 0], [4, 2, 8, 6, 5, 7, 3, 9, 0, 1],
    [2, 7, 9, 3, 8, 0, 6, 4, 1, 5], [7, 0, 4, 6, 9, 1, 3, 2, 5, 8],
]


def verhoeff_valid(number: str) -> bool:
    c = 0
    for i, ch in enumerate(reversed(number)):
        c = _D[c][_P[i % 8][int(ch)]]
    return c == 0


def parse_aadhaar_or_vid(value: str) -> tuple[str, str]:
    """Returns (digits, 'aadhaar' | 'vid') or raises ValueError."""
    digits = re.sub(r"[\s-]", "", value)
    if re.fullmatch(r"[2-9]\d{11}", digits) and verhoeff_valid(digits):
        return digits, "aadhaar"
    if re.fullmatch(r"\d{16}", digits) and verhoeff_valid(digits):
        return digits, "vid"
    raise ValueError("Enter a valid 12-digit Aadhaar number or 16-digit Virtual ID")


@dataclass
class KycDetails:
    name: str
    date_of_birth: date
    address: str


class KycOtpError(Exception):
    """The OTP was wrong or the provider rejected it."""


class SandboxKycProvider:
    name = "sandbox"

    @staticmethod
    def _sign(nonce: str, otp: str) -> str:
        key = get_settings().jwt_secret.encode()
        return hmac.new(key, f"sandbox-kyc:{nonce}:{otp}".encode(), hashlib.sha256).hexdigest()

    async def send_otp(self, id_number: str) -> str:
        otp = f"{secrets.randbelow(1_000_000):06d}"
        nonce = secrets.token_urlsafe(16)
        print(f"[AADHAAR-OTP] ...{id_number[-4:]}: {otp}", flush=True)
        # Stateless: the reference carries a keyed hash of the OTP, never the OTP itself.
        return f"{nonce}.{self._sign(nonce, otp)}"

    async def verify(self, ref: str, otp: str) -> KycDetails:
        nonce, _, signature = ref.partition(".")
        if not hmac.compare_digest(signature, self._sign(nonce, otp)):
            raise KycOtpError("Incorrect OTP")
        return KycDetails(
            name="Anant Kumar Gupta",
            date_of_birth=date(1990, 8, 15),
            address="12, 3rd Cross, MG Road, Indiranagar, Bengaluru, Karnataka - 560038",
        )


def get_provider() -> SandboxKycProvider:
    provider = get_settings().kyc_provider
    if provider == "sandbox":
        return SandboxKycProvider()
    raise RuntimeError(f"KYC provider '{provider}' is not implemented")

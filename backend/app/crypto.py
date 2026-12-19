"""Field-level encryption and keyed hashing for PAN, bank account and Aadhaar numbers."""
import hashlib
import hmac
from functools import lru_cache

from cryptography.fernet import Fernet

from .config import get_settings


@lru_cache
def _fernet() -> Fernet:
    return Fernet(get_settings().field_encryption_key.encode())


def encrypt(value: str) -> str:
    return _fernet().encrypt(value.encode()).decode()


def decrypt(token: str) -> str:
    return _fernet().decrypt(token.encode()).decode()


def keyed_hash(kind: str, value: str) -> str:
    """Deterministic, so it can back a UNIQUE constraint, but useless without the server key."""
    key = get_settings().field_encryption_key.encode()
    return hmac.new(key, f"{kind}:{value}".encode(), hashlib.sha256).hexdigest()

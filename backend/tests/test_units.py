import pytest

from app.schemas import normalize_phone
from app.security import create_access_token, decode_access_token, hash_password, verify_password


@pytest.mark.parametrize(
    "raw", ["9876543210", "98765 43210", "+91 98765-43210", "919876543210", "09876543210"]
)
def test_normalize_phone_accepts_indian_formats(raw):
    assert normalize_phone(raw) == "+919876543210"


@pytest.mark.parametrize("raw", ["12345", "5876543210", "+1 415 555 0100", "abcdefghij"])
def test_normalize_phone_rejects_invalid(raw):
    with pytest.raises(ValueError):
        normalize_phone(raw)


def test_password_hash_roundtrip():
    h = hash_password("correct horse battery")
    assert verify_password(h, "correct horse battery")
    assert not verify_password(h, "wrong")


def test_access_token_roundtrip():
    payload = decode_access_token(create_access_token("abc", "staff"))
    assert payload["sub"] == "abc" and payload["role"] == "staff"

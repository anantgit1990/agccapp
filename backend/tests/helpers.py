from app.kyc import _D, _P

_INV = [0, 4, 3, 2, 1, 5, 6, 7, 8, 9]


def with_verhoeff_digit(prefix: str) -> str:
    """Appends the Verhoeff check digit, giving a well-formed test Aadhaar/VID number."""
    c = 0
    for i, ch in enumerate(reversed(prefix)):
        c = _D[c][_P[(i + 1) % 8][int(ch)]]
    return prefix + str(_INV[c])


TEST_AADHAAR = with_verhoeff_digit("23456789012")

# Smallest valid JPEG header; the API only checks the magic bytes.
TINY_JPEG = b"\xff\xd8\xff\xe0" + b"\x00" * 64


def onboarding_payload(kyc_session_id: str, **overrides) -> dict:
    data = {
        "kyc_session_id": kyc_session_id,
        "comm_same_as_aadhaar": True,
        "email": "ravi@example.com",
        "nature_of_business": "dsa",
        "pan": "ABCDE1234F",
        "pan_name": "Anant Kumar Gupta",
        "entity_type": "individual",
        "gst_registered": False,
        "bank_account": "123456789012",
        "bank_name": "HDFC Bank",
        "ifsc": "HDFC0001234",
        "primary_product": "personal_loan",
        "preferred_language": "hi",
        "tnc_accepted": True,
    }
    data.update(overrides)
    return data

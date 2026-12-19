import pytest
from pydantic import ValidationError

from app.kyc import parse_aadhaar_or_vid, verhoeff_valid
from app.schemas import OnboardingSubmit, gstin_checksum_valid
from tests.helpers import TEST_AADHAAR, onboarding_payload, with_verhoeff_digit

SESSION = "00000000-0000-0000-0000-000000000001"


def test_aadhaar_checksum():
    assert verhoeff_valid(TEST_AADHAAR)
    bad = TEST_AADHAAR[:-1] + str((int(TEST_AADHAAR[-1]) + 1) % 10)
    assert not verhoeff_valid(bad)


def test_parse_aadhaar_and_vid():
    spaced = " ".join(TEST_AADHAAR[i:i + 4] for i in range(0, 12, 4))
    assert parse_aadhaar_or_vid(spaced) == (TEST_AADHAAR, "aadhaar")
    vid = with_verhoeff_digit("912345678901234")
    assert parse_aadhaar_or_vid(vid) == (vid, "vid")
    with pytest.raises(ValueError):
        parse_aadhaar_or_vid("123456789012")  # Aadhaar never starts with 0 or 1


def test_gstin_checksum():
    assert gstin_checksum_valid("27AAPFU0939F1ZV")
    assert not gstin_checksum_valid("27AAPFU0939F1ZW")


def test_valid_payload_normalises_fields():
    s = OnboardingSubmit(**onboarding_payload(SESSION, pan=" abcde1234f ", ifsc="hdfc0001234", entity_name="ignored"))
    assert s.pan == "ABCDE1234F" and s.ifsc == "HDFC0001234"
    assert s.entity_name is None  # cleared for individuals


@pytest.mark.parametrize(
    "overrides",
    [
        {"pan": "ABCD1234F"},
        {"ifsc": "HDFC1234567"},
        {"email": "not-an-email"},
        {"bank_account": "12ab"},
        {"tnc_accepted": False},
        {"nature_of_business": "other"},
        {"pan": ""},
        {"bank_name": None},
    ],
)
def test_invalid_payloads_rejected(overrides):
    with pytest.raises(ValidationError):
        OnboardingSubmit(**onboarding_payload(SESSION, **overrides))


@pytest.mark.parametrize(
    ("overrides", "field"),
    [
        ({"comm_same_as_aadhaar": False}, "comm_address.line1"),
        ({"entity_type": "partnership"}, "entity_name"),
        ({"entity_type": "partnership", "entity_name": "   "}, "entity_name"),
        ({"gst_registered": True}, "gstin"),
        ({"gst_registered": True, "gstin": "27AAPFU0939F1ZW"}, "gstin"),  # bad checksum
    ],
)
def test_conditional_fields_required(overrides, field):
    s = OnboardingSubmit(**onboarding_payload(SESSION, **overrides))
    assert [f for f, _ in s.conditional_errors()] == [field]


def test_conditional_fields_accepted_when_present():
    s = OnboardingSubmit(**onboarding_payload(
        SESSION,
        comm_same_as_aadhaar=False,
        comm_address={"line1": "Flat 4", "city": "Pune", "state": "Maharashtra", "pincode": "411001"},
        entity_type="partnership", entity_name="Gupta & Sons",
        gst_registered=True, gstin="27aapfu0939f1zv",
    ))
    assert s.comm_address.city == "Pune" and s.gstin == "27AAPFU0939F1ZV"
    assert s.conditional_errors() == []

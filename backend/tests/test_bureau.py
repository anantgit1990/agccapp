import pytest

from app.bureau import BureauRequest, SandboxBureauProvider, parse_surepass, score_band


@pytest.fixture
def anyio_backend():
    return "asyncio"


def test_parse_surepass_top_level_score():
    result = parse_surepass({"success": True, "data": {"client_id": "credit_report_abc", "credit_score": "762"}})
    assert result.score == 762 and result.reference == "credit_report_abc"


def test_parse_surepass_nested_score():
    body = {"data": {"credit_report": [{"scores": [{"score": "0705"}]}]}}
    assert parse_surepass(body).score == 705


@pytest.mark.parametrize("raw", ["-1", "000-1", "", None, "0", "1"])
def test_parse_surepass_no_history(raw):
    assert parse_surepass({"data": {"credit_score": raw}}).score is None


@pytest.mark.parametrize(
    ("score", "band"),
    [(None, "no_history"), (300, "poor"), (649, "poor"), (650, "fair"), (700, "good"), (750, "excellent"), (900, "excellent")],
)
def test_score_band(score, band):
    assert score_band(score) == band


@pytest.mark.anyio
async def test_sandbox_is_stable_and_in_range():
    provider = SandboxBureauProvider()
    req = BureauRequest(pan="ABCDE1234F", name="Rahul Sharma", mobile="9000000010", gender="male")
    first, second = await provider.fetch_score(req), await provider.fetch_score(req)
    assert first == second and 600 <= first.score <= 850
    req.pan = "ABCDE1230F"
    assert (await provider.fetch_score(req)).score is None

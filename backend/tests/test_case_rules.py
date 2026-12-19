from datetime import date, datetime, timedelta, timezone

from app import cases as rules


def test_next_stages_move_one_step_or_close():
    assert rules.next_stages("received", None) == ["screened", "rejected", "withdrawn"]
    assert rules.next_stages("decision", None) == ["rejected", "withdrawn"]
    assert rules.next_stages("decision", "approved")[0] == "disbursed"
    assert rules.next_stages("disbursed", "approved") == []


def test_management_can_do_everything_others_only_their_part():
    assert rules.can("management", rules.ASSESSMENT_ROLES)
    assert rules.can("credit", rules.ASSESSMENT_ROLES)
    assert not rules.can("sales", rules.ASSESSMENT_ROLES)
    assert not rules.can(None, rules.LEAD_ROLES)


def test_sla_state():
    now = datetime(2026, 1, 1, tzinfo=timezone.utc)
    assert rules.sla_state("screened", now - timedelta(minutes=1), now) == "breached"
    assert rules.sla_state("screened", now + timedelta(hours=5), now) == "due_today"
    assert rules.sla_state("screened", now + timedelta(hours=30), now) == "on_track"
    assert rules.sla_state("disbursed", now - timedelta(days=9), now) == "closed"


def test_customer_progress_maps_team_stages():
    p = rules.customer_progress("received", None)
    assert [s["state"] for s in p["steps"]] == ["done", "current"] + ["upcoming"] * 5
    p = rules.customer_progress("verification", None)
    assert [s["key"] for s in p["steps"] if s["state"] == "current"] == ["lender_matching"]
    assert p["eta_days"][0] < p["eta_days"][1]
    p = rules.customer_progress("decision", "approved")
    assert [s["state"] for s in p["steps"]][-2:] == ["done", "current"]
    p = rules.customer_progress("disbursed", "approved")
    assert p["percent"] == 100 and p["eta_days"] is None


def test_category_status():
    assert rules.category_status(["verified", "verified"]) == "verified"
    assert rules.category_status(["verified", "rejected"]) == "action_needed"
    assert rules.category_status(["uploaded", "verified"]) == "under_review"
    assert rules.category_status(["uploaded", None]) == "pending"


def test_readiness_rewards_documents_and_stability():
    profile = {"applicant_type": "business", "annual_turnover": 1_00_00_000, "year_established": 2018}
    empty = rules.readiness_score(profile, {}, 25_00_000, today=date(2026, 1, 1))
    full = rules.readiness_score(
        profile,
        {t: "verified" for t in rules.required_documents("business")},
        25_00_000,
        today=date(2026, 1, 1),
    )
    assert empty["score"] < full["score"]
    assert full["parameters"]["documentation"] == 100 and full["parameters"]["business_stability"] == 90
    assert full["band"] in ("good", "excellent") and "complete_documents" not in full["tips"]
    assert "upload_bank_statement" in empty["tips"] and "upload_gst" in empty["tips"]


def test_readiness_for_individual_needs_no_business_details():
    r = rules.readiness_score({"applicant_type": "individual"}, {}, 5_00_000)
    assert "add_business_details" not in r["tips"] and "upload_aadhaar" in r["tips"]
    assert 0 <= r["score"] <= 100

"""End-to-end flows against a real Postgres. Skipped unless TEST_DATABASE_URL is set, e.g.

    $env:TEST_DATABASE_URL = "postgresql://loan_app:<password>@localhost:5432/loan_app_test"

The test database is wiped and re-migrated on every run, so never point this at loan_app.
"""
import json
import os
import re

import asyncpg
import httpx
import pytest

from app import db
from app.main import app
from app.security import hash_password
from migrate import migrate
from tests.helpers import TEST_AADHAAR, TINY_JPEG, onboarding_payload

TEST_DSN = os.environ.get("TEST_DATABASE_URL")
pytestmark = [
    pytest.mark.anyio,
    pytest.mark.skipif(not TEST_DSN, reason="TEST_DATABASE_URL not set"),
]

TINY_PDF = b"%PDF-1.4\n%test\n"
PASSWORD = "staff-password-1"


@pytest.fixture
def anyio_backend():
    return "asyncio"


@pytest.fixture
async def client():
    conn = await asyncpg.connect(TEST_DSN)
    await conn.execute("DROP SCHEMA public CASCADE; CREATE SCHEMA public;")
    await conn.close()
    await migrate(TEST_DSN)
    await db.connect(TEST_DSN)
    try:
        async with db.pool.acquire() as c:
            for email, name, role, phone in [
                ("admin@agcc.in", "Admin", "management", "+919811111111"),
                ("credit@agcc.in", "Chitra Credit", "credit", None),
            ]:
                await c.execute(
                    """
                    INSERT INTO users (role, email, phone, full_name, password_hash, staff_role)
                    VALUES ('staff', $1, $2, $3, $4, $5)
                    """,
                    email, phone, name, hash_password(PASSWORD), role,
                )
        async with httpx.AsyncClient(transport=httpx.ASGITransport(app=app), base_url="http://test") as c:
            yield c
    finally:
        await db.disconnect()


async def otp_login(client, capsys, phone, role, name=None):
    r = await client.post("/api/auth/otp/request", json={"phone": phone, "role": role})
    assert r.status_code == 200, r.text
    code = re.findall(r"\[OTP\] \S+: (\d{6})", capsys.readouterr().out)[-1]
    r = await client.post(
        "/api/auth/otp/verify", json={"phone": phone, "role": role, "code": code, "full_name": name}
    )
    assert r.status_code == 200, r.text
    return r.json()


async def staff_login(client, identifier):
    r = await client.post("/api/auth/staff/login", json={"identifier": identifier, "password": PASSWORD})
    assert r.status_code == 200, r.text
    return r.json()


def bearer(tokens):
    return {"Authorization": f"Bearer {tokens['access_token']}"}


async def upload(client, who, doc_type, content=TINY_PDF, name="doc.pdf"):
    r = await client.post(
        "/api/customer/documents", headers=bearer(who),
        data={"doc_type": doc_type}, files={"file": (name, content, "application/octet-stream")},
    )
    assert r.status_code == 201, r.text
    return r.json()


async def onboard_agent(client, capsys, agent):
    r = await client.post("/api/agent/kyc/aadhaar/otp", headers=bearer(agent),
                          json={"aadhaar_or_vid": TEST_AADHAAR, "consent": True})
    assert r.status_code == 200, r.text
    session_id = r.json()["session_id"]
    otp = re.findall(r"\[AADHAAR-OTP\] \S+: (\d{6})", capsys.readouterr().out)[-1]
    r = await client.post("/api/agent/kyc/aadhaar/verify", headers=bearer(agent),
                          json={"session_id": session_id, "otp": otp})
    assert r.status_code == 200, r.text
    assert r.json()["aadhaar_last4"] == TEST_AADHAAR[-4:]

    async def submit(payload):
        return await client.post(
            "/api/agent/onboarding", headers=bearer(agent),
            data={"data": json.dumps(payload)},
            files={"selfie": ("selfie.jpg", TINY_JPEG, "image/jpeg")},
        )

    # Field errors come back naming their field, with a readable message.
    r = await submit(onboarding_payload(session_id, pan="", bank_name=None))
    assert r.status_code == 422
    assert {tuple(e["loc"][2:]): e["msg"] for e in r.json()["detail"]} == {
        ("pan",): "Enter a valid PAN, e.g. ABCDE1234F",
        ("bank_name",): "Select your bank",
    }
    r = await submit(onboarding_payload(session_id, gst_registered=True))
    assert [e["loc"] for e in r.json()["detail"]] == [["body", "data", "gstin"]]

    r = await submit(onboarding_payload(session_id))
    assert r.status_code == 201, r.text
    code = r.json()["connector_code"]
    assert re.fullmatch(r"CONN-\d{6}", code)
    assert (await submit(onboarding_payload(session_id))).status_code == 409
    return code


async def test_customer_journey(client, capsys):
    customer = await otp_login(client, capsys, "9000000010", "customer", "Rahul Sharma")
    h = bearer(customer)

    r = await client.put("/api/customer/profile", headers=h, json={
        "email": "Rahul@Example.com", "city": "Jaipur", "applicant_type": "business",
        "business_name": "Sharma Traders", "business_type": "proprietorship", "industry": "Retail",
        "year_established": 2019, "annual_turnover": 1_00_00_000,
    })
    assert r.status_code == 200, r.text
    assert r.json()["email"] == "rahul@example.com" and r.json()["full_name"] == "Rahul Sharma"

    # A funding requirement needs an amount.
    r = await client.post("/api/customer/cases", headers=h, json={"requirement": "working_capital"})
    assert r.status_code == 422
    r = await client.post("/api/customer/cases", headers=h, json={
        "requirement": "working_capital", "amount": 25_00_000, "purpose": "business_expansion",
    })
    assert r.status_code == 201, r.text
    case = r.json()
    assert case["case_number"].startswith("AG-")
    assert [s["state"] for s in case["progress"]["steps"]][:2] == ["done", "current"]

    before = (await client.get("/api/customer/readiness", headers=h)).json()
    checklist = (await client.get("/api/customer/documents", headers=h)).json()
    assert [i["doc_type"] for i in checklist] == ["pan", "aadhaar", "bank_statement", "gst", "itr", "financial_statements"]
    assert all(i["document"] is None for i in checklist)

    # Only real PDFs / images are accepted.
    r = await client.post("/api/customer/documents", headers=h, data={"doc_type": "pan"},
                          files={"file": ("x.exe", b"MZ\x90\x00", "application/pdf")})
    assert r.status_code == 422
    doc = await upload(client, customer, "bank_statement", name='../../evil"name.pdf')
    assert doc["mime_type"] == "application/pdf" and "/" not in doc["filename"] and '"' not in doc["filename"]
    await upload(client, customer, "pan", TINY_JPEG, "pan.jpg")

    after = (await client.get("/api/customer/readiness", headers=h)).json()
    assert after["score"] > before["score"]
    assert "upload_bank_statement" not in after["tips"]

    verification = (await client.get("/api/customer/verification", headers=h)).json()
    statuses = {c["key"]: c["status"] for c in verification["categories"]}
    assert statuses == {"identity": "pending", "business": "pending", "banking": "under_review", "address": "pending"}

    dash = (await client.get("/api/customer/dashboard", headers=h)).json()
    assert dash["latest_case"]["id"] == case["id"]
    assert {a["text_key"] for a in dash["activity"]} >= {"case_created", "document_uploaded"}

    # CIBIL soft pull (sandbox): consent is required, and a repeat for the same PAN is reused.
    assert (await client.get("/api/customer/credit-score", headers=h)).json() is None
    pull = {"pan": "abcde 1234f", "full_name": "Rahul  Sharma", "gender": "male", "consent": False}
    r = await client.post("/api/customer/credit-score", headers=h, json=pull)
    assert r.status_code == 422
    r = await client.post("/api/customer/credit-score", headers=h, json={**pull, "consent": True})
    assert r.status_code == 200, r.text
    score = r.json()
    assert 600 <= score["score"] <= 850 and score["pan_last4"] == "234F" and score["name"] == "Rahul Sharma"
    again = await client.post("/api/customer/credit-score", headers=h, json={**pull, "consent": True})
    assert again.json()["fetched_at"] == score["fetched_at"]
    # Corrected details make a new pull, which becomes the latest.
    fixed = await client.post("/api/customer/credit-score", headers=h,
                              json={**pull, "consent": True, "full_name": "Rahul K Sharma"})
    assert fixed.status_code == 200 and fixed.json()["fetched_at"] != score["fetched_at"]
    assert (await client.get("/api/customer/credit-score", headers=h)).json()["name"] == "Rahul K Sharma"
    assert (await client.get("/api/customer/credit-score", headers=h)).json()["score"] == score["score"]
    async with db.pool.acquire() as c:
        assert await c.fetchval("SELECT count(*) FROM credit_score_pulls") == 2
        assert "ABCDE1234F" not in await c.fetchval("SELECT pan_enc FROM credit_score_pulls")

    # Average bank balance via Account Aggregator (sandbox approves at once).
    assert (await client.get("/api/customer/bank/abb", headers=h)).json() is None
    r = await client.post("/api/customer/bank/aa/consents", headers=h)
    assert r.status_code == 201, r.text
    consent = r.json()
    assert consent["status"] == "pending" and consent["url"] is None
    r = await client.post(f"/api/customer/bank/aa/consents/{consent['id']}/refresh", headers=h)
    assert r.status_code == 200, r.text
    done = r.json()
    assert done["status"] == "completed" and done["check"]["source"] == "account_aggregator"
    assert done["check"]["abb"] > 0 and len(done["check"]["monthly"]) == 6
    again = (await client.post(f"/api/customer/bank/aa/consents/{consent['id']}/refresh", headers=h)).json()
    assert again["check"] == done["check"]
    assert (await client.get("/api/customer/bank/abb", headers=h)).json() == done["check"]

    # Switching to a statement after an AA check: the newest check is the one shown.
    r = await client.post("/api/customer/bank/statement", headers=h,
                          files={"file": ("s.jpg", TINY_JPEG, "image/jpeg")})
    assert r.status_code == 422
    r = await client.post("/api/customer/bank/statement", headers=h,
                          files={"file": ("statement.pdf", TINY_PDF, "application/pdf")})
    assert r.status_code == 201, r.text
    assert r.json()["source"] == "bank_statement" and r.json()["status"] == "completed"
    assert (await client.get("/api/customer/bank/abb", headers=h)).json()["source"] == "bank_statement"

    # Another customer cannot see this case or document.
    other = await otp_login(client, capsys, "9000000011", "customer", "Other")
    assert (await client.get(f"/api/customer/cases/{case['id']}", headers=bearer(other))).status_code == 404
    assert (await client.get(f"/api/customer/documents/{doc['id']}/file", headers=bearer(other))).status_code == 404


async def test_team_pipeline(client, capsys):
    customer = await otp_login(client, capsys, "9000000020", "customer", "Priya")
    await client.put("/api/customer/profile", headers=bearer(customer), json={"applicant_type": "individual"})
    case = (await client.post("/api/customer/cases", headers=bearer(customer),
                              json={"requirement": "personal_loan", "amount": 5_00_000})).json()

    admin = await staff_login(client, "9811111111")  # mobile number works as well as email
    assert admin["user"]["staff_role"] == "management"
    credit = await staff_login(client, "CREDIT@agcc.in")
    ha, hc = bearer(admin), bearer(credit)

    dash = (await client.get("/api/team/dashboard", headers=ha)).json()
    assert dash["new_leads"] == 1 and dash["on_track"] == 0 and dash["due_today"] == 1
    inbox = (await client.get("/api/team/cases", headers=ha, params={"lead_status": "new"})).json()
    assert [c["id"] for c in inbox] == [case["id"]]
    assert len((await client.get("/api/team/cases", headers=ha, params={"bucket": "new_leads"})).json()) == 1
    assert (await client.get("/api/team/cases", headers=ha, params={"bucket": "disbursed"})).json() == []
    assert (await client.get("/api/team/cases", headers=ha, params={"search": "Priya"})).json()[0]["id"] == case["id"]
    url = f"/api/team/cases/{case['id']}"

    # Roles: credit cannot qualify leads or screen cases.
    assert (await client.post(f"{url}/lead-status", headers=hc, json={"lead_status": "qualified"})).status_code == 403
    assert (await client.post(f"{url}/stage", headers=hc, json={"to": "screened"})).status_code == 403
    detail = (await client.get(url, headers=hc)).json()
    assert detail["permissions"]["assessment"] and not detail["permissions"]["lead"]

    r = await client.post(f"{url}/lead-status", headers=ha, json={"lead_status": "qualified"})
    assert r.json()["lead_status"] == "qualified"
    r = await client.post(f"{url}/assign", headers=hc, json={"user_id": credit["user"]["id"]})
    assert r.status_code == 200 and r.json()["assigned_name"] == "Chitra Credit"

    # Stages only move forward one at a time.
    assert (await client.post(f"{url}/stage", headers=ha, json={"to": "assessment"})).status_code == 409
    for to in ["screened", "documents", "assessment"]:
        r = await client.post(f"{url}/stage", headers=ha, json={"to": to})
        assert r.status_code == 200, r.text

    r = await client.put(f"{url}/assessment", headers=hc, json={
        "monthly_revenue": 80_000, "avg_bank_balance": 40_000, "existing_emis": 5_000,
        "risk_flags": ["recent_enquiries"], "credit_remarks": "Stable salary credits", "advance": True,
    })
    assert r.status_code == 200, r.text
    assert r.json()["stage"] == "verification" and r.json()["risk_flags"] == ["recent_enquiries"]

    # Verification cannot complete until every required document is verified.
    r = await client.post(f"{url}/verification", headers=ha, json={"remarks": "", "complete": True})
    assert r.status_code == 409
    for t in ["pan", "aadhaar", "bank_statement", "itr", "address_proof"]:
        doc = await upload(client, customer, t)
        r = await client.post(f"/api/team/documents/{doc['id']}/review", headers=ha, json={"status": "verified"})
        assert r.status_code == 200, r.text
    r = await client.post(f"/api/team/documents/{doc['id']}/review", headers=ha, json={"status": "rejected"})
    assert r.status_code == 422  # a rejection needs a reason
    r = await client.post(f"{url}/verification", headers=ha, json={"remarks": "All good", "complete": True})
    assert r.status_code == 200 and r.json()["verified_at"]

    r = await client.post(f"{url}/stage", headers=ha, json={"to": "lender_submission"})
    assert r.status_code == 422  # lender name required
    r = await client.post(f"{url}/stage", headers=ha, json={"to": "lender_submission", "lender_name": "HDFC Bank"})
    assert r.json()["lender_name"] == "HDFC Bank"
    for to in ["follow_up", "decision"]:
        assert (await client.post(f"{url}/stage", headers=ha, json={"to": to})).status_code == 200
    assert (await client.post(f"{url}/stage", headers=ha, json={"to": "disbursed"})).status_code == 409
    r = await client.post(f"{url}/decision", headers=ha, json={"decision": "approved", "sanctioned_amount": 4_50_000})
    assert r.status_code == 200, r.text
    r = await client.post(f"{url}/stage", headers=ha, json={"to": "disbursed"})
    assert r.json()["stage"] == "disbursed" and r.json()["next_stages"] == []

    mine = (await client.get(f"/api/customer/cases/{case['id']}", headers=bearer(customer))).json()
    assert all(s["state"] == "done" for s in mine["progress"]["steps"])
    assert mine["progress"]["percent"] == 100 and mine["sanctioned_amount"] == 4_50_000
    kinds = [e["kind"] for e in (await client.get(url, headers=ha)).json()["events"]]
    assert kinds.count("stage") == 9 and "assessment" in kinds and "document" in kinds


async def test_rejection_stops_tracker(client, capsys):
    customer = await otp_login(client, capsys, "9000000030", "customer", "Amit")
    case = (await client.post("/api/customer/cases", headers=bearer(customer),
                              json={"requirement": "credit_assessment"})).json()
    admin = bearer(await staff_login(client, "admin@agcc.in"))
    url = f"/api/team/cases/{case['id']}"
    await client.post(f"{url}/stage", headers=admin, json={"to": "screened"})
    assert (await client.post(f"{url}/stage", headers=admin, json={"to": "rejected"})).status_code == 422
    r = await client.post(f"{url}/stage", headers=admin, json={"to": "rejected", "note": "Out of serviceable area"})
    assert r.json()["closed_from_stage"] == "screened"
    progress = (await client.get(f"/api/customer/cases/{case['id']}", headers=bearer(customer))).json()["progress"]
    assert progress["closed"] == "rejected" and progress["eta_days"] is None
    assert [s["state"] for s in progress["steps"]] == ["done"] + ["stopped"] * 6


async def test_lead_checks_need_customer_consent(client, capsys):
    admin = bearer(await staff_login(client, "admin@agcc.in"))
    r = await client.post("/api/team/leads", headers=admin, json={
        "customer_phone": "9000000040", "customer_name": "Meera Iyer", "requirement": "personal_loan",
        "amount": 5_00_000, "purpose": "other",
    })
    assert r.status_code == 201, r.text
    case_id = r.json()["id"]
    url = f"/api/team/cases/{case_id}/checks"
    first = (await client.get(url, headers=admin)).json()
    assert first == {"customer_name": "Meera Iyer", "masked_phone": "+91 ••••••0040",
                     "credit_score": None, "bank_check": None}

    def sent_otp():
        return re.findall(r"\[CONSENT-OTP\] \+919000000040: (\d{6}) is your OTP", capsys.readouterr().out)[-1]

    # CIBIL: OTP to the customer; a wrong code fails, the right one works once.
    r = await client.post(f"{url}/consent-otp", headers=admin, json={"purpose": "credit_score"})
    request_id, otp = r.json()["consent_request_id"], sent_otp()
    pull = {"pan": "PQRSM5678K", "full_name": "Meera Iyer", "gender": "female", "consent_request_id": request_id}
    wrong = "000000" if otp != "000000" else "111111"
    assert (await client.post(f"{url}/credit-score", headers=admin, json={**pull, "otp": wrong})).status_code == 400
    r = await client.post(f"{url}/credit-score", headers=admin, json={**pull, "otp": otp})
    assert r.status_code == 200, r.text
    assert (await client.post(f"{url}/credit-score", headers=admin, json={**pull, "otp": otp})).status_code == 400
    # An OTP for one purpose cannot authorise another.
    r = await client.post(f"{url}/statement", headers=admin,
                          data={"consent_request_id": request_id, "otp": otp},
                          files={"file": ("s.pdf", TINY_PDF, "application/pdf")})
    assert r.status_code == 400

    # Bank statement with its own OTP.
    r = await client.post(f"{url}/consent-otp", headers=admin, json={"purpose": "bank_statement"})
    r = await client.post(f"{url}/statement", headers=admin,
                          data={"consent_request_id": r.json()["consent_request_id"], "otp": sent_otp()},
                          files={"file": ("s.pdf", TINY_PDF, "application/pdf")})
    assert r.status_code == 201, r.text

    # Account Aggregator: the approval link goes to the customer, not to the team member.
    r = await client.post(f"{url}/aa-consents", headers=admin)
    assert r.status_code == 201, r.text
    assert r.json()["url"] is None and r.json()["sent_to"] == "+91 ••••••0040"
    done = (await client.post(f"{url}/aa-consents/{r.json()['id']}/refresh", headers=admin)).json()
    assert done["status"] == "completed"

    checks = (await client.get(url, headers=admin)).json()
    assert checks["credit_score"]["pan_last4"] == "678K" and checks["bank_check"]["source"] == "account_aggregator"
    detail = (await client.get(f"/api/team/cases/{case_id}", headers=admin)).json()
    assert detail["credit_score"]["pan_last4"] == "678K" and detail["permissions"]["checks"] is True
    # The customer sees the same results in their app.
    customer = bearer(await otp_login(client, capsys, "9000000040", "customer"))
    assert (await client.get("/api/customer/credit-score", headers=customer)).json()["pan_last4"] == "678K"
    async with db.pool.acquire() as c:
        who = await c.fetchval("SELECT requested_by FROM credit_score_pulls")
        assert who == await c.fetchval("SELECT id FROM users WHERE email = 'admin@agcc.in'")


async def test_agent_onboarding_and_leads(client, capsys):
    agent = await otp_login(client, capsys, "9000000001", "agent")
    assert agent["user"]["status"] == "pending"
    lead = {"customer_phone": "9000000002", "customer_name": "Asha", "requirement": "term_loan",
            "amount": 10_00_000, "purpose": "machinery", "city": "Pune"}
    assert (await client.post("/api/agent/leads", json=lead, headers=bearer(agent))).status_code == 403

    admin = bearer(await staff_login(client, "admin@agcc.in"))
    approve = f"/api/team/agents/{agent['user']['id']}/status"
    # Staff cannot approve before the empanelment form is in.
    assert (await client.post(approve, json={"status": "active"}, headers=admin)).status_code == 409
    code = await onboard_agent(client, capsys, agent)
    profile = (await client.get(f"/api/team/agents/{agent['user']['id']}/profile", headers=admin)).json()
    assert profile["connector_code"] == code and profile["pan"] == "ABCDE1234F"
    assert profile["bank_account_masked"] == "XXXXXX9012"
    assert (await client.get("/api/team/dashboard", headers=admin)).json()["pending_agents"] == 1
    credit = bearer(await staff_login(client, "credit@agcc.in"))
    assert (await client.post(approve, json={"status": "active"}, headers=credit)).status_code == 403
    assert (await client.post(approve, json={"status": "active"}, headers=admin)).json()["status"] == "active"

    r = await client.post("/api/agent/leads", json=lead, headers=bearer(agent))
    assert r.status_code == 201, r.text
    case_id = r.json()["id"]
    inbox = (await client.get("/api/team/cases", headers=admin)).json()
    assert inbox[0]["agent_name"] == "Anant Kumar Gupta" and inbox[0]["city"] == "Pune"

    # The agent can run a CIBIL check for their own lead, only with the customer's OTP.
    checks = f"/api/agent/leads/{case_id}/checks"
    r = await client.post(f"{checks}/consent-otp", headers=bearer(agent), json={"purpose": "credit_score"})
    assert r.status_code == 200, r.text
    otp = re.findall(r"\[CONSENT-OTP\] \+919000000002: (\d{6}) is your OTP", capsys.readouterr().out)[-1]
    r = await client.post(f"{checks}/credit-score", headers=bearer(agent), json={
        "pan": "ABCDE1234F", "full_name": "Asha", "gender": "female",
        "consent_request_id": r.json()["consent_request_id"], "otp": otp,
    })
    assert r.status_code == 200, r.text
    assert r.json()["score"] is not None

    # The customer signs in with the number the agent used and sees the same case.
    customer = await otp_login(client, capsys, "9000000002", "customer")
    mine = (await client.get("/api/customer/cases", headers=bearer(customer))).json()
    assert [c["id"] for c in mine] == [case_id]
    # Customers cannot reach team endpoints.
    assert (await client.get("/api/team/cases", headers=bearer(customer))).status_code == 403


async def test_wrong_otp_and_refresh_rotation(client, capsys):
    await client.post("/api/auth/otp/request", json={"phone": "9000000003", "role": "customer"})
    code = re.findall(r"\[OTP\] \S+: (\d{6})", capsys.readouterr().out)[-1]
    wrong = "000000" if code != "000000" else "111111"
    body = {"phone": "9000000003", "role": "customer"}
    assert (await client.post("/api/auth/otp/verify", json={**body, "code": wrong})).status_code == 400
    tokens = (await client.post("/api/auth/otp/verify", json={**body, "code": code})).json()

    r = await client.post("/api/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert r.status_code == 200
    r = await client.post("/api/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert r.status_code == 401


async def test_configuration_master_data(client, capsys):
    admin = await staff_login(client, "admin@agcc.in")
    ha = bearer(admin)
    credit = await staff_login(client, "credit@agcc.in")

    # Non-admin (non-management) staff cannot reach configuration.
    assert (await client.get("/api/admin/business-types", headers=bearer(credit))).status_code == 403

    # The migration seeds four business types.
    seeded = (await client.get("/api/admin/business-types", headers=ha)).json()
    assert {t["name"] for t in seeded} >= {"Proprietorship", "Partnership", "Private Limited", "LLP"}
    assert all(t["activity_count"] == 0 for t in seeded)

    # Create a new type; duplicate names (case-insensitive) are rejected.
    trust = (await client.post("/api/admin/business-types", headers=ha, json={"name": "Trust"})).json()
    assert (await client.post("/api/admin/business-types", headers=ha, json={"name": "trust"})).status_code == 409

    # Activities belong to a type; duplicates within a type and bad parents are rejected.
    a1 = await client.post("/api/admin/business-activities", headers=ha,
                           json={"business_type_id": trust["id"], "name": "Education"})
    assert a1.status_code == 201 and a1.json()["business_type_name"] == "Trust"
    assert (await client.post("/api/admin/business-activities", headers=ha,
            json={"business_type_id": trust["id"], "name": "education"})).status_code == 409
    assert (await client.post("/api/admin/business-activities", headers=ha,
            json={"business_type_id": "00000000-0000-0000-0000-000000000000", "name": "X"})).status_code == 422

    # Filter activities by type; the parent's activity_count reflects the new activity.
    acts = (await client.get("/api/admin/business-activities", headers=ha,
            params={"business_type_id": trust["id"]})).json()
    assert [a["name"] for a in acts] == ["Education"]
    hit = (await client.get("/api/admin/business-types", headers=ha, params={"search": "trust"})).json()
    assert hit[0]["activity_count"] == 1

    # Deactivating a type removes it from the public lookup.
    assert (await client.put(f"/api/admin/business-types/{trust['id']}", headers=ha,
            json={"is_active": False})).status_code == 200

    # The lookup is available to any authenticated user and returns only active types.
    customer = await otp_login(client, capsys, "9000000030", "customer", "Lookup User")
    names = {t["name"] for t in (await client.get("/api/lookups/business-types", headers=bearer(customer))).json()}
    assert "Proprietorship" in names and "Trust" not in names
    # ...but not to anonymous callers.
    assert (await client.get("/api/lookups/business-types")).status_code == 401


async def test_secured_product_fields(client, capsys):
    customer = await otp_login(client, capsys, "9000000031", "customer", "Sec User")
    h = bearer(customer)
    await client.put("/api/customer/profile", headers=h, json={
        "applicant_type": "business", "business_type": "Proprietorship",
        "business_vintage": "5 years", "annual_turnover": 5000000,
    })
    prof = (await client.get("/api/customer/profile", headers=h)).json()
    assert prof["business_type"] == "Proprietorship"
    assert prof["business_vintage"] == "5 years"
    assert prof["annual_turnover"] == 5000000

    # A secured case records its collateral type; an unknown collateral is rejected.
    r = await client.post("/api/customer/cases", headers=h, json={
        "requirement": "secured_business_loan", "amount": 2500000,
        "purpose": "working_capital", "collateral_type": "residential_property",
    })
    assert r.status_code == 201
    assert (await client.post("/api/customer/cases", headers=h, json={
        "requirement": "secured_business_loan", "amount": 100000,
        "purpose": "working_capital", "collateral_type": "gold",
    })).status_code == 422

    # A staff lead carries the business details onto the customer's profile.
    admin = await staff_login(client, "admin@agcc.in")
    lead = await client.post("/api/team/leads", headers=bearer(admin), json={
        "customer_name": "Lead Cust", "customer_phone": "9000000032",
        "requirement": "secured_business_loan", "amount": 3000000,
        "purpose": "business_expansion", "collateral_type": "commercial_property",
        "business_type": "Partnership", "business_vintage": "2 years", "annual_turnover": 1200000,
    })
    assert lead.status_code == 201
    cust = await otp_login(client, capsys, "9000000032", "customer")
    lead_prof = (await client.get("/api/customer/profile", headers=bearer(cust))).json()
    assert lead_prof["business_type"] == "Partnership"
    assert lead_prof["business_vintage"] == "2 years"
    assert lead_prof["annual_turnover"] == 1200000


async def test_config_options_and_lap(client, capsys):
    admin = await staff_login(client, "admin@agcc.in")
    ha = bearer(admin)
    credit = await staff_login(client, "credit@agcc.in")

    # Only admin staff reach the dropdown-list management.
    assert (await client.get("/api/admin/config-options", headers=bearer(credit),
            params={"category": "loan_purpose"})).status_code == 403

    cats = {c["key"] for c in (await client.get("/api/admin/config-categories", headers=ha)).json()}
    assert {"property_ownership_type", "loan_purpose", "employment_type", "business_constitution",
            "loan_tenure", "property_location"} <= cats

    # Seeded options exist and are ordered by sort_order.
    purposes = (await client.get("/api/admin/config-options", headers=ha,
                params={"category": "loan_purpose"})).json()
    assert [p["name"] for p in purposes][:2] == ["Business Expansion", "Working Capital"]
    assert len(purposes) == 10

    # Create / duplicate / unknown-category rules.
    assert (await client.post("/api/admin/config-options", headers=ha,
            json={"category": "loan_purpose", "name": "Franchise Setup", "sort_order": 11})).status_code == 201
    assert (await client.post("/api/admin/config-options", headers=ha,
            json={"category": "loan_purpose", "name": "franchise setup"})).status_code == 409
    assert (await client.post("/api/admin/config-options", headers=ha,
            json={"category": "not_a_list", "name": "X"})).status_code == 422

    # Deactivating an option removes it from the public lookup.
    tenures = (await client.get("/api/admin/config-options", headers=ha,
               params={"category": "loan_tenure"})).json()
    first = tenures[0]
    assert (await client.put(f"/api/admin/config-options/{first['id']}", headers=ha,
            json={"is_active": False})).status_code == 200

    # Lookup (any authenticated user) returns active options only.
    customer = await otp_login(client, capsys, "9000000040", "customer", "LAP User")
    hc = bearer(customer)
    emp = {o["name"] for o in (await client.get("/api/lookups/config-options", headers=hc,
           params={"category": "employment_type"})).json()}
    assert emp == {"Salaried", "Self-Employed", "Business Owner"}
    tenure_names = {o["name"] for o in (await client.get("/api/lookups/config-options", headers=hc,
                    params={"category": "loan_tenure"})).json()}
    assert first["name"] not in tenure_names
    assert (await client.get("/api/lookups/config-options", params={"category": "loan_tenure"})).status_code == 401

    # A LAP case stores its configurable selections, the "Other Property" collateral and amount.
    r = await client.post("/api/customer/cases", headers=hc, json={
        "requirement": "loan_against_property", "amount": 7500000,
        "collateral_type": "other_property",
        "details": {
            "property_location": "Pune", "property_ownership_type": "Jointly Owned",
            "estimated_property_value": 20000000, "loan_tenure": "5 - 10 years",
            "loan_purpose": "Business Expansion", "employment_type": "Self-Employed",
            "business_constitution": "Proprietorship",
        },
    })
    assert r.status_code == 201


async def test_home_loan_options(client, capsys):
    admin = await staff_login(client, "admin@agcc.in")
    ha = bearer(admin)

    cats = {c["key"] for c in (await client.get("/api/admin/config-categories", headers=ha)).json()}
    assert {"home_property_type", "salaried_category", "self_employed_category",
            "professional_occupation", "non_professional_occupation"} <= cats

    # Ownership type is reused and now also carries the Home Loan "Builder / Developer-Owned".
    owners = [o["name"] for o in (await client.get("/api/admin/config-options", headers=ha,
              params={"category": "property_ownership_type"})).json()]
    assert "Builder / Developer-Owned" in owners
    assert "Jointly Owned" in owners  # still the same single shared list

    hpt = [o["name"] for o in (await client.get("/api/admin/config-options", headers=ha,
           params={"category": "home_property_type"})).json()]
    assert hpt[0] == "Flat / Apartment" and len(hpt) == 7

    # A Home Loan case stores the dependent applicant selections in details.
    customer = await otp_login(client, capsys, "9000000050", "customer", "HL User")
    hc = bearer(customer)
    occ = {o["name"] for o in (await client.get("/api/lookups/config-options", headers=hc,
           params={"category": "professional_occupation"})).json()}
    assert "Doctor" in occ
    r = await client.post("/api/customer/cases", headers=hc, json={
        "requirement": "home_loan", "amount": 5000000,
        "details": {
            "loan_purpose": "home_purchase", "property_type": "Flat / Apartment",
            "property_location": "Mumbai", "property_ownership_type": "Self-Owned",
            "estimated_property_value": 8000000, "loan_tenure": "15 - 20 years",
            "employment_type": "Self-Employed", "self_employed_category": "Professional",
            "occupation": "Doctor",
        },
    })
    assert r.status_code == 201


async def test_used_car_refinance_and_coapplicant(client, capsys):
    admin = await staff_login(client, "admin@agcc.in")
    ha = bearer(admin)

    cats = {c["key"] for c in (await client.get("/api/admin/config-categories", headers=ha)).json()}
    assert {"vehicle_brand", "owner_type", "coapplicant_relationship"} <= cats
    # The retired lists are gone.
    assert not ({"vehicle_type", "vehicle_age", "current_lender"} & cats)

    brands = [o["name"] for o in (await client.get("/api/admin/config-options", headers=ha,
              params={"category": "vehicle_brand"})).json()]
    assert "Maruti Suzuki" in brands

    customer = await otp_login(client, capsys, "9000000060", "customer", "UCR User")
    hc = bearer(customer)
    owners = {o["name"] for o in (await client.get("/api/lookups/config-options", headers=hc,
              params={"category": "owner_type"})).json()}
    assert "First Owner" in owners

    # A refinance case with amount, vehicle, applicant and optional co-applicant details.
    r = await client.post("/api/customer/cases", headers=hc, json={
        "requirement": "used_car_refinance", "amount": 600000,
        "details": {
            "vehicle_brand": "Hyundai", "vehicle_model": "Creta", "model_year": "2019",
            "registration_number": "MH12AB1234", "owner_type": "First Owner",
            "on_road_value": 850000, "loan_tenure": "3 - 5 years",
            "employment_type": "Salaried",
            "applicant_name": "Rohit Mehta", "applicant_mobile": "9876500000",
            "applicant_email": "rohit@example.com",
            "coapplicant_name": "Asha Verma", "coapplicant_relationship": "Spouse",
            "coapplicant_mobile": "9876543210",
        },
    })
    assert r.status_code == 201


async def test_product_rates(client, capsys):
    admin = await staff_login(client, "admin@agcc.in")
    ha = bearer(admin)
    credit = await staff_login(client, "credit@agcc.in")

    # Only admin staff can manage rates.
    assert (await client.get("/api/admin/product-rates", headers=bearer(credit))).status_code == 403

    rates = {r["requirement"]: r["annual_rate_pct"]
             for r in (await client.get("/api/admin/product-rates", headers=ha)).json()}
    assert rates["home_loan"] == 8.5 and rates["used_car_refinance"] == 11.0

    # Update a rate; unknown products 404.
    r = await client.put("/api/admin/product-rates/home_loan", headers=ha, json={"annual_rate_pct": 7.75})
    assert r.status_code == 200 and r.json()["annual_rate_pct"] == 7.75
    assert (await client.put("/api/admin/product-rates/not_a_product", headers=ha,
            json={"annual_rate_pct": 9})).status_code == 404
    assert (await client.put("/api/admin/product-rates/home_loan", headers=ha,
            json={"annual_rate_pct": 150})).status_code == 422

    # The lookup (any authenticated user) reflects the update.
    customer = await otp_login(client, capsys, "9000000070", "customer", "Rate User")
    looked = {r["requirement"]: r["annual_rate_pct"]
              for r in (await client.get("/api/lookups/product-rates", headers=bearer(customer))).json()}
    assert looked["home_loan"] == 7.75


WEB = {"X-AGCC-Web": "1"}


async def test_staff_web_session(client, capsys):
    # The web header is required, so a cross-site form post cannot sign in or refresh.
    r = await client.post("/api/web/auth/login", json={"identifier": "admin@agcc.in", "password": PASSWORD})
    assert r.status_code == 403

    r = await client.post("/api/web/auth/login", headers=WEB,
                          json={"identifier": "ADMIN@agcc.in", "password": PASSWORD})
    assert r.status_code == 200, r.text
    body = r.json()
    assert "refresh_token" not in body and body["user"]["staff_role"] == "management"
    cookie = r.headers["set-cookie"].lower()
    assert "httponly" in cookie and "samesite=strict" in cookie and "path=/api/web/auth" in cookie
    assert (await client.get("/api/team/dashboard", headers=bearer(body))).status_code == 200

    # Refresh rotates the cookie; the old one stops working. (The test client is plain http, so
    # it would hold back the Secure cookie as a browser does; send it explicitly.)
    def rt(response):
        return re.search(r"agcc_staff_rt=([^;]+)", response.headers["set-cookie"]).group(1)

    def with_rt(token):
        return {**WEB, "Cookie": f"agcc_staff_rt={token}"}

    client.cookies.clear()
    first = rt(r)
    r = await client.post("/api/web/auth/refresh", headers=with_rt(first))
    assert r.status_code == 200, r.text
    second = rt(r)
    assert second != first
    r = await client.post("/api/web/auth/refresh", headers=with_rt(first))
    assert r.status_code == 401 and 'agcc_staff_rt=""' in r.headers["set-cookie"]

    # Logout revokes it.
    assert (await client.post("/api/web/auth/logout", headers=with_rt(second))).status_code == 204
    assert (await client.post("/api/web/auth/refresh", headers=with_rt(second))).status_code == 401
    assert (await client.post("/api/web/auth/refresh", headers=WEB)).status_code == 401

    # Customers and agents cannot use the web session, even with a valid refresh token.
    customer = await otp_login(client, capsys, "9000000080", "customer", "Web Customer")
    r = await client.post("/api/web/auth/refresh", headers=with_rt(customer["refresh_token"]))
    assert r.status_code == 403


async def test_staff_login_throttle(client):
    for _ in range(5):
        r = await client.post("/api/auth/staff/login", json={"identifier": "credit@agcc.in", "password": "wrong"})
        assert r.status_code == 401
    # Locked now, even with the right password, and on the web sign-in too.
    r = await client.post("/api/auth/staff/login", json={"identifier": "credit@agcc.in", "password": PASSWORD})
    assert r.status_code == 429
    r = await client.post("/api/web/auth/login", headers=WEB,
                          json={"identifier": "Credit@agcc.in", "password": PASSWORD})
    assert r.status_code == 429
    # Other accounts are unaffected, and unknown accounts lock the same way.
    await staff_login(client, "admin@agcc.in")
    for _ in range(5):
        await client.post("/api/auth/staff/login", json={"identifier": "nobody@agcc.in", "password": "x"})
    r = await client.post("/api/auth/staff/login", json={"identifier": "nobody@agcc.in", "password": "x"})
    assert r.status_code == 429

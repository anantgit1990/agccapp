# AG Capital Connect (AGCC)

Finance app with three modules in one Flutter app, built on the same stack as the chat app. Every module starts with the language picker and uses the same navy and gold theme.

| Module | Sign in | Can do |
|---|---|---|
| Customer | Mobile + OTP | Pick a requirement, register, give business details and the amount needed, see a credit readiness score, upload documents, follow verification, track the application |
| Agent (connector) | Mobile + OTP → Aadhaar e-KYC → empanelment form | Once staff approve, refer customers. Leads go into the team's Lead Inbox |
| Staff (AG Team) | Work email or mobile + password | Dashboard, Lead Inbox, lead details, credit assessment, document verification, case operations, agent approvals |

- `backend/`: Python 3.12, FastAPI + Uvicorn, asyncpg (no ORM), Pydantic v2, PyJWT access tokens plus rotating refresh tokens, Argon2 passwords, OTP over Twilio (printed to the console in dev), plain SQL migrations.
- `client/`: Flutter (Android, iOS, Windows), Material 3, provider, http, flutter_secure_storage, camera, file_selector, url_launcher. Text lives in `lib/l10n/app_en.arb`.
- `staff-web/`: the staff module as a web app for desktop, tablet and phone browsers. React + TypeScript, Vite, TanStack Query, Tailwind CSS. Same backend and same text as the app. See `staff-web/README.md`.

## Running alongside the chat app on one server

| | Chat app | AGCC |
|---|---|---|
| Database / role | its own | `loan_app` / `loan_app` |
| Port | 8000 | **8001** |
| Env file | its own `.env` | `backend/.env`, with its own `JWT_SECRET` and `FIELD_ENCRYPTION_KEY` |
| Domain (Caddy) | e.g. `chat.example.com` | e.g. `loans.example.com` |

## Backend setup

From `backend\` (the virtual environment is `..\.venv`):

```powershell
..\.venv\Scripts\pip install -r requirements-dev.txt

# One-time: creates the loan_app role and databases with the password from .env, then the tables.
# Asks for the postgres superuser password. Safe to re-run; after a code update it also applies new migrations.
powershell -ExecutionPolicy Bypass -File scripts\setup_db.ps1

# Team accounts (prompts for a password). --role is one of:
#   sales, credit, verification, operations, collections, management (can do everything)
..\.venv\Scripts\python -m scripts.create_staff --email admin@agcc.in --name "Admin"
..\.venv\Scripts\python -m scripts.create_staff --email priya@agcc.in --name "Priya" --role credit --phone 9876543210

# Run the API (docs at http://localhost:8001/docs)
..\.venv\Scripts\uvicorn app.main:app --host 0.0.0.0 --port 8001 --reload
```

Later schema changes: `..\.venv\Scripts\python migrate.py`.

With `OTP_DEV_MODE=true` the OTPs are printed in the Uvicorn console. Set it to `false` and fill in the Twilio settings before going live.

Tests:

```powershell
..\.venv\Scripts\python -m pytest                     # unit tests
$env:TEST_DATABASE_URL = "postgresql://loan_app:<password>@localhost:5432/loan_app_test"
..\.venv\Scripts\python -m pytest                     # plus end-to-end flows (wipes loan_app_test)
```

## Client

From `client\`:

```powershell
flutter run -d windows                                                          # backend on localhost:8001
flutter run -d <android-device> --dart-define=API_BASE_URL=http://10.0.2.2:8001 # Android emulator
flutter build apk --release --dart-define=API_BASE_URL=https://loans.example.com `
  --dart-define=SUPPORT_PHONE="+91 98xxx xxxxx" --dart-define=SUPPORT_EMAIL=support@yourdomain.in
```

`SUPPORT_PHONE` and `SUPPORT_EMAIL` feed the customer's "Talk to us" sheet; they are placeholders until set. Android debug builds allow plain `http://`; release builds need `https://`.

## Staff web app

From `staff-web\` (Node 22.22+, backend on localhost:8001):

```powershell
npm install
npm run dev     # http://localhost:5173
npm test; npm run lint; npm run build
```

Staff sign in with the same email or mobile and password as in the app. In production the web app and the API are served from one origin by Caddy (`deploy/Caddyfile`). Details are in `staff-web/README.md`.

## Customer journey

Splash → module chooser → language → welcome (Get Started / Login) → **what are you looking for** → **create account** (step 1, OTP) → **business details** (business and company applicants only) → **finance requirement** (amount and purpose; service requirements ask for a description instead) → **CIBIL score** → **average bank balance** → **credit readiness** → **document checklist** → dashboard.

- **CIBIL score** (300–900) is a soft pull: a consented enquiry that does not affect the customer's score. The customer enters PAN, name as per PAN and gender, and gives consent. The registered mobile is sent with them. The provider is chosen with `BUREAU_PROVIDER` (`backend/app/bureau.py`): `sandbox` returns a stable sample score without calling anyone (a PAN whose digits end in 0 returns "no credit history"); `surepass` calls Surepass with `SUREPASS_API_TOKEN`. A pull for the same PAN within `CREDIT_SCORE_REUSE_DAYS` (30) is reused, and a customer can make at most `CREDIT_SCORE_DAILY_LIMIT` (3) new pulls a day. Only the score, the provider's reference and the encrypted PAN are stored, not the report. The customer can skip this step; the credit team sees the latest score on the credit assessment screen.
- **Average bank balance (ABB)** comes from real bank data for the last `BANK_DATA_MONTHS` (6) full months: the average of daily closing balances, summed across the accounts shared, with month-by-month ABB and money in. The customer either connects their bank through an **Account Aggregator** (`AA_PROVIDER`: `sandbox` approves at once with sample data; `setu` uses Setu's FIU API, where the customer approves on Setu's consent screen and the app polls until the data arrives), or **uploads a PDF statement** (`STATEMENT_ANALYSER`: `sandbox` returns sample figures; `manual` saves it for the credit team to work out). The statement is also saved as their bank statement document. Raw transactions are not stored, only the computed figures and masked account numbers (`backend/app/bank_data.py`). The credit team sees the ABB and its source on the credit assessment screen.
- **Checks by an agent or the team**: after submitting a lead, the agent or team member is taken to the CIBIL and bank balance checks for that customer. They can also open them later from the agent's lead card or the Credit tab of the lead details (team roles sales, operations, credit and management). The customer always consents on their own phone, never the agent: for CIBIL and a statement upload, an OTP is texted to the customer saying what it authorises and who asked, and the check runs only when they read it out (each OTP authorises one check of one kind); for the Account Aggregator, the approval link is texted to the customer and the agent never sees it. Results are stored against the customer, so the customer, the agent and the team see the same latest score and ABB, and `requested_by` records who started each check. In dev the texts are printed as `[CONSENT-OTP]` and `[AA-LINK]`.
- **Credit readiness score** (0–100) is indicative and is labelled as such. It combines banking, financials, compliance, documentation and business stability, all computed from what the customer entered and uploaded (`backend/app/cases.py`). It is not a bureau score.
- **Documents**: PDF, JPG or PNG, up to 10 MB, checked by file content, not by name. The checklist depends on the applicant type. The latest upload of each type counts.
- **Tracker**: the customer sees 7 simple steps derived from the team's 9 stages, with an estimated timeline taken from the stage SLAs.

## AG Team pipeline

Each case moves through **received → screened → documents → assessment → verification → lender submission → follow-up → decision → disbursed**, one stage at a time. It can be closed early as rejected or withdrawn, with a reason. Every change is recorded in `case_events` and shown on the case timeline.

Each stage has an SLA target, which drives "SLA breached / Due today / On track" on the dashboard. A team member's role decides what they can do; management can do everything:

| Action | Roles |
|---|---|
| Lead status, assign to others, screen, request documents | sales, operations |
| Credit assessment, move to verification | credit |
| Verify or reject documents, complete verification | verification |
| Lender submission, follow-up, disbursement | operations |
| Record decision | credit, operations |
| Approve or suspend agents | sales, operations |

Anyone can view cases and add notes, or take a case themselves with "Assign to me". Verification cannot be completed until every required document is verified.

## Agent (connector) empanelment

1. **Language**, then **mobile + OTP**.
2. **Aadhaar e-KYC**: 12-digit Aadhaar or 16-digit VID (checksum validated). Consent is required, then the Aadhaar OTP.
3. **Details form**: read-only Aadhaar details, with conditional address, entity name and GST fields. PAN, IFSC and GSTIN are validated, the bank is looked up from the IFSC, and there's a selfie and T&C consent.
4. **Connector Partner Code** (`CONN-xxxxxx`), then staff approval. Approved agents submit leads, which land in the Lead Inbox. The customer can sign in with the same number to track the case.

**Sensitive data**: the full Aadhaar/VID is never stored. PAN and bank account numbers are encrypted with `FIELD_ENCRYPTION_KEY`, so **back that key up separately**. **Sandbox e-KYC** (`KYC_PROVIDER=sandbox`) prints the Aadhaar OTP as `[AADHAAR-OTP]` and returns sample details; the test Aadhaar is `2345 6789 0124`.

## API overview

| Area | Endpoints |
|---|---|
| Auth | `POST /api/auth/otp/request`, `/otp/verify`, `/staff/login` (`identifier` = email or mobile), `/refresh`, `/logout`; `GET/PATCH /api/me` |
| Staff web sign-in | `POST /api/web/auth/login`, `/refresh`, `/logout`: refresh token in an httpOnly cookie, header `X-AGCC-Web: 1` required. Staff sign-in (app and web) is blocked for 15 minutes after 5 wrong passwords |
| Admin (management) | `GET/POST /api/admin/business-types`, `PUT …/{id}`; `GET/POST /api/admin/business-activities`, `PUT …/{id}`; `GET /api/admin/config-categories`; `GET/POST /api/admin/config-options`, `PUT …/{id}`; `GET /api/admin/product-rates`, `PUT …/{requirement}` |
| Customer | `GET/PUT /api/customer/profile`, `GET/POST /api/customer/cases`, `GET /api/customer/cases/{id}`, `GET/POST /api/customer/credit-score`, `GET /api/customer/bank/abb`, `POST /api/customer/bank/aa/consents`, `…/aa/consents/{id}/refresh`, `POST /api/customer/bank/statement`, `GET /api/customer/readiness`, `GET/POST /api/customer/documents`, `GET /api/customer/documents/{id}/file`, `GET /api/customer/verification`, `GET /api/customer/dashboard` |
| Agent | `GET/POST /api/agent/leads`, `GET /api/agent/leads/{id}`; lead checks (same under `/api/team/cases/{id}/checks`): `GET /api/agent/leads/{id}/checks`, `POST …/consent-otp`, `…/credit-score`, `…/aa-consents`, `…/aa-consents/{consent_id}/refresh`, `…/statement`; empanelment: `POST /api/agent/kyc/aadhaar/otp`, `/verify`, `GET /api/ifsc/{code}`, `GET/POST /api/agent/onboarding` |
| Team | `GET /api/team/dashboard`, `GET /api/team/cases` (`lead_status`, `stage`, `bucket`, `sla`, `mine`, `search`), `GET /api/team/cases/{id}`, `POST …/lead-status`, `…/assign`, `…/notes`, `…/stage`, `…/decision`, `…/verification`, `PUT …/assessment`, `POST /api/team/documents/{id}/review`, `GET /api/team/documents/{id}/file`, `GET /api/team/members`, agents: `GET /api/team/agents`, `POST …/{id}/status`, `GET …/{id}/profile`, `GET …/{id}/selfie` |

## Before going live

- Replace the placeholder T&C text (`tncBody`) and have legal review the Aadhaar consent text (`aadhaarConsentBody`) in `client/lib/l10n/app_en.arb`.
- Set the real support phone and email (see Client).
- CIBIL: set `BUREAU_PROVIDER=surepass` and `SUREPASS_API_TOKEN`, and confirm the endpoint path (`SUREPASS_CIBIL_PATH`) and response fields against Surepass's API reference with a sandbox call before going live. Have compliance review the consent text (`cibilConsentBody`) and confirm with Surepass, in writing, that the pull is recorded as a soft enquiry. Once the NBFC has its own CIC memberships, add a direct bureau provider in `backend/app/bureau.py` for underwriting pulls.
- Account Aggregator: register the NBFC as an FIU on Setu's Bridge, create an AA data product, then set `AA_PROVIDER=setu` and `SETU_CLIENT_ID`, `SETU_CLIENT_SECRET`, `SETU_PRODUCT_INSTANCE_ID`. Before going live, test against the sandbox (`https://fiu-sandbox.setu.co`; mock bank "Setu FIP-2" uses OTP 123456) and confirm: the auth headers, whether `/consents` and `/sessions` take the `/v2` prefix (`SETU_API_PREFIX`), the approved consent status name (the code accepts ACTIVE or APPROVED), and that `GET /sessions/{id}` returns the transaction list. Set `SETU_REDIRECT_URL` to a page that tells the customer to return to the app. For automatic statement analysis, add a provider to `backend/app/bank_data.py`; until then use `STATEMENT_ANALYSER=manual` in production.
- Use a licensed e-KYC provider (`backend/app/kyc.py`). The selfie is a photo for staff to compare, not a liveness check.
- Translations: copy `client/lib/l10n/app_en.arb` to `app_hi.arb`, `app_ta.arb`, and so on, translate the values, and run `flutter gen-l10n`. Until then, every language shows English.

## Not built yet

Lender integrations (lender matching is recorded by hand), push notifications (FCM/APNs), agent commission tracking, collections, EMI repayment schedules, password reset for team members, object storage for documents (MinIO) once volumes grow, and in-app PDF viewing on mobile.

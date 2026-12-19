-- Case pipeline for the customer app and the AG Team app. Replaces the first-version loan
-- applications (that table was empty when this migration was written).

DROP TABLE application_events;
DROP TABLE loan_applications;
DROP TABLE loan_products;
DROP TYPE application_status;

-- Team members have a function; it decides what they may do. Management may do everything.
-- Team members may also sign in with a mobile number (users.phone), besides email.
ALTER TABLE users ADD COLUMN staff_role text CHECK (staff_role IN
    ('sales', 'credit', 'verification', 'operations', 'collections', 'management'));
UPDATE users SET staff_role = 'management' WHERE role = 'staff';
ALTER TABLE users ADD CONSTRAINT users_staff_role_chk CHECK (role <> 'staff' OR staff_role IS NOT NULL);

CREATE TABLE customer_profiles (
    user_id           uuid PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
    email             text,
    city              text,
    applicant_type    text CHECK (applicant_type IN ('individual', 'business', 'professional', 'company')),
    business_name     text,
    business_type     text CHECK (business_type IN
                          ('proprietorship', 'partnership', 'llp', 'private_limited', 'public_limited', 'other')),
    industry          text,
    year_established  int CHECK (year_established BETWEEN 1900 AND 2100),
    annual_turnover   bigint CHECK (annual_turnover >= 0),
    updated_at        timestamptz NOT NULL DEFAULT now()
);

-- Stages a case moves through, in order. 'rejected' and 'withdrawn' end a case early.
CREATE TYPE case_stage AS ENUM (
    'received', 'screened', 'documents', 'assessment', 'verification',
    'lender_submission', 'follow_up', 'decision', 'disbursed', 'rejected', 'withdrawn'
);

CREATE SEQUENCE case_number_seq START 1001;

CREATE TABLE cases (
    id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    case_number           text        NOT NULL UNIQUE DEFAULT ('AG-' || nextval('case_number_seq')),
    customer_id           uuid        NOT NULL REFERENCES users (id),
    agent_id              uuid        REFERENCES users (id),
    requirement           text        NOT NULL CHECK (requirement IN (
                              'working_capital', 'business_loan', 'term_loan', 'loan_against_property',
                              'equipment_finance', 'personal_loan', 'other_personal',
                              'credit_assessment', 'verification_services', 'operations_support')),
    amount                bigint      CHECK (amount > 0),
    purpose               text        CHECK (purpose IN (
                              'working_capital', 'business_expansion', 'machinery', 'property',
                              'debt_consolidation', 'other')),
    notes                 text        NOT NULL DEFAULT '',
    stage                 case_stage  NOT NULL DEFAULT 'received',
    -- For rejected/withdrawn cases: the stage the case had reached.
    closed_from_stage     case_stage,
    lead_status           text        NOT NULL DEFAULT 'new'
                              CHECK (lead_status IN ('new', 'contacted', 'qualified', 'not_qualified')),
    assigned_to           uuid        REFERENCES users (id),
    sla_due_at            timestamptz NOT NULL DEFAULT now() + interval '24 hours',
    -- Credit assessment, filled in by the credit team.
    monthly_revenue       bigint      CHECK (monthly_revenue >= 0),
    avg_bank_balance      bigint      CHECK (avg_bank_balance >= 0),
    existing_emis         bigint      CHECK (existing_emis >= 0),
    risk_flags            text[]      NOT NULL DEFAULT '{}',
    credit_remarks        text        NOT NULL DEFAULT '',
    assessed_by           uuid        REFERENCES users (id),
    assessed_at           timestamptz,
    verification_remarks  text        NOT NULL DEFAULT '',
    verified_by           uuid        REFERENCES users (id),
    verified_at           timestamptz,
    lender_name           text,
    decision              text        CHECK (decision IN ('approved', 'rejected')),
    sanctioned_amount     bigint      CHECK (sanctioned_amount > 0),
    created_at            timestamptz NOT NULL DEFAULT now(),
    updated_at            timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX cases_customer ON cases (customer_id, created_at DESC);
CREATE INDEX cases_agent ON cases (agent_id, created_at DESC) WHERE agent_id IS NOT NULL;
CREATE INDEX cases_stage ON cases (stage, sla_due_at);
CREATE INDEX cases_lead_status ON cases (lead_status, created_at DESC);

-- Audit trail: every stage change, lead-status change, assignment and note.
CREATE TABLE case_events (
    id          bigserial PRIMARY KEY,
    case_id     uuid        NOT NULL REFERENCES cases (id) ON DELETE CASCADE,
    actor_id    uuid        NOT NULL REFERENCES users (id),
    kind        text        NOT NULL CHECK (kind IN
                    ('created', 'stage', 'lead_status', 'assigned', 'note', 'document', 'assessment')),
    from_value  text,
    to_value    text,
    note        text        NOT NULL DEFAULT '',
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX case_events_case ON case_events (case_id, created_at);

-- Customer KYC and financial documents. Kept in Postgres for now; move to object storage
-- (e.g. MinIO) as volume grows.
CREATE TABLE customer_documents (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id  uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    doc_type     text        NOT NULL CHECK (doc_type IN (
                     'pan', 'aadhaar', 'bank_statement', 'gst', 'itr', 'financial_statements',
                     'address_proof', 'business_proof')),
    filename     text        NOT NULL,
    mime_type    text        NOT NULL,
    size_bytes   int         NOT NULL,
    data         bytea       NOT NULL,
    status       text        NOT NULL DEFAULT 'uploaded' CHECK (status IN ('uploaded', 'verified', 'rejected')),
    review_note  text        NOT NULL DEFAULT '',
    reviewed_by  uuid        REFERENCES users (id),
    reviewed_at  timestamptz,
    created_at   timestamptz NOT NULL DEFAULT now()
);
-- Latest upload per type is the one that counts.
CREATE INDEX customer_documents_latest ON customer_documents (customer_id, doc_type, created_at DESC);

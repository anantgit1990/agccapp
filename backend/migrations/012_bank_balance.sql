-- Average Bank Balance (ABB) from real bank data: an Account Aggregator consent (RBI AA
-- framework) or, as a fallback, an uploaded bank statement.
--
-- Raw transactions are not kept. Only the computed figures (ABB, monthly ABB and credits)
-- and masked account numbers are stored.

CREATE TABLE aa_consents (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id              uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    provider             text        NOT NULL,
    provider_consent_id  text        NOT NULL,
    provider_session_id  text,
    -- pending: waiting for the customer to approve on the AA screen
    -- fetching: approved, data being fetched from the bank(s)
    -- completed / rejected / failed: final
    status               text        NOT NULL DEFAULT 'pending'
                             CHECK (status IN ('pending', 'fetching', 'completed', 'rejected', 'failed')),
    data_from            date        NOT NULL,
    data_to              date        NOT NULL,
    created_at           timestamptz NOT NULL DEFAULT now(),
    updated_at           timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX aa_consents_user ON aa_consents (user_id, created_at DESC);

CREATE TABLE bank_balance_checks (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id       uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    source        text        NOT NULL CHECK (source IN ('account_aggregator', 'bank_statement')),
    provider      text        NOT NULL,
    consent_id    uuid        REFERENCES aa_consents (id) ON DELETE SET NULL,
    document_id   uuid        REFERENCES customer_documents (id) ON DELETE SET NULL,
    -- pending_review: a statement was uploaded but no analyser computed the ABB; the credit
    -- team works it out from the document.
    status        text        NOT NULL CHECK (status IN ('completed', 'pending_review')),
    abb           bigint,
    period_from   date,
    period_to     date,
    monthly       jsonb       NOT NULL DEFAULT '[]',  -- [{"month": "2026-05", "abb": 0, "credits": 0}]
    accounts      jsonb       NOT NULL DEFAULT '[]',  -- [{"masked": "XXXX4373", "bank": "..."}]
    created_at    timestamptz NOT NULL DEFAULT now(),
    CHECK (status <> 'completed' OR abb IS NOT NULL)
);
CREATE INDEX bank_balance_checks_user ON bank_balance_checks (user_id, created_at DESC);

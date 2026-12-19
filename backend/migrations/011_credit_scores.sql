-- CIBIL score soft pulls made with the customer's consent. One row per pull, so the team
-- can see when and with what consent each score was fetched. The full bureau report is not
-- kept; only the score and the provider's reference.
--
-- PAN is encrypted by the backend (FIELD_ENCRYPTION_KEY), with an HMAC to reuse a recent
-- pull for the same PAN and the last 4 characters for display.

CREATE TABLE credit_score_pulls (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id        uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    provider       text        NOT NULL,
    pan_enc        text        NOT NULL,
    pan_hash       text        NOT NULL,
    pan_last4      text        NOT NULL,
    name           text        NOT NULL,
    gender         text        NOT NULL CHECK (gender IN ('male', 'female', 'other')),
    date_of_birth  date,
    score          int CHECK (score BETWEEN 300 AND 900),  -- NULL: no credit history
    reference      text,
    consent_at     timestamptz NOT NULL,
    created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX credit_score_pulls_user ON credit_score_pulls (user_id, created_at DESC);

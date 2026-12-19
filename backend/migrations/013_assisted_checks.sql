-- CIBIL and ABB checks started by an agent or a team member for a customer's lead. The
-- customer consents on their own phone: an OTP texted to them (CIBIL, statement upload), or
-- the Account Aggregator's approval screen (AA). requested_by records who started each check;
-- it is NULL when the customer did it themselves in the app.

CREATE TABLE customer_consents (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id   uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    case_id       uuid        NOT NULL REFERENCES cases (id) ON DELETE CASCADE,
    purpose       text        NOT NULL CHECK (purpose IN ('credit_score', 'bank_statement')),
    requested_by  uuid        NOT NULL REFERENCES users (id),
    code_hash     text        NOT NULL,
    attempts      int         NOT NULL DEFAULT 0,
    expires_at    timestamptz NOT NULL,
    consented_at  timestamptz,  -- set when the customer's OTP is entered correctly; single use
    created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX customer_consents_case ON customer_consents (case_id, created_at DESC);

ALTER TABLE credit_score_pulls
    ADD COLUMN requested_by uuid REFERENCES users (id),
    ADD COLUMN customer_consent_id uuid REFERENCES customer_consents (id);
ALTER TABLE aa_consents ADD COLUMN requested_by uuid REFERENCES users (id);
ALTER TABLE bank_balance_checks
    ADD COLUMN requested_by uuid REFERENCES users (id),
    ADD COLUMN customer_consent_id uuid REFERENCES customer_consents (id);

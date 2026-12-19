-- Connector (agent) empanelment: Aadhaar e-KYC, profile, bank details, selfie.
--
-- Sensitive data handling:
--   * The full Aadhaar/VID number is never stored (Aadhaar Act s.29). Only its last 4 digits
--     and a keyed HMAC, which detects the same Aadhaar being used twice.
--   * PAN and bank account number are encrypted by the backend (FIELD_ENCRYPTION_KEY). Each
--     also has an HMAC for duplicate checks and its last 4 digits for display.

ALTER TABLE users ADD COLUMN preferred_language text NOT NULL DEFAULT 'en';

CREATE TABLE aadhaar_kyc_sessions (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id        uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    aadhaar_hash   text        NOT NULL,
    aadhaar_last4  text        NOT NULL,
    id_type        text        NOT NULL CHECK (id_type IN ('aadhaar', 'vid')),
    provider       text        NOT NULL,
    provider_ref   text        NOT NULL,  -- the provider's OTP transaction reference
    attempts       int         NOT NULL DEFAULT 0,
    expires_at     timestamptz NOT NULL,
    verified_at    timestamptz,
    kyc_data       jsonb,
    consent_at     timestamptz NOT NULL,
    created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX aadhaar_kyc_sessions_user ON aadhaar_kyc_sessions (user_id, created_at DESC);

CREATE TABLE agent_profiles (
    user_id               uuid PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
    connector_code        text        NOT NULL UNIQUE,
    kyc_session_id        uuid        NOT NULL REFERENCES aadhaar_kyc_sessions (id),
    aadhaar_hash          text        NOT NULL UNIQUE,
    aadhaar_last4         text        NOT NULL,
    aadhaar_name          text        NOT NULL,
    date_of_birth         date        NOT NULL,
    aadhaar_address       text        NOT NULL,
    comm_same_as_aadhaar  boolean     NOT NULL,
    comm_address_line1    text,
    comm_address_line2    text,
    comm_city             text,
    comm_state            text,
    comm_pincode          text,
    email                 text        NOT NULL,
    nature_of_business    text        NOT NULL CHECK (nature_of_business IN
                              ('dsa', 'self_employed', 'salaried', 'corporate_connector', 'freelancer')),
    pan_enc               text        NOT NULL,
    pan_hash              text        NOT NULL UNIQUE,
    pan_last4             text        NOT NULL,
    pan_name              text        NOT NULL,
    entity_type           text        NOT NULL CHECK (entity_type IN
                              ('individual', 'proprietorship', 'partnership', 'private_limited', 'public_limited')),
    entity_name           text,
    gst_registered        boolean     NOT NULL DEFAULT false,
    gstin                 text,
    bank_account_enc      text        NOT NULL,
    bank_account_hash     text        NOT NULL,
    bank_account_last4    text        NOT NULL,
    bank_name             text        NOT NULL,
    ifsc                  text        NOT NULL,
    primary_product       text        NOT NULL CHECK (primary_product IN
                              ('personal_loan', 'unsecured_business_loan', 'secured_business_loan',
                               'housing_loan', 'loan_against_property', 'gold_loan', 'vehicle_loan')),
    referral_code         text,
    tnc_accepted_at       timestamptz NOT NULL,
    submitted_at          timestamptz NOT NULL DEFAULT now(),
    CHECK (comm_same_as_aadhaar OR (comm_address_line1 IS NOT NULL AND comm_city IS NOT NULL
                                    AND comm_state IS NOT NULL AND comm_pincode IS NOT NULL)),
    CHECK (entity_type = 'individual' OR entity_name IS NOT NULL),
    CHECK (NOT gst_registered OR gstin IS NOT NULL)
);

-- Kept apart from the profile so it can move to object storage (e.g. MinIO) later.
CREATE TABLE agent_documents (
    id         bigserial PRIMARY KEY,
    user_id    uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    kind       text        NOT NULL CHECK (kind IN ('selfie')),
    mime_type  text        NOT NULL,
    data       bytea       NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX agent_documents_user ON agent_documents (user_id, kind, created_at DESC);

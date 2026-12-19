-- Users for all three modules. Customers and agents sign in with phone + OTP,
-- staff with email + password.
CREATE TYPE user_role AS ENUM ('customer', 'agent', 'staff');
CREATE TYPE user_status AS ENUM ('active', 'pending', 'suspended');

CREATE TABLE users (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    role          user_role   NOT NULL,
    phone         text,
    email         text,
    full_name     text        NOT NULL DEFAULT '',
    password_hash text,
    status        user_status NOT NULL DEFAULT 'active',
    created_at    timestamptz NOT NULL DEFAULT now(),
    updated_at    timestamptz NOT NULL DEFAULT now(),
    CHECK (role = 'staff' OR phone IS NOT NULL),
    CHECK (role <> 'staff' OR (email IS NOT NULL AND password_hash IS NOT NULL))
);
-- The same phone may be both a customer and an agent, as separate accounts.
CREATE UNIQUE INDEX users_role_phone_uq ON users (role, phone) WHERE phone IS NOT NULL;
CREATE UNIQUE INDEX users_email_uq ON users (lower(email)) WHERE email IS NOT NULL;

CREATE TABLE otp_codes (
    id          bigserial PRIMARY KEY,
    phone       text        NOT NULL,
    role        user_role   NOT NULL,
    code_hash   text        NOT NULL,
    expires_at  timestamptz NOT NULL,
    attempts    int         NOT NULL DEFAULT 0,
    consumed_at timestamptz,
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX otp_codes_lookup ON otp_codes (phone, role, created_at DESC);

CREATE TABLE refresh_tokens (
    id         bigserial PRIMARY KEY,
    user_id    uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    token_hash text        NOT NULL UNIQUE,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX refresh_tokens_user ON refresh_tokens (user_id);

-- Amounts are whole rupees.
CREATE TABLE loan_products (
    id                serial PRIMARY KEY,
    code              text         NOT NULL UNIQUE,
    name              text         NOT NULL,
    description       text         NOT NULL DEFAULT '',
    min_amount        bigint       NOT NULL,
    max_amount        bigint       NOT NULL,
    min_tenure_months int          NOT NULL,
    max_tenure_months int          NOT NULL,
    interest_rate_pa  numeric(5,2) NOT NULL,
    sort_order        int          NOT NULL DEFAULT 0,
    is_active         boolean      NOT NULL DEFAULT true,
    CHECK (min_amount > 0 AND max_amount >= min_amount),
    CHECK (min_tenure_months > 0 AND max_tenure_months >= min_tenure_months)
);

CREATE TYPE application_status AS ENUM ('submitted', 'under_review', 'approved', 'rejected', 'disbursed');

CREATE TABLE loan_applications (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id   uuid               NOT NULL REFERENCES users (id),
    agent_id      uuid               REFERENCES users (id),
    product_id    int                NOT NULL REFERENCES loan_products (id),
    amount        bigint             NOT NULL CHECK (amount > 0),
    tenure_months int                NOT NULL CHECK (tenure_months > 0),
    interest_rate_pa numeric(5,2)    NOT NULL,
    purpose       text               NOT NULL DEFAULT '',
    status        application_status NOT NULL DEFAULT 'submitted',
    reviewed_by   uuid               REFERENCES users (id),
    review_note   text               NOT NULL DEFAULT '',
    created_at    timestamptz        NOT NULL DEFAULT now(),
    updated_at    timestamptz        NOT NULL DEFAULT now()
);
CREATE INDEX loan_applications_customer ON loan_applications (customer_id, created_at DESC);
CREATE INDEX loan_applications_agent ON loan_applications (agent_id, created_at DESC) WHERE agent_id IS NOT NULL;
CREATE INDEX loan_applications_status ON loan_applications (status, created_at DESC);

-- Audit trail of every status change.
CREATE TABLE application_events (
    id             bigserial PRIMARY KEY,
    application_id uuid               NOT NULL REFERENCES loan_applications (id) ON DELETE CASCADE,
    actor_id       uuid               NOT NULL REFERENCES users (id),
    from_status    application_status,
    to_status      application_status NOT NULL,
    note           text               NOT NULL DEFAULT '',
    created_at     timestamptz        NOT NULL DEFAULT now()
);
CREATE INDEX application_events_app ON application_events (application_id, created_at);

INSERT INTO loan_products (code, name, description, min_amount, max_amount, min_tenure_months, max_tenure_months, interest_rate_pa, sort_order) VALUES
    ('personal', 'Personal Loan', 'For any personal need, with no collateral.',       25000,   2500000, 6,  60,  12.50, 1),
    ('home',     'Home Loan',     'Buy, build or renovate your home.',                500000, 50000000, 60, 360,  8.75, 2),
    ('vehicle',  'Vehicle Loan',  'Finance a new or used two-wheeler or car.',         50000,   5000000, 12, 84,   9.50, 3),
    ('business', 'Business Loan', 'Working capital and expansion for your business.', 100000, 10000000, 12, 84,  14.00, 4),
    ('gold',     'Gold Loan',     'Quick funds against your gold ornaments.',         10000,   2000000, 3,  36,  10.00, 5);

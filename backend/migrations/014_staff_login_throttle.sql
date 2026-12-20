-- Failed team sign-ins, so repeated wrong passwords for one account are slowed down
-- (auth.authenticate_staff). Rows older than the lockout window are ignored and pruned.

CREATE TABLE staff_login_failures (
    id          bigserial   PRIMARY KEY,
    identifier  text        NOT NULL,  -- lower-cased email or normalised phone, as typed
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX staff_login_failures_identifier ON staff_login_failures (identifier, created_at DESC);

-- Generic admin-managed dropdown lists ("option sets") consumed by the loan forms, plus the
-- per-case JSON for configurable selections (LAP property/loan/business details) and the
-- "Other Property" collateral code.

CREATE TABLE config_options (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    category    text        NOT NULL,
    name        text        NOT NULL,
    is_active   boolean     NOT NULL DEFAULT true,
    sort_order  int         NOT NULL DEFAULT 0,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX config_options_cat_name_key ON config_options (category, lower(name));
CREATE INDEX config_options_cat_idx ON config_options (category);

-- Configurable selections captured per case (e.g. LAP: ownership type, loan tenure/purpose,
-- employment type, business constitution, property location, estimated value).
ALTER TABLE cases ADD COLUMN details jsonb NOT NULL DEFAULT '{}'::jsonb;

-- Allow LAP's "Other Property" alongside the secured collateral codes.
ALTER TABLE cases DROP CONSTRAINT IF EXISTS cases_collateral_type_check;
ALTER TABLE cases ADD CONSTRAINT cases_collateral_type_check CHECK (collateral_type IN (
    'residential_property', 'commercial_property', 'industrial_property', 'other_assets', 'other_property'
));

-- Seed the option sets from the product spec. Admin can edit these later.
INSERT INTO config_options (category, name, sort_order) VALUES
    ('property_ownership_type', 'Self-Owned', 1),
    ('property_ownership_type', 'Jointly Owned', 2),
    ('property_ownership_type', 'Spouse-Owned', 3),
    ('property_ownership_type', 'Parent-Owned', 4),
    ('property_ownership_type', 'Family-Owned', 5),
    ('property_ownership_type', 'Company-Owned', 6),
    ('property_ownership_type', 'Other', 7),

    ('loan_purpose', 'Business Expansion', 1),
    ('loan_purpose', 'Working Capital', 2),
    ('loan_purpose', 'Stock Purchase', 3),
    ('loan_purpose', 'Machinery Purchase', 4),
    ('loan_purpose', 'Loan Balance Transfer', 5),
    ('loan_purpose', 'Debt Consolidation', 6),
    ('loan_purpose', 'Property Purchase', 7),
    ('loan_purpose', 'Personal Needs', 8),
    ('loan_purpose', 'Medical / Education', 9),
    ('loan_purpose', 'Other', 10),

    ('employment_type', 'Salaried', 1),
    ('employment_type', 'Self-Employed', 2),
    ('employment_type', 'Business Owner', 3),

    ('business_constitution', 'Proprietorship', 1),
    ('business_constitution', 'Partnership', 2),
    ('business_constitution', 'LLP', 3),
    ('business_constitution', 'Private Limited Company', 4),
    ('business_constitution', 'Public Limited Company', 5),
    ('business_constitution', 'HUF', 6),
    ('business_constitution', 'Trust / Society', 7),
    ('business_constitution', 'Other', 8),

    ('loan_tenure', 'Up to 1 year', 1),
    ('loan_tenure', '1 - 3 years', 2),
    ('loan_tenure', '3 - 5 years', 3),
    ('loan_tenure', '5 - 10 years', 4),
    ('loan_tenure', '10 - 15 years', 5),
    ('loan_tenure', '15 - 20 years', 6),

    ('property_location', 'Mumbai', 1),
    ('property_location', 'Delhi', 2),
    ('property_location', 'Bengaluru', 3),
    ('property_location', 'Hyderabad', 4),
    ('property_location', 'Chennai', 5),
    ('property_location', 'Kolkata', 6),
    ('property_location', 'Pune', 7),
    ('property_location', 'Ahmedabad', 8),
    ('property_location', 'Surat', 9),
    ('property_location', 'Jaipur', 10),
    ('property_location', 'Other', 11);

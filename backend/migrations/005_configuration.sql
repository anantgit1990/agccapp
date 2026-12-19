-- Admin dynamic master configuration: Business Types and their Business Activities,
-- managed by admin (management) staff and consumed by the loan application forms.
-- Also: make customer_profiles.business_type free-form master data (a name, not a fixed
-- code), add business_vintage, and record the collateral type on secured cases.

CREATE TABLE business_types (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    name        text        NOT NULL,
    is_active   boolean     NOT NULL DEFAULT true,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now()
);
-- Names are unique case-insensitively ("Partnership" and "partnership" are the same type).
CREATE UNIQUE INDEX business_types_name_key ON business_types (lower(name));

CREATE TABLE business_activities (
    id                uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    business_type_id  uuid        NOT NULL REFERENCES business_types (id),
    name              text        NOT NULL,
    is_active         boolean     NOT NULL DEFAULT true,
    created_at        timestamptz NOT NULL DEFAULT now(),
    updated_at        timestamptz NOT NULL DEFAULT now()
);
-- An activity name is unique within its parent business type.
CREATE UNIQUE INDEX business_activities_type_name_key
    ON business_activities (business_type_id, lower(name));

-- Seed the business types the app shipped with so existing profiles stay meaningful and the
-- loan forms have options on day one.
INSERT INTO business_types (name) VALUES
    ('Proprietorship'), ('Partnership'), ('Private Limited'), ('LLP');

-- Business Type on a customer profile is now the chosen master-data name (free text), not a
-- fixed code. Drop the old CHECK so dynamic values are allowed. Legacy lowercase codes on
-- existing rows remain valid (any text is now accepted).
ALTER TABLE customer_profiles DROP CONSTRAINT IF EXISTS customer_profiles_business_type_check;

-- How long the business has operated, captured as free text on the product forms.
ALTER TABLE customer_profiles ADD COLUMN business_vintage text;

-- Security offered for secured products (Secured Business Loan, etc.).
ALTER TABLE cases ADD COLUMN collateral_type text CHECK (collateral_type IN (
    'residential_property', 'commercial_property', 'industrial_property', 'other_assets'
));

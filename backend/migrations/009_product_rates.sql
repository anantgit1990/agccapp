-- Per-product assumed annual interest rate, used to show the approximate EMI on the product
-- forms. Admin-editable from the Configuration screen.

CREATE TABLE product_rates (
    requirement     text        PRIMARY KEY,
    annual_rate_pct numeric(5,2) NOT NULL CHECK (annual_rate_pct >= 0 AND annual_rate_pct <= 100),
    updated_at      timestamptz NOT NULL DEFAULT now()
);

INSERT INTO product_rates (requirement, annual_rate_pct) VALUES
    ('unsecured_business_loan', 18.00),
    ('secured_business_loan', 12.00),
    ('loan_against_property', 10.00),
    ('home_loan', 8.50),
    ('used_car_refinance', 11.00);

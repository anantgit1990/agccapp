-- Widen the cases.requirement and cases.purpose CHECK constraints for the new "Product" group
-- (unsecured/secured business loan, home loan, used car refinance) and the product-specific
-- purposes. Legacy codes are kept valid so existing cases still satisfy the constraint.

ALTER TABLE cases DROP CONSTRAINT IF EXISTS cases_requirement_check;
ALTER TABLE cases ADD CONSTRAINT cases_requirement_check CHECK (requirement IN (
    -- current "Product" group
    'unsecured_business_loan', 'secured_business_loan', 'loan_against_property',
    'home_loan', 'used_car_refinance',
    -- personal finance and other requirements
    'personal_loan', 'other_personal',
    'credit_assessment', 'verification_services', 'operations_support',
    -- retired codes, kept for existing rows
    'working_capital', 'business_loan', 'term_loan', 'equipment_finance'
));

ALTER TABLE cases DROP CONSTRAINT IF EXISTS cases_purpose_check;
ALTER TABLE cases ADD CONSTRAINT cases_purpose_check CHECK (purpose IN (
    'working_capital', 'business_expansion', 'machinery', 'stock_purchase', 'other_business',
    'property', 'debt_consolidation', 'other',
    'home_purchase', 'home_construction', 'home_renovation',
    'balance_transfer', 'lower_emi', 'top_up'
));

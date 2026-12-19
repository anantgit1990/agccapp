-- Option sets for Used Car Refinance (vehicle type/age, current lender) and the co-applicant
-- relationship list shared by products that capture a co-applicant.

INSERT INTO config_options (category, name, sort_order) VALUES
    ('coapplicant_relationship', 'Spouse', 1),
    ('coapplicant_relationship', 'Parent', 2),
    ('coapplicant_relationship', 'Sibling', 3),
    ('coapplicant_relationship', 'Child', 4),
    ('coapplicant_relationship', 'Business Partner', 5),
    ('coapplicant_relationship', 'Other', 6),

    ('vehicle_type', 'Hatchback', 1),
    ('vehicle_type', 'Sedan', 2),
    ('vehicle_type', 'SUV / MUV', 3),
    ('vehicle_type', 'Luxury', 4),
    ('vehicle_type', 'Commercial', 5),
    ('vehicle_type', 'Other', 6),

    ('vehicle_age', 'Less than 1 year', 1),
    ('vehicle_age', '1 - 3 years', 2),
    ('vehicle_age', '3 - 5 years', 3),
    ('vehicle_age', '5 - 8 years', 4),
    ('vehicle_age', 'More than 8 years', 5),

    ('current_lender', 'HDFC Bank', 1),
    ('current_lender', 'ICICI Bank', 2),
    ('current_lender', 'State Bank of India', 3),
    ('current_lender', 'Axis Bank', 4),
    ('current_lender', 'Kotak Mahindra Bank', 5),
    ('current_lender', 'Bajaj Finance', 6),
    ('current_lender', 'Mahindra Finance', 7),
    ('current_lender', 'Cholamandalam', 8),
    ('current_lender', 'Other', 9);

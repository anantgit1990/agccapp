-- Home Loan option sets. Reuses existing lists where they already exist (property_location,
-- property_ownership_type, loan_tenure, employment_type as the "Applicant Type") and adds the
-- new ones. Property Ownership Type gains "Builder / Developer-Owned" for Home Loan.

INSERT INTO config_options (category, name, sort_order) VALUES
    ('property_ownership_type', 'Builder / Developer-Owned', 5)
ON CONFLICT (category, lower(name)) DO NOTHING;

INSERT INTO config_options (category, name, sort_order) VALUES
    ('home_property_type', 'Flat / Apartment', 1),
    ('home_property_type', 'Independent House', 2),
    ('home_property_type', 'Builder Floor', 3),
    ('home_property_type', 'Residential Plot', 4),
    ('home_property_type', 'Under-Construction Property', 5),
    ('home_property_type', 'Ready-to-Move Property', 6),
    ('home_property_type', 'Other', 7),

    ('salaried_category', 'Central Government Employee', 1),
    ('salaried_category', 'State Government Employee', 2),
    ('salaried_category', 'PSU Employee', 3),
    ('salaried_category', 'Private Limited Company Employee', 4),
    ('salaried_category', 'Public Limited Company Employee', 5),
    ('salaried_category', 'MNC Employee', 6),
    ('salaried_category', 'Private Firm Employee', 7),
    ('salaried_category', 'Bank / Financial Institution Employee', 8),
    ('salaried_category', 'Other', 9),

    ('self_employed_category', 'Professional', 1),
    ('self_employed_category', 'Non-Professional / Business Owner', 2),

    ('professional_occupation', 'Doctor', 1),
    ('professional_occupation', 'Chartered Accountant (CA)', 2),
    ('professional_occupation', 'Lawyer / Advocate', 3),
    ('professional_occupation', 'Architect / Engineer', 4),
    ('professional_occupation', 'Consultant', 5),
    ('professional_occupation', 'Freelancer', 6),
    ('professional_occupation', 'Other Professional', 7),

    ('non_professional_occupation', 'Shop Owner / Retailer', 1),
    ('non_professional_occupation', 'Trader / Wholesaler', 2),
    ('non_professional_occupation', 'Manufacturer', 3),
    ('non_professional_occupation', 'Contractor', 4),
    ('non_professional_occupation', 'Distributor / Dealer', 5),
    ('non_professional_occupation', 'Service Provider', 6),
    ('non_professional_occupation', 'Other', 7);

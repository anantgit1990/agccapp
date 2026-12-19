-- Reform Used Car Refinance option sets to match the final form: Vehicle Brand + Current
-- Owner Type (configurable), with Model/Year/Registration entered on the form. The earlier
-- vehicle type/age/lender lists are no longer used by any form.

DELETE FROM config_options WHERE category IN ('vehicle_type', 'vehicle_age', 'current_lender');

INSERT INTO config_options (category, name, sort_order) VALUES
    ('vehicle_brand', 'Maruti Suzuki', 1),
    ('vehicle_brand', 'Hyundai', 2),
    ('vehicle_brand', 'Tata Motors', 3),
    ('vehicle_brand', 'Mahindra', 4),
    ('vehicle_brand', 'Honda', 5),
    ('vehicle_brand', 'Toyota', 6),
    ('vehicle_brand', 'Kia', 7),
    ('vehicle_brand', 'Volkswagen', 8),
    ('vehicle_brand', 'Renault', 9),
    ('vehicle_brand', 'Ford', 10),
    ('vehicle_brand', 'Other', 11),

    ('owner_type', 'First Owner', 1),
    ('owner_type', 'Second Owner', 2),
    ('owner_type', 'Third Owner', 3),
    ('owner_type', 'Fourth or more', 4);

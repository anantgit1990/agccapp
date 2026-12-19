/// Per-product content for the branded product-intake screen (the "Product" group).
///
/// Only presentation + which options to offer live here; the display text comes from
/// the localizations via `Labels.feature`, `Labels.purpose` and `Labels.productSubtitle`,
/// and the icons from `featureIcon` / `purposeIcon` / `requirementIcon`.
/// Kind of input in a declarative product section. `amount` is the loan-amount box + slider
/// (placed inside a section rather than as the default first section). `emi` and
/// `profileSummary` are read-only (not captured): `emi` shows an approximate monthly
/// instalment; `profileSummary` shows the applicant's existing profile/KYC data.
enum ProductFieldKind { amount, grid, config, text, number, emi, profileSummary }

/// A single input in a declarative product section (used by richer products like LAP).
///
/// Where each value lands on submit is keyed by [key]: `property_type` → the case collateral
/// type; `business_vintage` / `annual_turnover` → the customer profile; everything else →
/// the case `details` JSON.
class ProductField {
  const ProductField({
    required this.key,
    required this.kind,
    this.labelKey,
    this.hintKey,
    this.gridCodes = const [],
    this.gridLabels = 'collateral',
    this.category,
    this.detailKey,
    this.dependsOnKey,
    this.dependsOnValues = const [],
    this.dependsOnExcludedValues = const [],
    this.required = true,
    this.tenureKey,
    this.display = 'dropdown',
    this.prefillKey,
    this.numeric = false,
  });

  final String key;
  final ProductFieldKind kind;

  /// For a [ProductFieldKind.config]: 'dropdown' (default) or 'cards' (selectable tiles).
  final String display;

  /// For a [ProductFieldKind.text]: a profile field (`full_name`/`phone`/`email`) whose value
  /// pre-fills the input when the applicant's profile is available.
  final String? prefillKey;

  /// For a [ProductFieldKind.text]: use a numeric keyboard (e.g. year, mobile).
  final bool numeric;

  /// For a [ProductFieldKind.grid]: how to label/icon its tiles — 'collateral' (property/
  /// collateral codes) or 'purpose' (loan-purpose codes).
  final String gridLabels;

  /// Key this field's value is stored under in the case `details` JSON (defaults to [key]).
  /// Lets two mutually-exclusive fields (e.g. professional vs non-professional occupation)
  /// write to the same slot.
  final String? detailKey;

  /// Localization keys resolved by `productText` (for inputs and dropdowns).
  final String? labelKey;
  final String? hintKey;

  /// Tile codes for a [ProductFieldKind.grid] field (resolved by `Labels.collateral`).
  final List<String> gridCodes;

  /// `config_options` category for a [ProductFieldKind.config] dropdown.
  final String? category;

  /// Show this field only when the field named [dependsOnKey] holds one of [dependsOnValues].
  final String? dependsOnKey;
  final List<String> dependsOnValues;

  /// Alternative to [dependsOnValues]: show this field once the field named [dependsOnKey]
  /// holds any value other than these (e.g. every applicant type except "Salaried").
  final List<String> dependsOnExcludedValues;

  final bool required;

  /// For [ProductFieldKind.emi]: the tenure field to read (a `loan_tenure` config value). The
  /// interest rate comes from the admin-configured per-product rates.
  final String? tenureKey;
}

/// A titled group of [ProductField]s on a declarative product screen.
class ProductSection {
  const ProductSection({
    required this.titleKey,
    this.subtitleKey,
    required this.fields,
    this.optional = false,
  });

  final String titleKey;
  final String? subtitleKey;
  final List<ProductField> fields;

  /// When true the section shows a toggle; its fields appear (and are captured) only once the
  /// user turns it on — used for "Co-Applicant Details (Optional)".
  final bool optional;
}

class ProductContent {
  const ProductContent({
    required this.features,
    this.purposes = const [],
    this.collateralTypes = const [],
    this.sections,
    this.showBusinessType = false,
    this.showBusinessDetails = false,
    this.showNotes = false,
  });

  /// Feature-chip keys shown under the header (up to 4).
  final List<String> features;

  /// Purpose codes offered under "What do you need the loan for?" (legacy layout).
  final List<String> purposes;

  /// Collateral-type codes offered for secured products (legacy layout). Empty hides it.
  final List<String> collateralTypes;

  /// Declarative sections. When set, the screen renders these instead of the legacy
  /// purpose/collateral/business blocks (used by LAP and future configurable products).
  final List<ProductSection>? sections;

  /// Whether to ask for the customer's business type (a dynamic dropdown) — legacy layout.
  final bool showBusinessType;

  /// Whether to also ask for business vintage and annual turnover — legacy layout.
  final bool showBusinessDetails;

  /// Whether to show the optional "Additional Information" notes field.
  final bool showNotes;
}

/// Fields that follow the `employment_type` (applicant type) field, shared by LAP, Home Loan
/// and UCR: the category / occupation / constitution follow-ups for each type, then business
/// vintage and annual turnover for every type except "Salaried", monthly in-hand income for
/// "Salaried".
const applicantTypeFields = [
  ProductField(
    key: 'salaried_category',
    kind: ProductFieldKind.config,
    category: 'salaried_category',
    labelKey: 'salariedCategoryLabel',
    hintKey: 'salariedCategoryHint',
    dependsOnKey: 'employment_type',
    dependsOnValues: ['Salaried'],
  ),
  ProductField(
    key: 'self_employed_category',
    kind: ProductFieldKind.config,
    category: 'self_employed_category',
    labelKey: 'selfEmployedCategoryLabel',
    hintKey: 'selfEmployedCategoryHint',
    dependsOnKey: 'employment_type',
    dependsOnValues: ['Self-Employed'],
  ),
  ProductField(
    key: 'professional_occupation',
    kind: ProductFieldKind.config,
    category: 'professional_occupation',
    detailKey: 'occupation',
    labelKey: 'occupationLabel',
    hintKey: 'occupationHint',
    dependsOnKey: 'self_employed_category',
    dependsOnValues: ['Professional'],
  ),
  ProductField(
    key: 'non_professional_occupation',
    kind: ProductFieldKind.config,
    category: 'non_professional_occupation',
    detailKey: 'occupation',
    labelKey: 'occupationLabel',
    hintKey: 'occupationHint',
    dependsOnKey: 'self_employed_category',
    dependsOnValues: ['Non-Professional / Business Owner'],
  ),
  ProductField(
    key: 'business_constitution',
    kind: ProductFieldKind.config,
    category: 'business_constitution',
    labelKey: 'businessConstitutionLabel',
    hintKey: 'businessConstitutionHint',
    dependsOnKey: 'employment_type',
    dependsOnValues: ['Business Owner'],
  ),
  ProductField(
    key: 'business_vintage',
    kind: ProductFieldKind.text,
    labelKey: 'businessVintageLabel',
    hintKey: 'businessVintageHint',
    required: false,
    dependsOnKey: 'employment_type',
    dependsOnExcludedValues: ['Salaried'],
  ),
  ProductField(
    key: 'annual_turnover',
    kind: ProductFieldKind.number,
    labelKey: 'annualTurnoverLabel',
    hintKey: 'annualTurnoverHint',
    required: false,
    dependsOnKey: 'employment_type',
    dependsOnExcludedValues: ['Salaried'],
  ),
  ProductField(
    key: 'monthly_income',
    kind: ProductFieldKind.number,
    labelKey: 'monthlyIncomeLabel',
    hintKey: 'monthlyIncomeHint',
    dependsOnKey: 'employment_type',
    dependsOnValues: ['Salaried'],
  ),
];

/// Content for each of the five products. Requirement codes not in this map use the
/// generic finance screen instead of the branded product-intake screen.
const productContents = <String, ProductContent>{
  'unsecured_business_loan': ProductContent(
    features: ['quick_approval', 'flexible_tenure', 'competitive_rates', 'minimal_docs'],
    purposes: ['working_capital', 'business_expansion', 'stock_purchase', 'machinery', 'other_business'],
    showBusinessType: true,
    showBusinessDetails: true,
    showNotes: true,
  ),
  'secured_business_loan': ProductContent(
    features: ['higher_amount', 'lower_rates', 'longer_tenure', 'flexible_repayment'],
    purposes: ['working_capital', 'business_expansion', 'stock_purchase', 'machinery', 'other_business'],
    collateralTypes: [
      'residential_property', 'commercial_property', 'industrial_property', 'other_assets',
    ],
    showBusinessType: true,
    showBusinessDetails: true,
    showNotes: true,
  ),
  'loan_against_property': ProductContent(
    features: ['higher_amount', 'attractive_rates', 'longer_tenure', 'flexible_repayment'],
    showNotes: true,
    sections: [
      ProductSection(
        titleKey: 'lapPropertyTypeTitle',
        subtitleKey: 'lapPropertyTypeSubtitle',
        fields: [
          ProductField(
            key: 'property_type',
            kind: ProductFieldKind.grid,
            gridCodes: [
              'residential_property', 'commercial_property', 'industrial_property', 'other_property',
            ],
          ),
        ],
      ),
      ProductSection(
        titleKey: 'lapPropertyDetailsTitle',
        subtitleKey: 'lapPropertyDetailsSubtitle',
        fields: [
          ProductField(
            key: 'property_location',
            kind: ProductFieldKind.config,
            category: 'property_location',
            labelKey: 'propertyLocationLabel',
            hintKey: 'propertyLocationHint',
          ),
          ProductField(
            key: 'property_ownership_type',
            kind: ProductFieldKind.config,
            category: 'property_ownership_type',
            labelKey: 'propertyOwnershipLabel',
            hintKey: 'propertyOwnershipHint',
          ),
          ProductField(
            key: 'estimated_property_value',
            kind: ProductFieldKind.number,
            labelKey: 'estimatedValueLabel',
            hintKey: 'estimatedValueHint',
          ),
        ],
      ),
      ProductSection(
        titleKey: 'lapLoanDetailsTitle',
        subtitleKey: 'lapLoanDetailsSubtitle',
        fields: [
          ProductField(
            key: 'loan_tenure',
            kind: ProductFieldKind.config,
            category: 'loan_tenure',
            labelKey: 'loanTenureLabel',
            hintKey: 'loanTenureHint',
          ),
          ProductField(
            key: 'loan_purpose',
            kind: ProductFieldKind.config,
            category: 'loan_purpose',
            labelKey: 'purposeOfLoanLabel',
            hintKey: 'purposeOfLoanHint',
          ),
          ProductField(
            key: 'expected_emi',
            kind: ProductFieldKind.emi,
            labelKey: 'expectedEmiLabel',
            tenureKey: 'loan_tenure',
          ),
        ],
      ),
      ProductSection(
        titleKey: 'ucrApplicantTypeTitle',
        subtitleKey: 'lapBusinessDetailsSubtitle',
        fields: [
          ProductField(
            key: 'employment_type',
            kind: ProductFieldKind.config,
            category: 'employment_type',
            labelKey: 'applicantTypeLabel',
            hintKey: 'applicantTypeHint',
          ),
          ...applicantTypeFields,
        ],
      ),
    ],
  ),
  'home_loan': ProductContent(
    features: ['quick_approval', 'attractive_rates', 'longer_tenure', 'minimal_docs'],
    showNotes: true,
    sections: [
      ProductSection(
        titleKey: 'hlLoanPurposeTitle',
        subtitleKey: 'hlLoanPurposeSubtitle',
        fields: [
          ProductField(
            key: 'loan_purpose',
            kind: ProductFieldKind.grid,
            gridLabels: 'purpose',
            detailKey: 'loan_purpose',
            gridCodes: [
              'home_purchase', 'home_construction', 'home_renovation',
              'home_extension', 'balance_transfer', 'other',
            ],
          ),
        ],
      ),
      ProductSection(
        titleKey: 'lapPropertyDetailsTitle',
        subtitleKey: 'hlPropertyDetailsSubtitle',
        fields: [
          ProductField(
            key: 'home_property_type',
            kind: ProductFieldKind.config,
            category: 'home_property_type',
            detailKey: 'property_type',
            labelKey: 'homePropertyTypeLabel',
            hintKey: 'homePropertyTypeHint',
          ),
          ProductField(
            key: 'property_location',
            kind: ProductFieldKind.config,
            category: 'property_location',
            labelKey: 'propertyLocationLabel',
            hintKey: 'propertyLocationHint',
          ),
          ProductField(
            key: 'property_ownership_type',
            kind: ProductFieldKind.config,
            category: 'property_ownership_type',
            labelKey: 'propertyOwnershipLabel',
            hintKey: 'propertyOwnershipHint',
          ),
          ProductField(
            key: 'estimated_property_value',
            kind: ProductFieldKind.number,
            labelKey: 'estimatedValueLabel',
            hintKey: 'estimatedValueHint',
          ),
        ],
      ),
      ProductSection(
        titleKey: 'lapLoanDetailsTitle',
        subtitleKey: 'hlLoanDetailsSubtitle',
        fields: [
          ProductField(
            key: 'loan_tenure',
            kind: ProductFieldKind.config,
            category: 'loan_tenure',
            labelKey: 'loanTenureLabel',
            hintKey: 'loanTenureHint',
          ),
          ProductField(
            key: 'expected_emi',
            kind: ProductFieldKind.emi,
            labelKey: 'expectedEmiLabel',
            tenureKey: 'loan_tenure',
          ),
        ],
      ),
      ProductSection(
        titleKey: 'ucrApplicantTypeTitle',
        subtitleKey: 'hlApplicantDetailsSubtitle',
        fields: [
          ProductField(
            key: 'employment_type',
            kind: ProductFieldKind.config,
            category: 'employment_type',
            labelKey: 'applicantTypeLabel',
            hintKey: 'applicantTypeHint',
          ),
          ...applicantTypeFields,
          ProductField(
            key: 'personal_details',
            kind: ProductFieldKind.profileSummary,
            labelKey: 'personalDetailsTitle',
          ),
        ],
      ),
      ProductSection(
        titleKey: 'coApplicantTitle',
        subtitleKey: 'coApplicantSubtitle',
        optional: true,
        fields: [
          ProductField(
            key: 'coapplicant_name',
            kind: ProductFieldKind.text,
            detailKey: 'coapplicant_name',
            labelKey: 'coApplicantNameLabel',
            required: false,
          ),
          ProductField(
            key: 'coapplicant_relationship',
            kind: ProductFieldKind.config,
            category: 'coapplicant_relationship',
            detailKey: 'coapplicant_relationship',
            labelKey: 'coApplicantRelationshipLabel',
            hintKey: 'coApplicantRelationshipHint',
            required: false,
          ),
          ProductField(
            key: 'coapplicant_mobile',
            kind: ProductFieldKind.text,
            detailKey: 'coapplicant_mobile',
            labelKey: 'coApplicantMobileLabel',
            required: false,
          ),
        ],
      ),
    ],
  ),
  'used_car_refinance': ProductContent(
    features: ['quick_approval', 'attractive_rates', 'flexible_tenure', 'minimal_docs'],
    showNotes: true,
    sections: [
      ProductSection(
        titleKey: 'lapLoanDetailsTitle',
        subtitleKey: 'ucrLoanDetailsSubtitle',
        fields: [
          ProductField(key: 'amount', kind: ProductFieldKind.amount),
          ProductField(
            key: 'loan_tenure',
            kind: ProductFieldKind.config,
            category: 'loan_tenure',
            labelKey: 'loanTenureLabel',
            hintKey: 'loanTenureHint',
          ),
          ProductField(
            key: 'expected_emi',
            kind: ProductFieldKind.emi,
            labelKey: 'expectedEmiLabel',
            tenureKey: 'loan_tenure',
          ),
        ],
      ),
      ProductSection(
        titleKey: 'ucrVehicleDetailsTitle',
        subtitleKey: 'ucrVehicleDetailsSubtitle',
        fields: [
          ProductField(
            key: 'vehicle_brand',
            kind: ProductFieldKind.config,
            category: 'vehicle_brand',
            detailKey: 'vehicle_brand',
            labelKey: 'vehicleBrandLabel',
            hintKey: 'vehicleBrandHint',
          ),
          ProductField(
            key: 'vehicle_model',
            kind: ProductFieldKind.text,
            detailKey: 'vehicle_model',
            labelKey: 'vehicleModelLabel',
            hintKey: 'vehicleModelHint',
          ),
          ProductField(
            key: 'model_year',
            kind: ProductFieldKind.text,
            numeric: true,
            detailKey: 'model_year',
            labelKey: 'modelYearLabel',
            hintKey: 'modelYearHint',
          ),
          ProductField(
            key: 'registration_number',
            kind: ProductFieldKind.text,
            detailKey: 'registration_number',
            labelKey: 'registrationNumberLabel',
            hintKey: 'registrationNumberHint',
          ),
          ProductField(
            key: 'owner_type',
            kind: ProductFieldKind.config,
            category: 'owner_type',
            detailKey: 'owner_type',
            labelKey: 'ownerTypeLabel',
            hintKey: 'ownerTypeHint',
          ),
          ProductField(
            key: 'on_road_value',
            kind: ProductFieldKind.number,
            detailKey: 'on_road_value',
            labelKey: 'onRoadValueLabel',
            hintKey: 'onRoadValueHint',
          ),
        ],
      ),
      ProductSection(
        titleKey: 'ucrApplicantTypeTitle',
        subtitleKey: 'ucrApplicantTypeSubtitle',
        fields: [
          ProductField(
            key: 'employment_type',
            kind: ProductFieldKind.config,
            category: 'employment_type',
            display: 'cards',
            labelKey: 'applicantTypeLabel',
          ),
          ...applicantTypeFields,
        ],
      ),
      ProductSection(
        titleKey: 'hlApplicantDetailsTitle',
        subtitleKey: 'hlApplicantDetailsSubtitle',
        fields: [
          ProductField(
            key: 'applicant_name',
            kind: ProductFieldKind.text,
            detailKey: 'applicant_name',
            labelKey: 'applicantNameLabel',
            hintKey: 'applicantNameHint',
            prefillKey: 'full_name',
          ),
          ProductField(
            key: 'applicant_mobile',
            kind: ProductFieldKind.text,
            numeric: true,
            detailKey: 'applicant_mobile',
            labelKey: 'applicantMobileLabel',
            hintKey: 'applicantMobileHint',
            prefillKey: 'phone',
          ),
          ProductField(
            key: 'applicant_email',
            kind: ProductFieldKind.text,
            detailKey: 'applicant_email',
            labelKey: 'applicantEmailLabel',
            hintKey: 'applicantEmailHint',
            prefillKey: 'email',
            required: false,
          ),
          ProductField(
            key: 'personal_details',
            kind: ProductFieldKind.profileSummary,
            labelKey: 'personalDetailsTitle',
          ),
        ],
      ),
      ProductSection(
        titleKey: 'coApplicantTitle',
        subtitleKey: 'coApplicantSubtitle',
        optional: true,
        fields: [
          ProductField(
            key: 'coapplicant_name',
            kind: ProductFieldKind.text,
            detailKey: 'coapplicant_name',
            labelKey: 'coApplicantNameLabel',
            required: false,
          ),
          ProductField(
            key: 'coapplicant_relationship',
            kind: ProductFieldKind.config,
            category: 'coapplicant_relationship',
            detailKey: 'coapplicant_relationship',
            labelKey: 'coApplicantRelationshipLabel',
            hintKey: 'coApplicantRelationshipHint',
            required: false,
          ),
          ProductField(
            key: 'coapplicant_mobile',
            kind: ProductFieldKind.text,
            numeric: true,
            detailKey: 'coapplicant_mobile',
            labelKey: 'coApplicantMobileLabel',
            required: false,
          ),
        ],
      ),
    ],
  ),
};

bool isProductRequirement(String code) => productContents.containsKey(code);

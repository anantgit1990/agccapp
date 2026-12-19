import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../../l10n/app_localizations.dart';
import '../../../models/kyc.dart';
import 'validators.dart';

/// All state for the empanelment form (Screen 5). Widgets read and write it; [toJson]
/// produces the body for POST /api/agent/onboarding.
class OnboardingForm extends ChangeNotifier {
  OnboardingForm(this.kyc) {
    panName.text = kyc.name;
  }

  final KycDetails kyc;

  // Section 1: address
  bool _commSameAsAadhaar = true;
  bool get commSameAsAadhaar => _commSameAsAadhaar;
  set commSameAsAadhaar(bool v) => _set(() => _commSameAsAadhaar = v);
  final line1 = TextEditingController();
  final line2 = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  final pincode = TextEditingController();

  // Section 2: professional
  final email = TextEditingController();
  String? natureOfBusiness;

  // Section 3: PAN
  final pan = TextEditingController();
  final panName = TextEditingController();

  // Section 4: entity and GST
  String? _entityType;
  String? get entityType => _entityType;
  set entityType(String? v) => _set(() => _entityType = v);
  bool get needsEntityName =>
      _entityType != null && _entityType != 'individual';
  final entityName = TextEditingController();
  bool _gstRegistered = false;
  bool get gstRegistered => _gstRegistered;
  set gstRegistered(bool v) => _set(() => _gstRegistered = v);
  final gstin = TextEditingController();

  // Section 5: bank
  final account = TextEditingController();
  final accountConfirm = TextEditingController();
  final ifsc = TextEditingController();
  String? bankName;
  IfscDetails? ifscDetails;

  // Section 6: sourcing and verification
  String? primaryProduct;
  final referral = TextEditingController();
  Uint8List? selfie;
  bool tncAccepted = false;

  /// Errors the server returned for specific fields, shown on those fields until edited.
  final Map<String, String> serverErrors = {};

  /// Field keys the form shows; server errors for anything else are shown above the button.
  static const fieldKeys = {
    'comm_address.line1',
    'comm_address.line2',
    'comm_address.city',
    'comm_address.state',
    'comm_address.pincode',
    'email',
    'nature_of_business',
    'pan',
    'pan_name',
    'entity_type',
    'entity_name',
    'gstin',
    'bank_account',
    'bank_name',
    'ifsc',
    'primary_product',
    'referral_code',
  };

  /// Wraps a field's own validator so a server error for [key] takes precedence.
  FormFieldValidator<T> validator<T>(String key, FormFieldValidator<T> local) =>
      (value) => serverErrors[key] ?? local(value);

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }

  Map<String, dynamic> toJson({required String language}) => {
    'kyc_session_id': kyc.sessionId,
    'comm_same_as_aadhaar': commSameAsAadhaar,
    if (!commSameAsAadhaar)
      'comm_address': {
        'line1': line1.text.trim(),
        'line2': line2.text.trim(),
        'city': city.text.trim(),
        'state': state.text.trim(),
        'pincode': pincode.text.trim(),
      },
    'email': email.text.trim(),
    'nature_of_business': natureOfBusiness,
    'pan': compactUpper(pan.text),
    'pan_name': panName.text.trim(),
    'entity_type': entityType,
    if (needsEntityName) 'entity_name': entityName.text.trim(),
    'gst_registered': gstRegistered,
    if (gstRegistered) 'gstin': compactUpper(gstin.text),
    'bank_account': account.text,
    'bank_name': bankName,
    'ifsc': compactUpper(ifsc.text),
    'primary_product': primaryProduct,
    if (referral.text.trim().isNotEmpty)
      'referral_code': compactUpper(referral.text),
    'preferred_language': language,
    'tnc_accepted': tncAccepted,
  };

  @override
  void dispose() {
    for (final c in [
      line1,
      line2,
      city,
      state,
      pincode,
      email,
      pan,
      panName,
      entityName,
      gstin,
      account,
      accountConfirm,
      ifsc,
      referral,
    ]) {
      c.dispose();
    }
    super.dispose();
  }
}

// Dropdown options: API value -> localised label.

List<(String, String)> natureOfBusinessOptions(AppLocalizations l) => [
  ('dsa', l.nobDsa),
  ('self_employed', l.nobSelfEmployed),
  ('salaried', l.nobSalaried),
  ('corporate_connector', l.nobCorporateConnector),
  ('freelancer', l.nobFreelancer),
];

List<(String, String)> entityTypeOptions(AppLocalizations l) => [
  ('individual', l.etIndividual),
  ('proprietorship', l.etProprietorship),
  ('partnership', l.etPartnership),
  ('private_limited', l.etPrivateLimited),
  ('public_limited', l.etPublicLimited),
];

List<(String, String)> sourcingProductOptions(AppLocalizations l) => [
  ('personal_loan', l.spPersonalLoan),
  ('unsecured_business_loan', l.spUnsecuredBusinessLoan),
  ('secured_business_loan', l.spSecuredBusinessLoan),
  ('housing_loan', l.spHousingLoan),
  ('loan_against_property', l.spLoanAgainstProperty),
  ('gold_loan', l.spGoldLoan),
  ('vehicle_loan', l.spVehicleLoan),
];

/// Used when IFSC lookup is unavailable. A bank returned by the lookup is added if missing.
const commonBanks = [
  'State Bank of India',
  'HDFC Bank',
  'ICICI Bank',
  'Axis Bank',
  'Kotak Mahindra Bank',
  'Punjab National Bank',
  'Bank of Baroda',
  'Canara Bank',
  'Union Bank of India',
  'Bank of India',
  'Indian Bank',
  'Central Bank of India',
  'Indian Overseas Bank',
  'UCO Bank',
  'Bank of Maharashtra',
  'Punjab & Sind Bank',
  'IDBI Bank',
  'Yes Bank',
  'IndusInd Bank',
  'IDFC FIRST Bank',
  'Federal Bank',
  'South Indian Bank',
  'Karnataka Bank',
  'Karur Vysya Bank',
  'City Union Bank',
  'RBL Bank',
  'Bandhan Bank',
  'AU Small Finance Bank',
  'Equitas Small Finance Bank',
  'Ujjivan Small Finance Bank',
  'DCB Bank',
  'Tamilnad Mercantile Bank',
  'Jammu & Kashmir Bank',
  'Dhanlaxmi Bank',
  'CSB Bank',
  'Airtel Payments Bank',
  'India Post Payments Bank',
];

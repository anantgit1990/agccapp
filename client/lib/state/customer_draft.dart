import 'package:flutter/foundation.dart';

/// What a new customer entered before signing in (requirement and registration details).
/// Signing in returns the app to its root; the customer home then picks this up and
/// continues the onboarding steps.
class CustomerDraft extends ChangeNotifier {
  String? requirement;
  String? fullName;
  String? email;
  String? city;
  String? applicantType;

  bool get hasRegistration => fullName != null;

  void clear() {
    requirement = fullName = email = city = applicantType = null;
    notifyListeners();
  }
}

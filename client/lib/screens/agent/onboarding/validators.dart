/// Field rules for the empanelment form. They mirror the backend's checks in
/// backend/app/schemas.py and backend/app/kyc.py, so errors show before submitting.
library;

final _pan = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
final _ifsc = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
final _gstin = RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$');
final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');
final _account = RegExp(r'^\d{9,18}$');
final _pincode = RegExp(r'^[1-9][0-9]{5}$');
final _referral = RegExp(r'^[A-Z0-9-]{4,20}$');
final _mobile = RegExp(r'^[6-9]\d{9}$');

String digitsOnly(String v) => v.replaceAll(RegExp(r'\D'), '');
String compactUpper(String v) => v.replaceAll(RegExp(r'\s'), '').toUpperCase();

bool isValidMobile(String v) => _mobile.hasMatch(v);
bool isValidPan(String v) => _pan.hasMatch(compactUpper(v));
bool isValidIfsc(String v) => _ifsc.hasMatch(compactUpper(v));
bool isValidEmail(String v) => _email.hasMatch(v.trim());
bool isValidAccount(String v) => _account.hasMatch(v);
bool isValidPincode(String v) => _pincode.hasMatch(v);
bool isValidReferral(String v) => _referral.hasMatch(compactUpper(v));

bool isValidGstin(String v) {
  final g = compactUpper(v);
  if (!_gstin.hasMatch(g)) return false;
  const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  var total = 0;
  for (var i = 0; i < 14; i++) {
    final product = chars.indexOf(g[i]) * (i.isEven ? 1 : 2);
    total += product ~/ 36 + product % 36;
  }
  return chars[(36 - total % 36) % 36] == g[14];
}

const _d = [
  [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  [1, 2, 3, 4, 0, 6, 7, 8, 9, 5],
  [2, 3, 4, 0, 1, 7, 8, 9, 5, 6],
  [3, 4, 0, 1, 2, 8, 9, 5, 6, 7],
  [4, 0, 1, 2, 3, 9, 5, 6, 7, 8],
  [5, 9, 8, 7, 6, 0, 4, 3, 2, 1],
  [6, 5, 9, 8, 7, 1, 0, 4, 3, 2],
  [7, 6, 5, 9, 8, 2, 1, 0, 4, 3],
  [8, 7, 6, 5, 9, 3, 2, 1, 0, 4],
  [9, 8, 7, 6, 5, 4, 3, 2, 1, 0],
];
const _p = [
  [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  [1, 5, 7, 6, 2, 8, 3, 0, 9, 4],
  [5, 8, 0, 3, 7, 9, 6, 1, 4, 2],
  [8, 9, 1, 6, 0, 4, 3, 5, 2, 7],
  [9, 4, 5, 3, 1, 2, 6, 8, 7, 0],
  [4, 2, 8, 6, 5, 7, 3, 9, 0, 1],
  [2, 7, 9, 3, 8, 0, 6, 4, 1, 5],
  [7, 0, 4, 6, 9, 1, 3, 2, 5, 8],
];

bool _verhoeff(String digits) {
  var c = 0;
  final reversed = digits.split('').reversed.toList();
  for (var i = 0; i < reversed.length; i++) {
    c = _d[c][_p[i % 8][int.parse(reversed[i])]];
  }
  return c == 0;
}

/// 12-digit Aadhaar (never starting with 0 or 1) or 16-digit VID, with a valid checksum.
bool isValidAadhaarOrVid(String v) {
  final d = digitsOnly(v);
  if (d.length == 12) return RegExp(r'^[2-9]').hasMatch(d) && _verhoeff(d);
  if (d.length == 16) return _verhoeff(d);
  return false;
}

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
final _grouped = NumberFormat.decimalPattern('en_IN');
final _date = DateFormat('d MMM yyyy');
final _dateTime = DateFormat('d MMM yyyy, h:mm a');
final _dob = DateFormat('dd-MM-yyyy');

String inr(num value) => _inr.format(value);
String formatDate(DateTime d) => _date.format(d);
String formatDateTime(DateTime d) => _dateTime.format(d);
String formatDob(DateTime d) => _dob.format(d);

/// ₹25L, ₹1.2Cr, ₹85K: for lists and cards where space is short.
String inrCompact(num value) {
  String trim(double v) =>
      v.toStringAsFixed(v >= 10 || v == v.roundToDouble() ? 0 : 1);
  if (value >= 1e7) return '₹${trim(value / 1e7)}Cr';
  if (value >= 1e5) return '₹${trim(value / 1e5)}L';
  if (value >= 1e3) return '₹${trim(value / 1e3)}K';
  return '₹${value.round()}';
}

String fileSize(int bytes) => bytes >= 1 << 20
    ? '${(bytes / (1 << 20)).toStringAsFixed(1)} MB'
    : '${(bytes / 1024).ceil()} KB';

/// Digits only, shown with Indian grouping as the user types: 2500000 -> 25,00,000.
class IndianAmountFormatter extends TextInputFormatter {
  IndianAmountFormatter({this.maxDigits = 12});

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    final text = digits.isEmpty ? '' : _grouped.format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

int? parseAmount(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'\D'), ''));
String groupedAmount(int value) => _grouped.format(value);

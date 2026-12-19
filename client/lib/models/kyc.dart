class KycDetails {
  KycDetails({
    required this.sessionId,
    required this.name,
    required this.dateOfBirth,
    required this.address,
    required this.aadhaarLast4,
    required this.provider,
  });

  final String sessionId;
  final String name;
  final DateTime dateOfBirth;
  final String address;
  final String aadhaarLast4;
  final String provider;

  factory KycDetails.fromJson(Map<String, dynamic> j) => KycDetails(
    sessionId: j['session_id'],
    name: j['name'],
    dateOfBirth: DateTime.parse(j['date_of_birth']),
    address: j['address'],
    aadhaarLast4: j['aadhaar_last4'],
    provider: j['provider'],
  );
}

class IfscDetails {
  IfscDetails({required this.bank, required this.branch, required this.city});

  final String bank;
  final String branch;
  final String city;

  factory IfscDetails.fromJson(Map<String, dynamic> j) => IfscDetails(
    bank: j['bank'] ?? '',
    branch: j['branch'] ?? '',
    city: j['city'] ?? '',
  );
}

class AppUser {
  AppUser({
    required this.id,
    required this.role,
    required this.fullName,
    required this.status,
    this.phone,
    this.email,
    this.staffRole,
  });

  final String id;
  final String role; // customer | agent | staff
  final String fullName;
  final String status; // active | pending | suspended
  final String? phone;
  final String? email;

  /// Team function for staff: sales, credit, verification, operations, collections, management.
  final String? staffRole;

  bool get isPending => status == 'pending';

  String get displayName =>
      fullName.isNotEmpty ? fullName : (phone ?? email ?? 'there');

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'],
    role: j['role'],
    fullName: j['full_name'] ?? '',
    status: j['status'],
    phone: j['phone'],
    email: j['email'],
    staffRole: j['staff_role'],
  );
}

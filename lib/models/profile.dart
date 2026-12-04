enum Role {
  admin('admin', 'Admin'),
  delivery('delivery', 'Delivery (mjini)'),
  shipping('shipping', 'Mikoani (shipping)'),
  staff('staff', 'Mfanyakazi');

  const Role(this.value, this.label);
  final String value;
  final String label;

  static Role parse(String? v) => Role.values.firstWhere((r) => r.value == v, orElse: () => Role.staff);
}

class Profile {
  const Profile({required this.id, required this.fullName, this.phone, required this.role});

  final String id;
  final String fullName;
  final String? phone;
  final Role role;

  String get displayName => fullName.trim().isEmpty ? 'Bila jina' : fullName;
  bool get isAdmin => role == Role.admin;

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        fullName: (m['full_name'] as String?) ?? '',
        phone: m['phone'] as String?,
        role: Role.parse(m['role'] as String?),
      );
}

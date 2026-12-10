class Member {
  const Member({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;

  String get fullName => '$firstName $lastName';

  String get initials =>
      '${firstName.isNotEmpty ? firstName[0].toUpperCase() : ''}'
      '${lastName.isNotEmpty ? lastName[0].toUpperCase() : ''}';

  /// Дані документа без `id`. Email зберігається в нижньому регістрі,
  /// щоб перевірка унікальності не залежала від регістру.
  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
    };
  }

  /// Відновлює модель із документа Firestore, де `id` — це `doc.id`.
  factory Member.fromMap(String id, Map<String, dynamic> map) {
    return Member(
      id: id,
      firstName: (map['firstName'] as String?)?.trim() ?? '',
      lastName: (map['lastName'] as String?)?.trim() ?? '',
      email: (map['email'] as String?)?.trim().toLowerCase() ?? '',
      phone: (map['phone'] as String?)?.trim() ?? '',
    );
  }

  Member copyWith({
    String? id,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
  }) {
    return Member(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }
}

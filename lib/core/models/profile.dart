enum UserRole { teacher, student, parent }

class Profile {
  final String id;
  final UserRole role;
  final String fullName;
  final DateTime createdAt;

  const Profile({
    required this.id,
    required this.role,
    required this.fullName,
    required this.createdAt,
  });

  factory Profile.fromMap(Map<String, dynamic> map) => Profile(
        id: map['id'] as String,
        role: UserRole.values.firstWhere((r) => r.name == map['role']),
        fullName: map['full_name'] as String,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'role': role.name,
        'full_name': fullName,
        'created_at': createdAt.toIso8601String(),
      };
}

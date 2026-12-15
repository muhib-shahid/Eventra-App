class AppProfile {
  final String id;
  final String fullName;
  final String role;
  final String email;

  const AppProfile({
    required this.id,
    required this.fullName,
    required this.role,
    required this.email,
  });

  factory AppProfile.fromMap(Map<String, dynamic> map, String email) {
    return AppProfile(
      id: map['id'] as String,
      fullName: map['full_name'] as String? ?? '',
      role: map['role'] as String,
      email: email,
    );
  }

  bool get isAdmin => role == 'admin';

  bool get isOrganizer => role == 'organizer';

  bool get isUser => role == 'user';
}

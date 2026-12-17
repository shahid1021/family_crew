class UserProfile {
  final String id;
  final String fullName;
  final DateTime dateOfBirth;
  final String avatarUrl;
  final String role;

  UserProfile({
    required this.id,
    required this.fullName,
    required this.dateOfBirth,
    this.avatarUrl = '',
    this.role = 'Family Member',
  });

  int get age {
    final now = DateTime.now();
    int age = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }
    return age;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'dateOfBirth': dateOfBirth.toIso8601String(),
        'avatarUrl': avatarUrl,
        'role': role,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
        dateOfBirth: DateTime.parse(json['dateOfBirth'] as String),
        avatarUrl: json['avatarUrl'] as String? ?? '',
        role: json['role'] as String? ?? 'Family Member',
      );
}


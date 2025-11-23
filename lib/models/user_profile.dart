class UserProfile {
  final int userId;
  String name;
  final String email;
  String? classYear;
  String? college;
  String? bio;
  String? photoUrl;
  String role;

  UserProfile({
    required this.userId,
    required this.name,
    required this.email,
    this.classYear,
    this.college,
    this.bio,
    this.photoUrl,
    this.role = 'USER',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['user_id'] as int,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      classYear: json['class_year'],
      college: json['college'],
      bio: json['bio'],
      photoUrl: json['photo_url'],
      role: json['role'] ?? 'USER',
    );
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'name': name,
      'class_year': classYear,
      'college': college,
      'bio': bio,
      'photo_url': photoUrl,
    };
  }
}

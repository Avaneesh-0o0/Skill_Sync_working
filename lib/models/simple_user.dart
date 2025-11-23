class SimpleUser {
  final int userId;
  final String name;
  final String email;
  final String? classYear;
  final String? college;
  final String? photoUrl;

  SimpleUser({
    required this.userId,
    required this.name,
    required this.email,
    this.classYear,
    this.college,
    this.photoUrl,
  });

  factory SimpleUser.fromJson(Map<String, dynamic> json) {
    return SimpleUser(
      userId: json['user_id'] as int,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      classYear: json['class_year'],
      college: json['college'],
      photoUrl: json['photo_url'],
    );
  }
}

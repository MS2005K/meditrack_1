/// The signed-in user (Firebase identity + MySQL profile fields).
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.emailVerified,
    required this.createdAt,
    this.phone,
    this.bio,
  });

  final String uid;
  final String name;
  final String email;
  final bool emailVerified;
  final DateTime createdAt;
  final String? phone;
  final String? bio;

  AppUser copyWith({
    String? name,
    String? phone,
    String? bio,
    bool? emailVerified,
  }) =>
      AppUser(
        uid: uid,
        name: name ?? this.name,
        email: email,
        emailVerified: emailVerified ?? this.emailVerified,
        createdAt: createdAt,
        phone: phone ?? this.phone,
        bio: bio ?? this.bio,
      );

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        uid: json['firebase_uid'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        emailVerified: json['email_verified'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
        phone: json['phone'] as String?,
        bio: json['bio'] as String?,
      );
}

import 'enums.dart';

/// `users` collection (owner: Ibrahim).
class AppUser {
  final String uid;
  final UserRole role;
  final String name;
  final String phone;
  final String? photoUrl;
  final String language; // 'en' | 'ar'
  final bool isAdmin;

  const AppUser({
    required this.uid,
    required this.role,
    required this.name,
    required this.phone,
    this.photoUrl,
    this.language = 'en',
    this.isAdmin = false,
  });

  /// [clearPhoto] removes the profile photo (a null [photoUrl] means "keep").
  AppUser copyWith({
    String? name,
    String? phone,
    String? photoUrl,
    bool clearPhoto = false,
    String? language,
  }) => AppUser(
        uid: uid,
        role: role,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
        language: language ?? this.language,
        isAdmin: isAdmin,
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'role': role.value,
        'name': name,
        'phone': phone,
        'photoUrl': photoUrl,
        'language': language,
        'isAdmin': isAdmin,
      };

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        uid: m['uid'] as String,
        role: UserRole.fromValue(m['role'] as String),
        name: (m['name'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        photoUrl: m['photoUrl'] as String?,
        language: (m['language'] ?? 'en') as String,
        isAdmin: (m['isAdmin'] ?? false) as bool,
      );
}

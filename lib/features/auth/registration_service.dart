import '../../core/models/models.dart';
import '../../core/users/user_repository.dart';
import 'auth_repository.dart';
import 'registration_validator.dart';

class RegistrationException implements Exception {
  /// Field -> error key, or 'form' -> auth error code.
  final Map<String, String> errors;
  const RegistrationException(this.errors);
  @override
  String toString() => 'RegistrationException($errors)';
}

/// IB-1: register with email/password and pick a role once.
class RegistrationService {
  RegistrationService(this._auth, this._users);
  final AuthRepository _auth;
  final UserRepository _users;

  Future<AppUser> register({
    required String email,
    required String password,
    required String name,
    required String phone,
    required UserRole? role,
    String language = 'en',
  }) async {
    final errors = <String, String>{
      if (RegistrationValidator.email(email) != null) 'email': RegistrationValidator.email(email)!,
      if (RegistrationValidator.password(password) != null) 'password': RegistrationValidator.password(password)!,
      if (RegistrationValidator.name(name) != null) 'name': RegistrationValidator.name(name)!,
      if (RegistrationValidator.phone(phone) != null) 'phone': RegistrationValidator.phone(phone)!,
      if (RegistrationValidator.role(role) != null) 'role': RegistrationValidator.role(role)!,
    };
    if (errors.isNotEmpty) throw RegistrationException(errors);

    final String uid;
    try {
      uid = await _auth.registerWithEmail(email.trim(), password);
    } on AuthException catch (e) {
      throw RegistrationException({'form': e.code});
    }

    final user = AppUser(
      uid: uid,
      role: role!,
      name: name.trim(),
      phone: phone.trim(),
      language: language,
      isAdmin: false,
    );
    await _users.create(user);
    return user;
  }
}

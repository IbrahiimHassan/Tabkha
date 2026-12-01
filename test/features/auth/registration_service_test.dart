import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/auth/registration_service.dart';
import 'package:tabkha/features/auth/registration_validator.dart';

void main() {
  group('RegistrationValidator', () {
    test('email: empty, malformed, valid', () {
      expect(RegistrationValidator.email(''), 'emailRequired');
      expect(RegistrationValidator.email(null), 'emailRequired');
      expect(RegistrationValidator.email('not-an-email'), 'emailInvalid');
      expect(RegistrationValidator.email('a@b'), 'emailInvalid');
      expect(RegistrationValidator.email(' a@b.com '), isNull);
    });

    test('password: required and at least 8 characters', () {
      expect(RegistrationValidator.password(''), 'passwordRequired');
      expect(RegistrationValidator.password('1234567'), 'passwordTooShort');
      expect(RegistrationValidator.password('12345678'), isNull);
    });

    test('confirm password must match', () {
      expect(RegistrationValidator.confirmPassword('abc12345', 'abc12345'), isNull);
      expect(RegistrationValidator.confirmPassword('abc12345', 'abc1234'), 'confirmMismatch');
    });

    test('terms must be accepted', () {
      expect(RegistrationValidator.terms(false), 'termsRequired');
      expect(RegistrationValidator.terms(true), isNull);
    });

    test('name and phone', () {
      expect(RegistrationValidator.name('  '), 'nameRequired');
      expect(RegistrationValidator.name('Sara'), isNull);
      expect(RegistrationValidator.phone(''), 'phoneRequired');
      expect(RegistrationValidator.phone('abc'), 'phoneInvalid');
      expect(RegistrationValidator.phone('+201000000009'), isNull);
    });

    test('role: must be chosen, customer or cook only', () {
      expect(RegistrationValidator.role(null), 'roleRequired');
      expect(RegistrationValidator.role(UserRole.admin), 'roleNotAllowed');
      expect(RegistrationValidator.role(UserRole.customer), isNull);
      expect(RegistrationValidator.role(UserRole.cook), isNull);
    });
  });

  group('RegistrationService', () {
    late MockAuthRepository auth;
    late MockUserRepository users;
    late RegistrationService service;

    setUp(() {
      auth = MockAuthRepository();
      users = MockUserRepository();
      service = RegistrationService(auth, users);
    });

    Future<AppUser> register({String email = 'new@tabkha.com', UserRole? role = UserRole.customer}) =>
        service.register(
          email: email,
          password: 'secret123',
          name: 'New User',
          phone: '+201000000009',
          role: role,
        );

    test('customer registration writes a users document with that role', () async {
      final user = await register();
      final stored = await users.get(user.uid);
      expect(stored, isNotNull);
      expect(stored!.role, UserRole.customer);
      expect(stored.isAdmin, isFalse);
      expect(stored.name, 'New User');
    });

    test('cook registration stores the cook role', () async {
      final user = await register(email: 'cook@tabkha.com', role: UserRole.cook);
      expect((await users.get(user.uid))!.role, UserRole.cook);
    });

    test('invalid input reports every bad field and creates nothing', () async {
      final before = (await users.list()).length;
      await expectLater(
        service.register(email: 'bad', password: '1', name: '', phone: 'x', role: null),
        throwsA(isA<RegistrationException>().having(
          (e) => e.errors.keys.toSet(),
          'fields',
          {'email', 'password', 'name', 'phone', 'role'},
        )),
      );
      expect((await users.list()).length, before);
    });

    test('admin role cannot be chosen at sign-up', () async {
      await expectLater(
        register(role: UserRole.admin),
        throwsA(isA<RegistrationException>().having((e) => e.errors['role'], 'role', 'roleNotAllowed')),
      );
    });

    test('duplicate email is rejected regardless of case', () async {
      await register(email: 'dup@tabkha.com');
      await expectLater(
        register(email: 'DUP@tabkha.com'),
        throwsA(isA<RegistrationException>().having((e) => e.errors['form'], 'form', 'email-already-in-use')),
      );
    });
  });

  group('User profile integrity', () {
    late MockUserRepository users;
    late AppUser customer;

    setUp(() async {
      users = MockUserRepository();
      customer = await RegistrationService(MockAuthRepository(), users).register(
        email: 'a@tabkha.com',
        password: 'secret123',
        name: 'A',
        phone: '+201000000009',
        role: UserRole.customer,
      );
    });

    test('role cannot change after registration', () async {
      final changed = AppUser(uid: customer.uid, role: UserRole.cook, name: 'A', phone: customer.phone);
      await expectLater(users.update(changed), throwsStateError);
      expect((await users.get(customer.uid))!.role, UserRole.customer);
    });

    test('isAdmin cannot be escalated through a profile update', () async {
      final evil = AppUser(uid: customer.uid, role: customer.role, name: 'A', phone: customer.phone, isAdmin: true);
      await expectLater(users.update(evil), throwsStateError);
    });

    test('ordinary profile edits keep the role', () async {
      await users.update(customer.copyWith(name: 'Renamed'));
      final stored = (await users.get(customer.uid))!;
      expect(stored.name, 'Renamed');
      expect(stored.role, UserRole.customer);
    });

    test('AppUser map conversion round-trips', () {
      const u = AppUser(uid: 'u1', role: UserRole.cook, name: 'N', phone: '+2010', language: 'ar');
      final back = AppUser.fromMap(u.toMap());
      expect(back.uid, 'u1');
      expect(back.role, UserRole.cook);
      expect(back.language, 'ar');
      expect(back.isAdmin, isFalse);
    });
  });
}

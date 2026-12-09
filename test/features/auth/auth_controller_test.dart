import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/auth/session.dart';

void main() {
  late MockAuthRepository auth;
  late MockUserRepository users;
  late MockVendorRepository vendors;

  AuthController newController() => AuthController(auth, users, vendors);

  setUp(() {
    auth = MockAuthRepository(seeded: true);
    users = MockUserRepository();
    vendors = MockVendorRepository();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('session restore', () {
    test('starts unknown, then signed out when no session exists', () async {
      final c = newController();
      expect(c.session.status, SessionStatus.unknown);
      await settle();
      expect(c.session.status, SessionStatus.signedOut);
    });

    test('a returning user stays signed in after the app restarts', () async {
      final first = newController();
      await first.login('sara@tabkha.test', 'password123');
      first.dispose(); // app closed

      final second = newController(); // app reopened, same persisted auth
      await settle();
      expect(second.session.status, SessionStatus.signedIn);
      expect(second.session.user!.uid, 'cust_1');
    });

    test('cook session carries the vendor verification status', () async {
      final c = newController();
      await c.login('pending@tabkha.test', 'password123');
      expect(c.session.user!.role, UserRole.cook);
      expect(c.session.vendor!.verificationStatus, VerificationStatus.pending);
    });

    test('cook session updates live when the admin approves the kitchen', () async {
      final c = newController();
      await c.login('pending@tabkha.test', 'password123');
      await vendors.setVerification('cook_pending', VerificationStatus.verified);
      await settle();
      expect(c.session.vendor!.verificationStatus, VerificationStatus.verified);
    });
  });

  group('login', () {
    test('switching directly from a customer to a cook cannot retain the old profile', () async {
      final c = newController();
      addTearDown(c.dispose);
      await c.login('sara@tabkha.test', 'password123');
      await c.login('cook@tabkha.test', 'password123');
      expect(c.session.user!.uid, 'cook_verified');
      expect(c.session.user!.role, UserRole.cook);
      expect(c.session.vendor!.uid, 'cook_verified');
    });
    test('valid credentials sign the user in', () async {
      final c = newController();
      await c.login('  Sara@Tabkha.test ', 'password123');
      expect(c.session.isSignedIn, isTrue);
      expect(c.session.user!.name, 'Sara Ali');
    });

    test('wrong password throws invalid-credential and stays signed out', () async {
      final c = newController();
      await settle();
      await expectLater(
        c.login('sara@tabkha.test', 'wrong-password'),
        throwsA(isA<AuthException>().having((e) => e.code, 'code', 'invalid-credential')),
      );
      expect(c.session.status, SessionStatus.signedOut);
    });

    test('unknown email throws invalid-credential', () async {
      final c = newController();
      await expectLater(
        c.login('nobody@tabkha.test', 'password123'),
        throwsA(isA<AuthException>()),
      );
    });
  });

  group('logout', () {
    test('clears the session and does not restore on restart', () async {
      final c = newController();
      await c.login('sara@tabkha.test', 'password123');
      await c.logout();
      expect(c.session.status, SessionStatus.signedOut);
      expect(c.session.user, isNull);

      final restarted = newController();
      await settle();
      expect(restarted.session.status, SessionStatus.signedOut);
    });
  });

  group('password reset', () {
    test('requests a reset email for a known account', () async {
      final c = newController();
      await c.sendPasswordReset(' sara@tabkha.test ');
      expect(auth.resetRequests, ['sara@tabkha.test']);
    });

    test('unknown email surfaces user-not-found (UI hides it from the user)', () async {
      final c = newController();
      await expectLater(
        c.sendPasswordReset('nobody@tabkha.test'),
        throwsA(isA<AuthException>().having((e) => e.code, 'code', 'user-not-found')),
      );
    });
  });

  group('register through the controller', () {
    test('new customer is signed in immediately', () async {
      final c = newController();
      await settle();
      final user = await c.register(
        email: 'fresh@tabkha.test',
        password: 'secret123',
        name: 'Fresh',
        phone: '+201012345678',
        role: UserRole.customer,
      );
      expect(c.session.isSignedIn, isTrue);
      expect(c.session.user!.uid, user.uid);
    });

    test('new cook has no vendor document yet', () async {
      final c = newController();
      await c.register(
        email: 'newcook@tabkha.test',
        password: 'secret123',
        name: 'New Cook',
        phone: '+201012345678',
        role: UserRole.cook,
      );
      expect(c.session.user!.role, UserRole.cook);
      expect(c.session.vendor, isNull);
    });
  });
}

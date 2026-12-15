import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/services/functions/password_reset_sender.dart';

void main() {
  PasswordResetSender failing(String code) => PasswordResetSender(
        call: (_, _) async => throw FirebaseFunctionsException(message: 'x', code: code),
      );

  Future<String?> codeOf(Future<void> f) async {
    try {
      await f;
      return null;
    } on AuthException catch (e) {
      return e.code;
    }
  }

  test('passes the email and language to the function', () async {
    String? email;
    String? lang;
    await PasswordResetSender(call: (e, l) async {
      email = e;
      lang = l;
    }).send('sara@tabkha.test', lang: 'ar');
    expect(email, 'sara@tabkha.test');
    expect(lang, 'ar');
  });

  test('English is the default language', () async {
    String? lang;
    await PasswordResetSender(call: (_, l) async => lang = l).send('a@b.co');
    expect(lang, 'en');
  });

  test('function errors become the auth codes the screens already understand', () async {
    expect(await codeOf(failing('not-found').send('a@b.co')), 'user-not-found');
    expect(await codeOf(failing('invalid-argument').send('a@b.co')), 'invalid-email');
    expect(await codeOf(failing('resource-exhausted').send('a@b.co')), 'too-many-requests');
    expect(await codeOf(failing('unavailable').send('a@b.co')), 'network-request-failed');
    expect(await codeOf(failing('internal').send('a@b.co')), 'unknown');
  });
}

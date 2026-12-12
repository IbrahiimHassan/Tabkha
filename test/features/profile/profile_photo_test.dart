import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/widgets/user_avatar.dart';

import '../../support/test_app.dart';

Future<TestApp> _openEdit(WidgetTester tester, String email) async {
  final app = await pumpTabkha(tester);
  await loginAs(tester, email);
  await tester.tap(find.byKey(const Key('profile-button')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('profile-edit')));
  await tester.pumpAndSettle();
  return app;
}

Future<void> _pickFromGallery(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('edit-photo')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('source-gallery')));
  await tester.pumpAndSettle();
}

UserAvatar _avatar(WidgetTester tester) =>
    tester.widget<UserAvatar>(find.byKey(const Key('edit-avatar')));

void main() {
  group('profile photo (IB-8)', () {
    testWidgets('a picked photo previews at once but is not uploaded until Save', (tester) async {
      final app = await _openEdit(tester, 'sara@tabkha.test');
      app.picker.queue.add(kTestPhoto);
      expect(find.text('SA'), findsOneWidget);

      await _pickFromGallery(tester);

      expect(_avatar(tester).bytes, kTestPhoto);
      expect(find.text('SA'), findsNothing, reason: 'the photo replaces the initials');
      expect(app.profilePhotos.uploads, isEmpty);
      expect((await app.users.get('cust_1'))!.photoUrl, isNull);
    });

    testWidgets('Save uploads the photo and stores its address on the profile', (tester) async {
      final app = await _openEdit(tester, 'sara@tabkha.test');
      app.picker.queue.add(kTestPhoto);
      await _pickFromGallery(tester);

      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();

      expect(app.profilePhotos.uploads, hasLength(1));
      expect(app.profilePhotos.uploads.single.uid, 'cust_1');
      expect(app.profilePhotos.uploads.single.bytes, kTestPhoto.length);
      expect((await app.users.get('cust_1'))!.photoUrl, 'mock://users/cust_1/profile.jpg');
      expect(find.text('Profile updated'), findsOneWidget);
      expect(app.controller.session.user!.photoUrl, 'mock://users/cust_1/profile.jpg');
    });

    testWidgets('cooks can set a photo too', (tester) async {
      final app = await _openEdit(tester, 'cook@tabkha.test');
      app.picker.queue.add(kTestPhoto);
      await _pickFromGallery(tester);
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      final uid = app.controller.session.user!.uid;
      expect((await app.users.get(uid))!.photoUrl, 'mock://users/$uid/profile.jpg');
    });

    testWidgets('cancelling the picker changes nothing', (tester) async {
      final app = await _openEdit(tester, 'sara@tabkha.test');
      await _pickFromGallery(tester); // queue is empty, so the picker returns null
      expect(_avatar(tester).bytes, isNull);
      expect(find.text('SA'), findsOneWidget);
      expect(app.profilePhotos.uploads, isEmpty);
    });

    testWidgets('a camera that cannot open shows a message and keeps the old photo', (tester) async {
      final app = await _openEdit(tester, 'sara@tabkha.test');
      app.picker.throws = true;
      await _pickFromGallery(tester);
      expect(find.text("We couldn't open the photo. Please try again."), findsOneWidget);
      expect(_avatar(tester).bytes, isNull);
    });

    testWidgets('a failed upload keeps the screen open, saves nothing and says so', (tester) async {
      final app = await _openEdit(tester, 'sara@tabkha.test');
      app.profilePhotos.failing = true;
      app.picker.queue.add(kTestPhoto);
      await _pickFromGallery(tester);
      await tester.enterText(find.byKey(const Key('edit-name')), 'Sara Changed');

      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();

      expect(find.text("We couldn't upload your photo. Check your connection and try again."), findsOneWidget);
      expect(find.byKey(const Key('edit-save')), findsOneWidget, reason: 'still on the edit screen');
      final stored = (await app.users.get('cust_1'))!;
      expect(stored.photoUrl, isNull);
      expect(stored.name, 'Sara Ali', reason: 'nothing is half-saved');

      // Retrying after the connection is back works with the same picked photo.
      app.profilePhotos.failing = false;
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      expect((await app.users.get('cust_1'))!.photoUrl, 'mock://users/cust_1/profile.jpg');
      expect((await app.users.get('cust_1'))!.name, 'Sara Changed');
    });

    testWidgets('a photo can be removed, and the remove button only shows when there is one', (tester) async {
      final app = await pumpTabkha(tester);
      await loginAs(tester, 'sara@tabkha.test');
      await app.controller.updateProfile(name: 'Sara Ali', phone: '+201000000003', photoUrl: 'mock://users/cust_1/profile.jpg');
      await tester.tap(find.byKey(const Key('profile-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-edit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit-photo-remove')), findsOneWidget);

      await tester.tap(find.byKey(const Key('edit-photo-remove')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit-photo-remove')), findsNothing);
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();

      expect((await app.users.get('cust_1'))!.photoUrl, isNull);
      expect(app.profilePhotos.uploads, isEmpty);
    });

    testWidgets('saving other changes keeps the existing photo', (tester) async {
      final app = await pumpTabkha(tester);
      await loginAs(tester, 'sara@tabkha.test');
      await app.controller.updateProfile(name: 'Sara Ali', phone: '+201000000003', photoUrl: 'mock://users/cust_1/profile.jpg');
      await tester.tap(find.byKey(const Key('profile-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-edit')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('edit-name')), 'Sara Hassan');
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();

      final stored = (await app.users.get('cust_1'))!;
      expect(stored.name, 'Sara Hassan');
      expect(stored.photoUrl, 'mock://users/cust_1/profile.jpg');
    });

    testWidgets('a photo address that is not a web link falls back to the initials', (tester) async {
      final app = await pumpTabkha(tester);
      await loginAs(tester, 'sara@tabkha.test');
      await app.controller.updateProfile(name: 'Sara Ali', phone: '+201000000003', photoUrl: 'mock://users/cust_1/profile.jpg');
      await tester.tap(find.byKey(const Key('profile-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-avatar')), findsOneWidget);
      expect(find.text('SA'), findsOneWidget);
    });
  });

  group('AppUser.copyWith photo', () {
    const user = AppUser(uid: 'u', role: UserRole.customer, name: 'A', phone: '1', photoUrl: 'https://x/y.jpg');

    test('keeps the photo by default', () => expect(user.copyWith(name: 'B').photoUrl, 'https://x/y.jpg'));
    test('replaces it', () => expect(user.copyWith(photoUrl: 'https://x/z.jpg').photoUrl, 'https://x/z.jpg'));
    test('clears it', () => expect(user.copyWith(clearPhoto: true).photoUrl, isNull));
  });
}

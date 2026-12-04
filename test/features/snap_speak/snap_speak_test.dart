import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/features/snap_speak/draft_storage.dart';
import 'package:tabkha/features/snap_speak/listing_draft.dart';
import 'package:tabkha/features/snap_speak/listing_service.dart';
import 'package:tabkha/features/snap_speak/snap_speak_controller.dart';

import '../../support/test_app.dart';

Future<TestApp> _openCapture(WidgetTester tester) async {
  final app = await pumpTabkha(tester);
  await loginAs(tester, 'cook@tabkha.test');
  await tester.tap(find.byKey(const Key('my-dishes-button')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('add-dish')));
  await tester.pumpAndSettle();
  return app;
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _addPhoto(WidgetTester tester, TestApp app) async {
  app.picker.queue.add(kTestPhoto);
  await _tap(tester, 'snap-photo-add');
  await tester.tap(find.byKey(const Key('source-camera')));
  await tester.pumpAndSettle();
}

Future<void> _recordVoice(WidgetTester tester) async {
  await _tap(tester, 'voice-record');
  await _tap(tester, 'voice-stop');
}

Future<void> _generate(WidgetTester tester) => _tap(tester, 'snap-generate');

Future<void> _toReview(WidgetTester tester, TestApp app) async {
  await _addPhoto(tester, app);
  await _recordVoice(tester);
  await _generate(tester);
}

String _fieldText(WidgetTester tester, String key) =>
    tester.widget<TextFormField>(find.byKey(Key(key))).controller!.text;

void main() {
  group('entry', () {
    testWidgets('My Dishes has an Add dish button that opens Snap & Speak', (tester) async {
      await _openCapture(tester);
      expect(find.text('Snap & Speak'), findsOneWidget);
      expect(find.byKey(const Key('snap-photo-add')), findsOneWidget);
      expect(find.byKey(const Key('voice-record')), findsOneWidget);
      expect(find.byKey(const Key('snap-text')), findsOneWidget);
    });
  });

  group('capture', () {
    testWidgets('cannot generate without a photo', (tester) async {
      final app = await _openCapture(tester);
      await _generate(tester);
      expect(find.byKey(const Key('snap-photo-error')), findsOneWidget);
      expect(app.listing.generateCalls, isEmpty);
    });

    testWidgets('cannot generate with a photo but no voice or text', (tester) async {
      final app = await _openCapture(tester);
      await _addPhoto(tester, app);
      await _generate(tester);
      expect(find.byKey(const Key('snap-input-error')), findsOneWidget);
      expect(app.listing.generateCalls, isEmpty);
    });

    testWidgets('a photo can be replaced and removed', (tester) async {
      final app = await _openCapture(tester);
      await _addPhoto(tester, app);
      expect(find.byKey(const Key('snap-photo-preview')), findsOneWidget);
      await _tap(tester, 'snap-photo-remove');
      expect(find.byKey(const Key('snap-photo-add')), findsOneWidget);
    });

    testWidgets('recording shows a state, then a ready voice note that can be removed', (tester) async {
      final app = await _openCapture(tester);
      await _tap(tester, 'voice-record');
      expect(find.byKey(const Key('voice-recording')), findsOneWidget);
      expect(app.recorder.recording, isTrue);
      await _tap(tester, 'voice-stop');
      expect(find.byKey(const Key('voice-recorded')), findsOneWidget);
      await _tap(tester, 'voice-remove');
      expect(find.byKey(const Key('voice-recorded')), findsNothing);
    });

    testWidgets('recording stops by itself after 60 seconds', (tester) async {
      final app = await _openCapture(tester);
      await tester.tap(find.byKey(const Key('voice-record')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      expect(app.recorder.recording, isFalse);
      expect(find.byKey(const Key('voice-recorded')), findsOneWidget);
    });

    testWidgets('denied microphone: explains and typed text still works', (tester) async {
      final app = await _openCapture(tester);
      app.recorder.allowed = false;
      await _tap(tester, 'voice-record');
      expect(find.textContaining('Microphone access is off'), findsOneWidget);
      expect(find.byKey(const Key('voice-recording')), findsNothing);

      await _addPhoto(tester, app);
      await tester.enterText(find.byKey(const Key('snap-text')), 'Koshary for two');
      await _generate(tester);
      expect(app.listing.generateCalls.single.voice, isNull);
      expect(app.listing.generateCalls.single.text, 'Koshary for two');
      expect(find.text('Review your listing'), findsOneWidget);
    });

    testWidgets('on-device labels are sent along as hints', (tester) async {
      final app = await _openCapture(tester);
      app.labeler.labels = ['Food', 'Soup', 'Rice'];
      await _addPhoto(tester, app);
      await _recordVoice(tester);
      await _generate(tester);
      expect(app.listing.generateCalls.single.labels, ['Food', 'Soup', 'Rice']);
    });

    testWidgets('if labelling fails, the draft is still created without hints', (tester) async {
      final app = await _openCapture(tester);
      app.labeler.throws = true;
      await _addPhoto(tester, app);
      await _recordVoice(tester);
      await _generate(tester);
      expect(app.listing.generateCalls.single.labels, isEmpty);
      expect(find.text('Review your listing'), findsOneWidget);
    });

    testWidgets('shows a generating state while the draft is being written', (tester) async {
      final app = await _openCapture(tester);
      final gate = Completer<void>();
      app.listing.gate = gate.future;
      await _addPhoto(tester, app);
      await _recordVoice(tester);
      await tester.ensureVisible(find.byKey(const Key('snap-generate')));
      await tester.tap(find.byKey(const Key('snap-generate')));
      await tester.pump();
      expect(find.byKey(const Key('snap-generating')), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Review your listing'), findsOneWidget);
    });

    testWidgets('a failed generation keeps the inputs and can be retried', (tester) async {
      final app = await _openCapture(tester);
      app.listing.failGenerateWith = 'generateFailed';
      await _addPhoto(tester, app);
      await _recordVoice(tester);
      await _generate(tester);
      expect(find.textContaining('could not create the draft'), findsOneWidget);
      expect(find.byKey(const Key('snap-photo-preview')), findsOneWidget);
      expect(find.byKey(const Key('voice-recorded')), findsOneWidget);

      app.listing.failGenerateWith = null;
      await _generate(tester);
      expect(find.text('Review your listing'), findsOneWidget);
    });

    testWidgets('the daily limit gets its own message', (tester) async {
      final app = await _openCapture(tester);
      app.listing.failGenerateWith = 'dailyLimit';
      await _addPhoto(tester, app);
      await _recordVoice(tester);
      await _generate(tester);
      expect(find.textContaining("today's limit"), findsOneWidget);
    });
  });

  group('review and publish', () {
    testWidgets('shows the AI draft, ready to edit, with nothing published yet', (tester) async {
      final app = await _openCapture(tester);
      final before = (await app.dishes.watchByVendor('cook_verified').first).length;
      await _toReview(tester, app);

      expect(_fieldText(tester, 'dish-title-en'), 'Stuffed Vine Leaves');
      expect(_fieldText(tester, 'dish-title-ar'), 'محشي ورق عنب');
      expect(_fieldText(tester, 'dish-price'), '120');
      expect(_fieldText(tester, 'dish-servings'), '4');
      expect(find.textContaining('Drafted by AI'), findsOneWidget);
      expect((await app.dishes.watchByVendor('cook_verified').first).length, before);
    });

    testWidgets('the cook edits the draft, then publishing creates the dish', (tester) async {
      final app = await _openCapture(tester);
      await _toReview(tester, app);
      await tester.enterText(find.byKey(const Key('dish-title-en')), 'Mahshi');
      await tester.enterText(find.byKey(const Key('dish-price')), '95.5');
      await _tap(tester, 'allergen-gluten');
      await _tap(tester, 'review-publish');

      final dishes = await app.dishes.watchByVendor('cook_verified').first;
      final dish = dishes.firstWhere((d) => d.titleEn == 'Mahshi');
      expect(dish.price, 95.5);
      expect(dish.allergens, contains('gluten'));
      expect(dish.vendorId, 'cook_verified');
      expect(dish.vendorVerified, isTrue);
      expect(dish.photoUrl, isNotNull);
      // Back on My Dishes with the new dish in the list.
      expect(find.text('My Dishes'), findsOneWidget);
      expect(find.text('Mahshi'), findsOneWidget);
    });

    testWidgets('an invalid price blocks publishing', (tester) async {
      final app = await _openCapture(tester);
      await _toReview(tester, app);
      await tester.enterText(find.byKey(const Key('dish-price')), '0');
      await _tap(tester, 'review-publish');
      expect(find.text('Enter a price greater than 0'), findsOneWidget);
      final dishes = await app.dishes.watchByVendor('cook_verified').first;
      expect(dishes.where((d) => d.titleEn == 'Stuffed Vine Leaves'), isEmpty);
    });

    testWidgets('a dish needs a name in at least one language', (tester) async {
      final app = await _openCapture(tester);
      await _toReview(tester, app);
      await tester.enterText(find.byKey(const Key('dish-title-en')), '');
      await tester.enterText(find.byKey(const Key('dish-title-ar')), '');
      await _tap(tester, 'review-publish');
      expect(find.byKey(const Key('dish-name-error')), findsOneWidget);
    });

    testWidgets('a failed publish keeps the draft so the cook can retry', (tester) async {
      final app = await _openCapture(tester);
      await _toReview(tester, app);
      app.listing.failPublishWith = 'publishFailed';
      await _tap(tester, 'review-publish');
      expect(find.textContaining('could not publish'), findsOneWidget);
      expect(find.text('Review your listing'), findsOneWidget);

      app.listing.failPublishWith = null;
      await _tap(tester, 'review-publish');
      expect(find.text('My Dishes'), findsOneWidget);
    });

    testWidgets('after publishing, the saved draft is gone', (tester) async {
      final app = await _openCapture(tester);
      await _toReview(tester, app);
      expect(await app.snapStorage.load('cook_verified'), isNotNull);
      await _tap(tester, 'review-publish');
      expect(await app.snapStorage.load('cook_verified'), isNull);
    });
  });

  group('unfinished drafts are kept locally', () {
    testWidgets('leaving after generating keeps photo, text and draft; a restart restores them', (tester) async {
      final app = await _openCapture(tester);
      await _addPhoto(tester, app);
      await tester.enterText(find.byKey(const Key('snap-text')), 'for four');
      await _recordVoice(tester);
      await _generate(tester);
      await tester.enterText(find.byKey(const Key('dish-title-en')), 'My edit');
      await tester.pumpAndSettle();

      final saved = (await app.snapStorage.load('cook_verified'))!;
      expect(saved.text, 'for four');
      expect(saved.draft!.titleEn, 'My edit');

      // "Restart": a brand-new controller over the same storage.
      final c = SnapSpeakController(
        service: app.listing,
        recorder: app.recorder,
        storage: app.snapStorage,
      );
      await c.setUser('cook_verified');
      expect(c.restored, isTrue);
      expect(c.photo, isNotNull);
      expect(c.draft!.titleEn, 'My edit');
      c.dispose();
    });

    testWidgets('the capture screen offers to continue or discard a restored draft', (tester) async {
      final app = await pumpTabkha(tester);
      await app.snapStorage.save(
        'cook_verified',
        SavedSnapDraft(photo: kTestPhoto, text: 'koshary', draft: const ListingDraft(titleEn: 'Saved dish', price: 10)),
      );
      await loginAs(tester, 'cook@tabkha.test');
      await tester.tap(find.byKey(const Key('my-dishes-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-dish')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('draft-restored')), findsOneWidget);
      await _tap(tester, 'draft-resume');
      expect(_fieldText(tester, 'dish-title-en'), 'Saved dish');
    });

    testWidgets('discarding clears the draft and the local copy', (tester) async {
      final app = await pumpTabkha(tester);
      await app.snapStorage.save('cook_verified', SavedSnapDraft(photo: kTestPhoto, text: 'x'));
      await loginAs(tester, 'cook@tabkha.test');
      await tester.tap(find.byKey(const Key('my-dishes-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-dish')));
      await tester.pumpAndSettle();
      await _tap(tester, 'draft-discard');
      expect(find.byKey(const Key('draft-restored')), findsNothing);
      expect(await app.snapStorage.load('cook_verified'), isNull);
    });
  });

  group('SnapSpeakController', () {
    SnapSpeakController make({MockListingService? service, MemorySnapDraftStorage? storage}) {
      return SnapSpeakController(
        service: service ?? MockListingService(MockDishRepository(), uid: () => 'u1'),
        recorder: FakeVoiceRecorder(),
        storage: storage ?? MemorySnapDraftStorage(),
      );
    }

    test('a new photo throws away an AI draft that was written for the old one', () async {
      final c = make();
      await c.setUser('u1');
      c.setPhoto(kTestPhoto);
      c.setText('x');
      await c.generate();
      expect(c.hasDraft, isTrue);
      c.setPhoto(kTestPhoto);
      expect(c.hasDraft, isFalse);
    });

    test('generate is a no-op until there is a photo and a voice note or text', () async {
      final service = MockListingService(MockDishRepository(), uid: () => 'u1');
      final c = make(service: service);
      await c.setUser('u1');
      await c.generate();
      c.setPhoto(kTestPhoto);
      await c.generate();
      expect(service.generateCalls, isEmpty);
      c.setText('   ');
      expect(c.canGenerate, isFalse);
    });

    test('a different user starts fresh and gets their own saved draft', () async {
      final storage = MemorySnapDraftStorage();
      await storage.save('u2', SavedSnapDraft(photo: kTestPhoto, text: 'theirs'));
      final c = make(storage: storage);
      await c.setUser('u1');
      c.setPhoto(kTestPhoto);
      c.setText('mine');
      await c.setUser('u2');
      expect(c.text, 'theirs');
      await c.setUser(null);
      expect(c.photo, isNull);
      expect((await storage.load('u1'))!.text, 'mine');
    });

    test('failures surface as ListingException and keep the inputs', () async {
      final service = MockListingService(MockDishRepository(), uid: () => 'u1')..failGenerateWith = 'dailyLimit';
      final c = make(service: service);
      await c.setUser('u1');
      c.setPhoto(kTestPhoto);
      c.setText('x');
      await expectLater(
        c.generate(),
        throwsA(isA<ListingException>().having((e) => e.key, 'key', 'dailyLimit')),
      );
      expect(c.photo, isNotNull);
      expect(c.generating, isFalse);
    });
  });
}

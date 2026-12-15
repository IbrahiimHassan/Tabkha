import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/features/discovery/widgets/shared_widgets.dart';
import 'package:tabkha/features/dishes/dish_validator.dart';
import 'package:tabkha/features/orders/widgets/stitch_business_widgets.dart';

import '../../support/test_app.dart';

Future<TestApp> _openMyDishes(WidgetTester tester) async {
  final app = await pumpTabkha(tester);
  await loginAs(tester, 'cook@tabkha.test');
  await tester.tap(find.byKey(const Key('my-dishes-button')));
  await tester.pumpAndSettle();
  return app;
}

Future<void> _openEdit(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(Key('dish-card-$id')));
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('dish-save')));
  await tester.tap(find.byKey(const Key('dish-save')));
  await tester.pumpAndSettle();
}

void main() {
  group('my dishes list', () {
    testWidgets('lists only this cook dishes, available or not', (tester) async {
      await _openMyDishes(tester);
      expect(find.text('My Dishes'), findsOneWidget);
      for (final name in ['Stuffed Cabbage', 'Molokhia with Rabbit', 'Koshari', 'Basbousa']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(find.text('Feteer Meshaltet'), findsNothing); // another cook's dish
      expect(find.text('90 EGP'), findsOneWidget);
    });

    testWidgets('shows availability per dish', (tester) async {
      await _openMyDishes(tester);
      expect(tester.widget<Switch>(find.byKey(const Key('dish-switch-dish_1'))).value, isTrue);
      expect(tester.widget<Switch>(find.byKey(const Key('dish-switch-dish_4'))).value, isFalse);
      expect(find.text('Hidden from customers'), findsOneWidget);
    });

    testWidgets('toggling availability saves immediately', (tester) async {
      final app = await _openMyDishes(tester);
      await tester.tap(find.byKey(const Key('dish-switch-dish_1')));
      await tester.pumpAndSettle();
      expect((await app.dishes.get('dish_1'))!.isAvailable, isFalse);
      await tester.tap(find.byKey(const Key('dish-switch-dish_4')));
      await tester.pumpAndSettle();
      expect((await app.dishes.get('dish_4'))!.isAvailable, isTrue);
    });

    testWidgets('a hidden dish disappears from the customer feed', (tester) async {
      final app = await _openMyDishes(tester);
      await tester.tap(find.byKey(const Key('dish-switch-dish_1')));
      await tester.pumpAndSettle();
      final visible = await app.dishes.watchVerifiedDishes().first;
      expect(visible.any((d) => d.id == 'dish_1'), isFalse);
    });

    testWidgets('shows an empty state when the cook has no dishes', (tester) async {
      final app = await pumpTabkha(tester);
      for (final d in SeedData.dishes.where((d) => d.vendorId == SeedData.verifiedCookId)) {
        await app.dishes.delete(d.id);
      }
      await loginAs(tester, 'cook@tabkha.test');
      await tester.tap(find.byKey(const Key('my-dishes-button')));
      await tester.pumpAndSettle();
      expect(find.text('No dishes yet'), findsOneWidget);
    });

    testWidgets('customers do not get a My dishes button', (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'sara@tabkha.test');
      expect(find.byKey(const Key('my-dishes-button')), findsNothing);
    });

    testWidgets('a customer sent to the cook dishes URL is redirected home', (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'sara@tabkha.test');
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/cook/dishes');
      await tester.pumpAndSettle();
      expect(find.text('My Dishes'), findsNothing);
    });
  });

  group('dish photos', () {
    testWidgets('each dish shows its photo, with a placeholder when it has none', (tester) async {
      final app = await pumpTabkha(tester);
      final dish = (await app.dishes.get('dish_1'))!;
      await app.dishes.update(dish.copyWith(photoUrl: 'assets/cart/stuffed_zucchini.jpg'));
      await loginAs(tester, 'cook@tabkha.test');
      await tester.tap(find.byKey(const Key('my-dishes-button')));
      await tester.pumpAndSettle();
      final withPhoto = tester.widget<PhotoThumb>(find.byKey(const Key('dish-photo-dish_1')));
      expect(withPhoto.url, 'assets/cart/stuffed_zucchini.jpg');
      expect(withPhoto.width, 64);
      // A dish with no photo still gets a thumbnail slot (the placeholder).
      expect(find.byKey(const Key('dish-photo-dish_2')), findsOneWidget);
      expect(find.byKey(const Key('dish-edit-photo-dish_1')), findsOneWidget);
    });

    testWidgets('the page has the same header as the other cook pages', (tester) async {
      await _openMyDishes(tester);
      expect(find.byType(StitchBusinessHeader), findsOneWidget);
      expect(find.text('My Dishes'), findsOneWidget);
    });

    testWidgets('the camera button on a card opens the edit page', (tester) async {
      await _openMyDishes(tester);
      await tester.tap(find.byKey(const Key('dish-edit-photo-dish_1')));
      await tester.pumpAndSettle();
      expect(find.text('Edit dish'), findsOneWidget);
      expect(find.byKey(const Key('dish-photo-change')), findsOneWidget);
    });

    testWidgets('changing the photo uploads it and saves the new address on the dish', (tester) async {
      final app = await _openMyDishes(tester);
      await _openEdit(tester, 'dish_1');
      app.picker.queue.add(kTestPhoto);
      await tester.tap(find.byKey(const Key('dish-photo-change')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('source-gallery')));
      await tester.pumpAndSettle();
      // The new photo shows straight away, before saving.
      expect(find.byKey(const Key('dish-photo-new')), findsOneWidget);
      expect(app.profilePhotos.dishUploads, isEmpty);

      await _tapSave(tester);
      expect(app.profilePhotos.dishUploads, hasLength(1));
      expect(app.profilePhotos.dishUploads.single.uid, SeedData.verifiedCookId);
      final d = (await app.dishes.get('dish_1'))!;
      expect(d.photoUrl, startsWith('mock://dishes/${SeedData.verifiedCookId}/'));
      expect(d.titleEn, 'Stuffed Cabbage'); // nothing else changed
    });

    testWidgets('saving without picking a photo keeps the old one and uploads nothing', (tester) async {
      final app = await pumpTabkha(tester);
      final dish = (await app.dishes.get('dish_1'))!;
      await app.dishes.update(dish.copyWith(photoUrl: 'assets/cart/stuffed_zucchini.jpg'));
      await loginAs(tester, 'cook@tabkha.test');
      await tester.tap(find.byKey(const Key('my-dishes-button')));
      await tester.pumpAndSettle();
      await _openEdit(tester, 'dish_1');
      await _tapSave(tester);
      expect(app.profilePhotos.dishUploads, isEmpty);
      expect((await app.dishes.get('dish_1'))!.photoUrl, 'assets/cart/stuffed_zucchini.jpg');
    });

    testWidgets('a failed upload keeps the form open with an error and changes nothing', (tester) async {
      final app = await _openMyDishes(tester);
      await _openEdit(tester, 'dish_1');
      app.profilePhotos.failing = true;
      app.picker.queue.add(kTestPhoto);
      await tester.tap(find.byKey(const Key('dish-photo-change')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('source-gallery')));
      await tester.pumpAndSettle();
      await _tapSave(tester);
      expect(find.text('Edit dish'), findsOneWidget);
      expect(find.text("We couldn't save this dish. Please try again."), findsOneWidget);
      expect((await app.dishes.get('dish_1'))!.photoUrl, isNot(startsWith('mock://')));
    });
  });

  group('edit dish', () {
    testWidgets('opens with the current values', (tester) async {
      await _openMyDishes(tester);
      await _openEdit(tester, 'dish_1');
      expect(find.text('Edit dish'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Stuffed Cabbage'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'محشي كرنب'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, '90'), findsOneWidget);
    });

    testWidgets('saving updates the listing but not owner or verification copy', (tester) async {
      final app = await _openMyDishes(tester);
      await _openEdit(tester, 'dish_1');
      await tester.enterText(find.byKey(const Key('dish-title-en')), 'Cabbage Rolls');
      await tester.enterText(find.byKey(const Key('dish-price')), '95.5');
      await tester.enterText(find.byKey(const Key('dish-servings')), '4');
      await tester.ensureVisible(find.byKey(const Key('dish-available')));
      await tester.tap(find.byKey(const Key('dish-available')));
      await _tapSave(tester);

      final d = (await app.dishes.get('dish_1'))!;
      expect(d.titleEn, 'Cabbage Rolls');
      expect(d.price, 95.5);
      expect(d.servings, 4);
      expect(d.isAvailable, isFalse);
      expect(d.vendorId, SeedData.verifiedCookId);
      expect(d.vendorVerified, isTrue);
      expect(find.text('Dish updated'), findsOneWidget);
      expect(find.text('Cabbage Rolls'), findsOneWidget); // back on the list
    });

    testWidgets('rejects an invalid price, servings and missing names', (tester) async {
      final app = await _openMyDishes(tester);
      await _openEdit(tester, 'dish_1');
      await tester.enterText(find.byKey(const Key('dish-title-en')), '');
      await tester.enterText(find.byKey(const Key('dish-title-ar')), '');
      await tester.enterText(find.byKey(const Key('dish-price')), '0');
      await tester.enterText(find.byKey(const Key('dish-servings')), '0');
      await _tapSave(tester);
      expect(find.text('Enter a dish name in at least one language'), findsOneWidget);
      expect(find.text('Enter a price greater than 0'), findsOneWidget);
      expect(find.text('Enter a whole number of at least 1'), findsOneWidget);
      expect((await app.dishes.get('dish_1'))!.titleEn, 'Stuffed Cabbage');
    });

    testWidgets('one name language is enough', (tester) async {
      final app = await _openMyDishes(tester);
      await _openEdit(tester, 'dish_2'); // has no Arabic description
      await tester.enterText(find.byKey(const Key('dish-title-ar')), '');
      await _tapSave(tester);
      expect((await app.dishes.get('dish_2'))!.titleAr, '');
      expect((await app.dishes.get('dish_2'))!.titleEn, 'Molokhia with Rabbit');
    });

    testWidgets('a cook cannot open another cook dish', (tester) async {
      await _openMyDishes(tester);
      GoRouter.of(tester.element(find.text('My Dishes'))).push('/cook/dishes/dish_5/edit');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dish-not-found')), findsOneWidget);
      expect(find.byKey(const Key('dish-save')), findsNothing);
    });
  });

  group('DishValidator', () {
    test('names: at least one language', () {
      expect(DishValidator.names('', ''), 'dishNameRequired');
      expect(DishValidator.names(' ', ''), 'dishNameRequired');
      expect(DishValidator.names('Koshari', ''), isNull);
      expect(DishValidator.names('', 'كشري'), isNull);
    });

    test('price: positive number', () {
      for (final bad in ['', 'abc', '0', '-5', 'NaN', 'Infinity']) {
        expect(DishValidator.price(bad), 'dishPriceInvalid', reason: bad);
      }
      expect(DishValidator.price('45'), isNull);
      expect(DishValidator.price('45.50'), isNull);
    });

    test('servings: whole number of at least 1', () {
      for (final bad in ['', '0', '-1', '1.5', 'x']) {
        expect(DishValidator.servings(bad), 'dishServingsInvalid', reason: bad);
      }
      expect(DishValidator.servings('1'), isNull);
    });
  });

  group('mock dish repository mirrors the security rules', () {
    test('owner and verification copy cannot be changed', () async {
      final repo = MockDishRepository();
      final d = (await repo.get('dish_1'))!;
      expect(() => repo.update(Dish.fromMap({...d.toMap(), 'vendorVerified': false})), throwsStateError);
      expect(() => repo.update(Dish.fromMap({...d.toMap(), 'vendorId': 'someone'})), throwsStateError);
      await repo.update(d.copyWith(price: 100));
      expect((await repo.get('dish_1'))!.price, 100);
    });
  });
}

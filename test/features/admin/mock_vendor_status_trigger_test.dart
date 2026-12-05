import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/admin/mock_vendor_status_trigger.dart';
import 'package:tabkha/features/discovery/home_filter.dart';
import 'package:tabkha/features/discovery/nearby_cooks_source.dart';

const _hanan = SeedData.pendingCookId; // dish_5, vendorVerified false
const _umm = SeedData.verifiedCookId; // dish_1..4, vendorVerified true

void main() {
  late MockVendorRepository vendors;
  late MockDishRepository dishes;
  late MockVendorStatusTrigger trigger;

  setUp(() {
    vendors = MockVendorRepository();
    dishes = MockDishRepository();
    trigger = MockVendorStatusTrigger(vendors: vendors, dishes: dishes)
      ..start();
  });
  tearDown(() => trigger.dispose());

  Future<void> settle() async {
    // Let the status streams deliver, then wait for the queued syncs.
    await Future<void>.delayed(Duration.zero);
    await trigger.idle;
  }

  Future<Set<bool>> dishFlags(String uid) async =>
      (await dishes.watchByVendor(uid).first)
          .map((d) => d.vendorVerified)
          .toSet();

  test('approve: isVerified and every dish become verified', () async {
    await vendors.setVerification(_hanan, VerificationStatus.verified);
    await settle();
    expect((await vendors.get(_hanan))!.isVerified, isTrue);
    expect(await dishFlags(_hanan), {true});
  });

  test('reject: her dishes are hidden again', () async {
    await vendors.setVerification(_hanan, VerificationStatus.verified);
    await settle();
    await vendors.setVerification(
      _hanan,
      VerificationStatus.rejected,
      rejectionReason: 'Blurry ID',
    );
    await settle();
    expect((await vendors.get(_hanan))!.isVerified, isFalse);
    expect(await dishFlags(_hanan), {false});
  });

  test('suspend: a verified cook\'s dishes are all hidden', () async {
    expect(await dishFlags(_umm), {true});
    await vendors.setVerification(_umm, VerificationStatus.suspended);
    await settle();
    expect((await vendors.get(_umm))!.isVerified, isFalse);
    expect(await dishFlags(_umm), {false});
    expect(
      (await dishes.watchVerifiedDishes().first).where(
        (d) => d.vendorId == _umm,
      ),
      isEmpty,
    );
  });

  test(
    'the cook\'s resubmit (rejected -> pending) keeps her dishes hidden',
    () async {
      await vendors.setVerification(_hanan, VerificationStatus.verified);
      await settle();
      await vendors.setVerification(
        _hanan,
        VerificationStatus.rejected,
        rejectionReason: 'x',
      );
      await vendors.resubmit(_hanan);
      await settle();
      expect(await dishFlags(_hanan), {false});
    },
  );

  test(
    'fixes isVerified when a write left it out of step, like the function',
    () async {
      final v = (await vendors.get(_umm))!;
      await vendors.update(v.copyWith(isVerified: false));
      await settle();
      expect((await vendors.get(_umm))!.isVerified, isTrue);
    },
  );

  test('other cooks are untouched', () async {
    await vendors.setVerification(_hanan, VerificationStatus.verified);
    await settle();
    expect(await dishFlags(_umm), {true});
  });

  test('the live mock nearby source sees an approval immediately', () async {
    final nearby = MockNearbyCooksSource.live(vendors);
    const nasrCity = GeoPoint2(30.0626, 31.33);
    expect((await nearby.fetch(nasrCity, 5)).cooks, isEmpty);
    await vendors.setVerification(_hanan, VerificationStatus.verified);
    final cooks = (await nearby.fetch(nasrCity, 5)).cooks;
    expect(cooks.map((c) => c.vendor.uid), [_hanan]);
  });
}

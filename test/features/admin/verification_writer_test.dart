import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/admin/admin_queue_controller.dart';
import 'package:tabkha/features/admin/verification_writer.dart';

Vendor _v(String uid, String name) => Vendor(
  uid: uid,
  kitchenName: name,
  bio: '',
  address: '',
  geo: const GeoData(lat: 0, lng: 0, geohash: ''),
);

void main() {
  group('verificationUpdate (the Firestore write)', () {
    test('approve writes exactly verificationStatus and rejectionReason', () {
      final u = verificationUpdate(VerificationStatus.verified);
      expect(u.keys.toSet(), {'verificationStatus', 'rejectionReason'});
      expect(u['verificationStatus'], 'verified');
      expect(u['rejectionReason'], isNull);
      expect(
        u.containsKey('isVerified'),
        isFalse,
        reason: 'the trigger owns isVerified',
      );
    });

    test('reject writes the same two fields with the reason', () {
      final u = verificationUpdate(
        VerificationStatus.rejected,
        reason: 'Blurry ID',
      );
      expect(u, {
        'verificationStatus': 'rejected',
        'rejectionReason': 'Blurry ID',
      });
    });

    test(
      'status strings match the trigger (pending/verified/rejected/suspended)',
      () {
        expect(
          VerificationStatus.values.map(
            (s) => verificationUpdate(s)['verificationStatus'],
          ),
          ['pending', 'verified', 'rejected', 'suspended'],
        );
      },
    );

    test('a reason is only kept for rejections', () {
      expect(
        verificationUpdate(
          VerificationStatus.verified,
          reason: 'x',
        )['rejectionReason'],
        isNull,
      );
    });
  });

  group('statusOnlyUpdate (suspend / reinstate)', () {
    test('writes exactly one field', () {
      expect(statusOnlyUpdate(VerificationStatus.suspended), {
        'verificationStatus': 'suspended',
      });
      expect(statusOnlyUpdate(VerificationStatus.verified), {
        'verificationStatus': 'verified',
      });
    });
  });

  group('RepositoryVerificationWriter suspend / reinstate', () {
    test('suspend then reinstate a verified cook', () async {
      final repo = MockVendorRepository();
      final writer = RepositoryVerificationWriter(repo);
      await writer.suspend(SeedData.verifiedCookId);
      var v = (await repo.get(SeedData.verifiedCookId))!;
      expect(v.verificationStatus, VerificationStatus.suspended);
      expect(v.isVerified, isFalse);
      await writer.reinstate(SeedData.verifiedCookId);
      v = (await repo.get(SeedData.verifiedCookId))!;
      expect(v.verificationStatus, VerificationStatus.verified);
      expect(v.isVerified, isTrue);
    });
  });

  group('requireReason', () {
    test('trims and rejects blanks', () {
      expect(requireReason('  Blurry ID  '), 'Blurry ID');
      expect(() => requireReason('   '), throwsArgumentError);
      expect(() => requireReason(''), throwsArgumentError);
    });
  });

  group('RepositoryVerificationWriter (MOCK mode)', () {
    test(
      'approve: verified, reason cleared, isVerified mirrored like the trigger',
      () async {
        final repo = MockVendorRepository();
        await RepositoryVerificationWriter(repo)
            .approve(SeedData.pendingCookId);
        final v = (await repo.get(SeedData.pendingCookId))!;
        expect(v.verificationStatus, VerificationStatus.verified);
        expect(v.isVerified, isTrue);
        expect(v.rejectionReason, isNull);
      },
    );

    test(
      'reject stores the trimmed reason; a blank reason writes nothing',
      () async {
        final repo = MockVendorRepository();
        final writer = RepositoryVerificationWriter(repo);
        await expectLater(
          writer.reject(SeedData.pendingCookId, '  '),
          throwsArgumentError,
        );
        expect(
          (await repo.get(SeedData.pendingCookId))!.verificationStatus,
          VerificationStatus.pending,
        );
        await writer.reject(SeedData.pendingCookId, '  Blurry ID ');
        final v = (await repo.get(SeedData.pendingCookId))!;
        expect(v.verificationStatus, VerificationStatus.rejected);
        expect(v.rejectionReason, 'Blurry ID');
        expect(v.isVerified, isFalse);
      },
    );
  });

  group('filterApplications', () {
    final entries = [
      ApplicationEntry(vendor: _v('z', 'Zed Kitchen')),
      ApplicationEntry(
        vendor: _v('h', 'Hanan Homemade'),
        applicant: const AppUser(
          uid: 'h',
          role: UserRole.cook,
          name: 'Hanan Said',
          phone: '',
        ),
      ),
      ApplicationEntry(vendor: _v('a', 'abla pots')),
    ];

    test('sorts by kitchen name, case-insensitively', () {
      expect(filterApplications(entries, '').map((e) => e.vendor.uid), [
        'a',
        'h',
        'z',
      ]);
    });

    test('searches kitchen and applicant names', () {
      expect(filterApplications(entries, 'ZED').map((e) => e.vendor.uid), [
        'z',
      ]);
      expect(filterApplications(entries, 'said').map((e) => e.vendor.uid), [
        'h',
      ]);
      expect(filterApplications(entries, ' pots ').map((e) => e.vendor.uid), [
        'a',
      ]);
      expect(filterApplications(entries, 'nothing'), isEmpty);
    });
  });
}

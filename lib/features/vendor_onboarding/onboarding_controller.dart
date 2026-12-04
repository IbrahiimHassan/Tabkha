import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/vendors/vendor_repository.dart';
import '../../services/location/geocoding_service.dart';
import '../../services/location/geohash.dart';
import 'onboarding_storage.dart';

const kMaxKitchenPhotos = 5;

/// Outcome of looking up the kitchen address.
enum AddressLookup { found, notFound, failed }

/// Thrown by [OnboardingController.submit]. [key] is localized by the UI.
class OnboardingException implements Exception {
  const OnboardingException(this.key);
  final String key;
  @override
  String toString() => 'OnboardingException($key)';
}

/// Holds the 3-step cook onboarding draft (IB-9) and submits it as a pending
/// application. Lives above the router so the draft survives moving between
/// steps, and is cleared when the signed-in user changes.
class OnboardingController extends ChangeNotifier {
  OnboardingController({
    required VendorRepository vendors,
    required OnboardingStorage storage,
    GeocodingService? geocoder,
  }) : _vendors = vendors, // ignore: prefer_initializing_formals
       _storage = storage, // ignore: prefer_initializing_formals
       _geocoder = geocoder ?? GeocodingService();

  final VendorRepository _vendors;
  final OnboardingStorage _storage;
  final GeocodingService _geocoder;

  String? _uid;
  String kitchenName = '';
  String bio = '';
  String address = '';
  GeoData? _geo;
  String? _geoForAddress; // the address text [_geo] was resolved for
  Uint8List? idPhoto;
  final List<Uint8List> kitchenPhotos = [];
  bool hygienePledge = false;
  bool submitting = false;
  Vendor? _rejected; // the cook's rejected application being corrected

  /// True while a rejected cook is correcting her application (IB-9 resubmit).
  bool get isResubmission => _rejected != null;

  /// Binds the draft to the signed-in user; a different user starts fresh.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    reset();
  }

  void reset() {
    kitchenName = '';
    bio = '';
    address = '';
    _geo = null;
    _geoForAddress = null;
    idPhoto = null;
    kitchenPhotos.clear();
    hygienePledge = false;
    submitting = false;
    _rejected = null;
    notifyListeners();
  }

  /// Called with the cook's vendor whenever her session changes. For a
  /// rejected application the text fields (and the already-resolved location)
  /// are prefilled so she only fixes what the admin objected to. Photos must
  /// be added again. Any other status leaves the draft alone.
  void prefillFrom(Vendor? vendor) {
    final rejected = vendor?.verificationStatus == VerificationStatus.rejected
        ? vendor
        : null;
    if (rejected == null) {
      if (_rejected != null) {
        _rejected = null;
        notifyListeners();
      }
      return;
    }
    final first = _rejected?.uid != rejected.uid;
    _rejected = rejected;
    if (first) {
      kitchenName = rejected.kitchenName;
      bio = rejected.bio;
      address = rejected.address;
      _geo = rejected.geo;
      _geoForAddress = rejected.address;
      idPhoto = null;
      kitchenPhotos.clear();
      hygienePledge = false;
    }
    notifyListeners();
  }

  // ---- step 1: kitchen ----------------------------------------------------

  /// Saves the step-1 text fields. Changing the address invalidates its lookup.
  void setKitchen({
    required String name,
    required String bio,
    required String address,
  }) {
    kitchenName = name.trim();
    this.bio = bio.trim();
    this.address = address.trim();
    if (_geoForAddress != this.address) _geo = null;
    notifyListeners();
  }

  /// Turns the address into lat/lng/geohash (Nominatim). Reuses a previous
  /// lookup of the same address so going back and forth costs nothing.
  Future<AddressLookup> resolveAddress() async {
    if (_geo != null && _geoForAddress == address) return AddressLookup.found;
    try {
      final p = await _geocoder.geocode(address);
      if (p == null) return AddressLookup.notFound;
      _geo = geoDataFor(p.lat, p.lng);
      _geoForAddress = address;
      notifyListeners();
      return AddressLookup.found;
    } catch (_) {
      return AddressLookup.failed;
    }
  }

  // ---- step 2: ID photo ---------------------------------------------------

  void setIdPhoto(Uint8List? bytes) {
    idPhoto = bytes;
    notifyListeners();
  }

  // ---- step 3: kitchen photos + pledge -----------------------------------

  /// Returns false when the 5-photo limit is already reached.
  bool addKitchenPhoto(Uint8List bytes) {
    if (kitchenPhotos.length >= kMaxKitchenPhotos) return false;
    kitchenPhotos.add(bytes);
    notifyListeners();
    return true;
  }

  void removeKitchenPhotoAt(int i) {
    if (i < 0 || i >= kitchenPhotos.length) return;
    kitchenPhotos.removeAt(i);
    notifyListeners();
  }

  void setHygienePledge(bool v) {
    hygienePledge = v;
    notifyListeners();
  }

  // ---- validation ---------------------------------------------------------

  String? get kitchenNameError =>
      kitchenName.isEmpty ? 'kitchenNameRequired' : null;
  String? get addressError => address.isEmpty ? 'addressRequired' : null;
  bool get step1Valid => kitchenNameError == null && addressError == null;
  bool get step2Valid => idPhoto != null;
  bool get step3Valid => kitchenPhotos.isNotEmpty && hygienePledge;

  // ---- submit -------------------------------------------------------------

  /// Uploads the photos, then either creates the vendor as `pending` (new
  /// cook) or, for a rejected cook, updates her application and asks the
  /// server to put it back in the review queue (verificationStatus is
  /// server-owned, see firestore.rules). The session listener then moves the
  /// cook to the "under review" screen.
  Future<void> submit() async {
    final uid = _uid;
    if (uid == null) throw const OnboardingException('notSignedIn');
    if (!step1Valid || _geo == null) {
      throw const OnboardingException('step1Incomplete');
    }
    if (!step2Valid) throw const OnboardingException('idPhotoRequired');
    if (!step3Valid) {
      throw OnboardingException(
        kitchenPhotos.isEmpty
            ? 'kitchenPhotosRequired'
            : 'hygienePledgeRequired',
      );
    }
    if (submitting) return;

    submitting = true;
    notifyListeners();
    try {
      final existing = await _vendors.get(uid);
      if (existing != null &&
          existing.verificationStatus != VerificationStatus.rejected) {
        throw const OnboardingException('alreadySubmitted');
      }
      final idPath = await _storage.uploadIdPhoto(uid, idPhoto!);
      final urls = <String>[];
      for (var i = 0; i < kitchenPhotos.length; i++) {
        urls.add(await _storage.uploadKitchenPhoto(uid, i, kitchenPhotos[i]));
      }
      if (existing == null) {
        await _vendors.create(
          Vendor(
            uid: uid,
            kitchenName: kitchenName,
            bio: bio,
            address: address,
            geo: _geo!,
            // verificationStatus / isVerified keep their defaults: pending, false.
            idPhotoPath: idPath,
            kitchenPhotoUrls: urls,
            hygienePledge: true,
          ),
        );
      } else {
        // Status fields are copied unchanged from the stored document: the
        // rules only let the server change them.
        await _vendors.update(
          existing.copyWith(
            kitchenName: kitchenName,
            bio: bio,
            address: address,
            geo: _geo!,
            idPhotoPath: idPath,
            kitchenPhotoUrls: urls,
            hygienePledge: true,
          ),
        );
        await _vendors.resubmit(uid);
      }
    } finally {
      submitting = false;
      notifyListeners();
    }
  }
}

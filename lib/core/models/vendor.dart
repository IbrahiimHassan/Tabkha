import 'codec.dart';
import 'enums.dart';

class GeoData {
  final double lat;
  final double lng;
  final String geohash;
  const GeoData({required this.lat, required this.lng, required this.geohash});

  Map<String, dynamic> toMap() => {'lat': lat, 'lng': lng, 'geohash': geohash};
  factory GeoData.fromMap(Map<String, dynamic> m) => GeoData(
        lat: readDouble(m['lat']),
        lng: readDouble(m['lng']),
        geohash: (m['geohash'] ?? '') as String,
      );
}

/// `vendors` collection (owner: Ibrahim). Doc id == uid.
class Vendor {
  final String uid;
  final String kitchenName;
  final String bio;
  final String address;
  final GeoData geo;
  final VerificationStatus verificationStatus;
  final bool isVerified;
  final String? rejectionReason;
  final int dailyCapacity;
  final String cutoffTime; // 'HH:mm'

  /// Storage path of the private ID photo (`vendors/{uid}/private/...`).
  /// Only the owner and admins can read the file itself.
  final String? idPhotoPath;

  /// Download URLs of the public kitchen photos.
  final List<String> kitchenPhotoUrls;

  /// The cook accepted the hygiene pledge during onboarding.
  final bool hygienePledge;

  const Vendor({
    required this.uid,
    required this.kitchenName,
    required this.bio,
    required this.address,
    required this.geo,
    this.verificationStatus = VerificationStatus.pending,
    this.isVerified = false,
    this.rejectionReason,
    this.dailyCapacity = 10,
    this.cutoffTime = '18:00',
    this.idPhotoPath,
    this.kitchenPhotoUrls = const [],
    this.hygienePledge = false,
  });

  Vendor copyWith({
    String? kitchenName,
    String? bio,
    String? address,
    GeoData? geo,
    VerificationStatus? verificationStatus,
    bool? isVerified,
    String? rejectionReason,
    int? dailyCapacity,
    String? cutoffTime,
    String? idPhotoPath,
    List<String>? kitchenPhotoUrls,
    bool? hygienePledge,
  }) =>
      Vendor(
        uid: uid,
        kitchenName: kitchenName ?? this.kitchenName,
        bio: bio ?? this.bio,
        address: address ?? this.address,
        geo: geo ?? this.geo,
        verificationStatus: verificationStatus ?? this.verificationStatus,
        isVerified: isVerified ?? this.isVerified,
        rejectionReason: rejectionReason ?? this.rejectionReason,
        dailyCapacity: dailyCapacity ?? this.dailyCapacity,
        cutoffTime: cutoffTime ?? this.cutoffTime,
        idPhotoPath: idPhotoPath ?? this.idPhotoPath,
        kitchenPhotoUrls: kitchenPhotoUrls ?? this.kitchenPhotoUrls,
        hygienePledge: hygienePledge ?? this.hygienePledge,
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'kitchenName': kitchenName,
        'bio': bio,
        'address': address,
        'geo': geo.toMap(),
        'verificationStatus': verificationStatus.value,
        'isVerified': isVerified,
        'rejectionReason': rejectionReason,
        'dailyCapacity': dailyCapacity,
        'cutoffTime': cutoffTime,
        'idPhotoPath': idPhotoPath,
        'kitchenPhotoUrls': kitchenPhotoUrls,
        'hygienePledge': hygienePledge,
      };

  factory Vendor.fromMap(Map<String, dynamic> m) => Vendor(
        uid: m['uid'] as String,
        kitchenName: (m['kitchenName'] ?? '') as String,
        bio: (m['bio'] ?? '') as String,
        address: (m['address'] ?? '') as String,
        geo: GeoData.fromMap(Map<String, dynamic>.from(m['geo'] as Map)),
        verificationStatus: VerificationStatus.fromValue((m['verificationStatus'] ?? 'pending') as String),
        isVerified: (m['isVerified'] ?? false) as bool,
        rejectionReason: m['rejectionReason'] as String?,
        dailyCapacity: readInt(m['dailyCapacity'], 10),
        cutoffTime: (m['cutoffTime'] ?? '18:00') as String,
        idPhotoPath: m['idPhotoPath'] as String?,
        kitchenPhotoUrls: List<String>.from((m['kitchenPhotoUrls'] ?? const []) as List),
        hygienePledge: (m['hygienePledge'] ?? false) as bool,
      );
}

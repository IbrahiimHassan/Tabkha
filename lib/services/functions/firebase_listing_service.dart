import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../features/snap_speak/listing_draft.dart';
import '../../features/snap_speak/listing_service.dart';
import '../../features/snap_speak/voice_recorder.dart';

/// Talks to the generateListing / publishDish Cloud Functions (europe-west1)
/// and uploads the dish photo to `dishes/{uid}/...` (see storage.rules).
class FirebaseListingService implements ListingService {
  FirebaseListingService({
    FirebaseFunctions? functions,
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  }) : _functions = functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1'),
       _storage = storage ?? FirebaseStorage.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFunctions _functions;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  ListingException _map(FirebaseFunctionsException e, String fallback) {
    switch (e.code) {
      case 'resource-exhausted':
        return const ListingException('dailyLimit');
      case 'permission-denied':
        return const ListingException('notVerified');
      default:
        return ListingException(fallback);
    }
  }

  @override
  Future<ListingDraft> generate({
    required Uint8List photo,
    VoiceClip? voice,
    String text = '',
    List<String> labels = const [],
  }) async {
    try {
      final res = await _functions
          .httpsCallable(
            'generateListing',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 90)),
          )
          .call<Map<Object?, Object?>>({
            'imageBase64': base64Encode(photo),
            'imageMime': 'image/jpeg',
            if (voice != null) 'audioBase64': base64Encode(voice.bytes),
            if (voice != null) 'audioMime': voice.mime,
            if (text.trim().isNotEmpty) 'text': text.trim(),
            if (labels.isNotEmpty) 'labels': labels,
          });
      return ListingDraft.fromMap(res.data);
    } on FirebaseFunctionsException catch (e) {
      throw _map(e, 'generateFailed');
    } catch (_) {
      throw const ListingException('generateFailed');
    }
  }

  @override
  Future<String> publish(ListingDraft draft, {required Uint8List photo}) async {
    try {
      final uid = _auth.currentUser!.uid;
      final ref = _storage.ref(
        'dishes/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await ref.putData(photo, SettableMetadata(contentType: 'image/jpeg'));
      final url = await ref.getDownloadURL();
      final res = await _functions.httpsCallable('publishDish').call<Map<Object?, Object?>>({
        ...draft.toMap(),
        'photoUrl': url,
      });
      return res.data['id'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw _map(e, 'publishFailed');
    } catch (_) {
      throw const ListingException('publishFailed');
    }
  }
}

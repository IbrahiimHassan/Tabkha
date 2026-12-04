/// Notification helper stub.
///
/// The real sender lives server-side: functions/src/notify.js (used by the
/// vendor-status trigger). Device tokens are saved by PushTokenRegistrar.
///
/// TODO(blaze): Real FCM sends require the server key / Admin SDK, so they
/// must run from a Cloud Function (needs the Blaze plan). Once Blaze is
/// linked, call [Notifier.notify] from Cloud Functions triggers (e.g. on
/// order status change) instead of from the client. Until then this only logs.
class Notifier {
  const Notifier();

  Future<void> notify({
    required String userId,
    required String title,
    required String body,
    Map<String, String> data = const {},
  }) async {
    // TODO(blaze): replace with a Cloud Function call / FCM send.
    // ignore: avoid_print
    print('[notify stub] to=$userId title=$title body=$body data=$data');
  }
}

Future<void> notify({
  required String userId,
  required String title,
  required String body,
  Map<String, String> data = const {},
}) => const Notifier().notify(
  userId: userId,
  title: title,
  body: body,
  data: data,
);

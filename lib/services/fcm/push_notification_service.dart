import 'package:firebase_messaging/firebase_messaging.dart';

class PushMessage {
  const PushMessage({
    required this.data,
    this.title = '',
    this.body = '',
    this.messageId,
  });
  final Map<String, dynamic> data;
  final String title;
  final String body;
  final String? messageId;
}

abstract class PushNotificationService {
  Stream<PushMessage> get foreground;
  Stream<PushMessage> get opened;
  Future<PushMessage?> initialMessage();
}

class NoopPushNotificationService implements PushNotificationService {
  const NoopPushNotificationService();
  @override
  Stream<PushMessage> get foreground => const Stream.empty();
  @override
  Stream<PushMessage> get opened => const Stream.empty();
  @override
  Future<PushMessage?> initialMessage() async => null;
}

class FirebasePushNotificationService implements PushNotificationService {
  FirebasePushNotificationService([FirebaseMessaging? messaging])
    : _messaging = messaging ?? FirebaseMessaging.instance;
  final FirebaseMessaging _messaging;

  PushMessage _from(RemoteMessage message) => PushMessage(
    data: message.data,
    title: message.notification?.title ?? '',
    body: message.notification?.body ?? '',
    messageId: message.messageId,
  );
  @override
  Stream<PushMessage> get foreground => FirebaseMessaging.onMessage.map(_from);
  @override
  Stream<PushMessage> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map(_from);
  @override
  Future<PushMessage?> initialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _from(message);
  }
}


import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const AndroidNotificationChannel appointmentChannel =
    AndroidNotificationChannel(
  'appointment_updates',
  'Appointment Updates',
  description: 'Appointment confirmations and reminders',
  importance: Importance.high,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp();

  debugPrint(
    'Background message received: ${message.messageId}',
  );
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance =
      NotificationService._();

  final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    // Request notification permission.
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      'Notification permission: ${settings.authorizationStatus}',
    );

    // Initialize local notifications.
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
      ),
      onDidReceiveNotificationResponse: (response) {
        debugPrint(
          'Notification tapped: ${response.payload}',
        );
      },
    );

    // Create the Android notification channel.
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      appointmentChannel,
    );

    // Receive messages while the app is open.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint(
        'Foreground message received: ${message.messageId}',
      );

      _showForegroundNotification(message);
    });

    // Handle notification taps when the app is in the background.
    FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        debugPrint(
          'Push notification opened: ${message.messageId}',
        );
      },
    );

    // Handle a notification that opens a terminated app.
    final initialMessage = await _messaging.getInitialMessage();

    if (initialMessage != null) {
      debugPrint(
        'App opened from notification: ${initialMessage.messageId}',
      );
    }

    // Register with Firebase Messaging.
    await _messaging.register();

    // Report the registration token.
    _messaging.onRegistered.listen((token) {
      debugPrint('FCM device token: $token');
    });
  }

  Future<void> _showForegroundNotification(
    RemoteMessage message,
  ) async {
    final notification = message.notification;

    if (notification == null) {
      debugPrint(
        'Received a data-only message: ${message.data}',
      );
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'appointment_updates',
        'Appointment Updates',
        channelDescription:
            'Appointment confirmations and reminders',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
      ),
    );

    await _localNotifications.show(
      id: message.hashCode,
      title: notification.title ?? 'MediConnect',
      body: notification.body ??
          'You have an appointment update.',
      notificationDetails: details,
      payload: message.data.toString(),
    );
  }
}

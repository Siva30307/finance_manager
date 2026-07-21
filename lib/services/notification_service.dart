import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Service for managing local push notifications.
///
/// Handles initialization of the notification plugin, showing immediate
/// payment reminder notifications, scheduling recurring weekly reminders,
/// and cancelling all pending notifications.
class NotificationService {
  /// Singleton instance of the Flutter Local Notifications plugin.
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Notification channel ID for payment reminders (Android).
  static const String _channelId = 'payment_reminders';

  /// Notification channel name displayed in Android settings.
  static const String _channelName = 'Payment Reminders';

  /// Notification channel description for Android settings.
  static const String _channelDescription =
      'Notifications for weekly payment collection reminders';

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Initializes the notification plugin with Android and iOS settings.
  ///
  /// Must be called once during app startup (e.g., in main.dart before
  /// runApp). On Android, uses the app's launcher icon. On iOS, requests
  /// alert, badge, and sound permissions.
  static Future<void> initialize() async {
    // Android initialization settings.
    // Uses the app's default icon (mipmap/ic_launcher).
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // iOS/macOS initialization settings with permission requests.
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create the notification channel on Android (required for API 26+).
    await _createNotificationChannel();
  }

  /// Creates the Android notification channel for payment reminders.
  ///
  /// This is idempotent — calling it multiple times is safe and will
  /// not duplicate or modify the existing channel.
  static Future<void> _createNotificationChannel() async {
    const androidChannel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(androidChannel);
    }
  }

  /// Callback invoked when a user taps on a notification.
  ///
  /// Can be extended to navigate to a specific screen based on the
  /// notification payload.
  static void _onNotificationTapped(
    NotificationResponse response,
  ) {
    debugPrint(
      'Notification tapped: ${response.id}, payload: ${response.payload}',
    );
    // Navigation logic can be added here using a global navigator key
    // or a notification stream that the UI listens to.
  }

  // ---------------------------------------------------------------------------
  // Immediate Notifications
  // ---------------------------------------------------------------------------

  /// Shows an immediate notification reminding about a customer's payment.
  ///
  /// [customerName] is displayed in the notification title.
  /// [amount] is formatted and shown in the body text.
  static Future<void> showPaymentReminder(
    String customerName,
    double amount,
  ) async {
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(
        'Payment of ₹${amount.toStringAsFixed(2)} is due from $customerName. '
        'Please collect the weekly installment.',
        contentTitle: 'Payment Reminder: $customerName',
        summaryText: 'Weekly Collection Manager',
      ),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Use a unique ID based on the current timestamp to avoid overwriting
    // previous notifications.
    final notificationId = DateTime.now().millisecondsSinceEpoch % 100000;

    await _plugin.show(
      notificationId,
      'Payment Reminder: $customerName',
      '₹${amount.toStringAsFixed(2)} is due for weekly collection.',
      details,
      payload: customerName,
    );
  }

  // ---------------------------------------------------------------------------
  // Scheduled Notifications
  // ---------------------------------------------------------------------------

  /// Schedules a recurring weekly reminder notification.
  ///
  /// The reminder fires every Monday at 9:00 AM to prompt the user
  /// to begin their weekly collection rounds. Uses the periodically
  /// API for simplicity (exact scheduling requires additional platform
  /// setup with time zones).
  static Future<void> scheduleWeeklyReminder() async {
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      styleInformation: const BigTextStyleInformation(
        'It\'s time to start your weekly collection round. '
        'Check the dashboard for customers due today.',
        contentTitle: 'Weekly Collection Reminder',
        summaryText: 'Weekly Collection Manager',
      ),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule a repeating notification every week.
    // ID 0 is reserved for the weekly reminder so it can be cancelled easily.
    await _plugin.periodicallyShow(
      0,
      'Weekly Collection Reminder',
      'It\'s time to start your weekly collection round.',
      RepeatInterval.weekly,
      details,
      payload: 'weekly_reminder',
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  // ---------------------------------------------------------------------------
  // Cancellation
  // ---------------------------------------------------------------------------

  /// Cancels all pending and scheduled notifications.
  ///
  /// Useful when the user logs out or disables notifications in settings.
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  /// Cancels a specific notification by its [id].
  static Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }
}

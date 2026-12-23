import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Local notifications, as an interface so tests can replace them.
abstract interface class Reminders {
  /// Throws [RemindersUnavailable] when this device cannot or may not remind.
  Future<void> prepare();

  /// Replaces any earlier reminder with the same [id].
  Future<void> schedule(
    int id, {
    required String title,
    required String body,
    required DateTime at,
  });

  Future<void> cancel(int id);
  Future<void> cancelAll();
}

/// The [message] is shown to the person and sent to the agent.
class RemindersUnavailable implements Exception {
  const RemindersUnavailable(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Converts a conference time to a real moment.
///
/// Without a (valid) time zone, the conference is assumed to be local.
DateTime toMoment(DateTime wallClock, String? timeZone) {
  final DateTime(:year, :month, :day, :hour, :minute) = wallClock;
  if (timeZone != null) {
    if (tz.timeZoneDatabase.locations.isEmpty) tz_data.initializeTimeZones();
    final location = tz.timeZoneDatabase.locations[timeZone];
    if (location != null) {
      return tz.TZDateTime(location, year, month, day, hour, minute);
    }
  }
  return DateTime(year, month, day, hour, minute);
}

class LocalReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static bool get _supported =>
      !kIsWeb &&
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  Future<void> _initialize() async {
    if (_initialized) return;
    const darwin = DarwinInitializationSettings(
      // Asked in [prepare] instead, when the person wants a reminder.
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_reminder'),
        iOS: darwin,
        macOS: darwin,
      ),
    );
    _initialized = true;
  }

  @override
  Future<void> prepare() async {
    if (!_supported) {
      throw const RemindersUnavailable(
        'This platform cannot schedule notifications. '
        'Use the Android, iOS or macOS app.',
      );
    }
    await _initialize();
    final allowed = switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission(),
      TargetPlatform.iOS =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true),
      _ =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true),
    };
    if (allowed != true) {
      throw const RemindersUnavailable(
        'Notifications are turned off for Lanyard in the system settings.',
      );
    }
  }

  @override
  Future<void> schedule(
    int id, {
    required String title,
    required String body,
    required DateTime at,
  }) => _plugin.zonedSchedule(
    id: id,
    title: title,
    body: body,
    scheduledDate: tz.TZDateTime.from(at, tz.UTC),
    // Can be up to an hour late. Exact alarms need one more permission.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'talks',
        'Talk reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    ),
  );

  @override
  Future<void> cancel(int id) async {
    if (!_supported) return;
    await _initialize();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    if (!_supported) return;
    await _initialize();
    await _plugin.cancelAll();
  }
}

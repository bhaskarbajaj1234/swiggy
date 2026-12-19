import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/logger/app_logger.dart';
import '../models/scheduled_meal.dart';

/// Wraps `flutter_local_notifications` for evening-before meal reminders.
/// Gracefully degrades on environments where notifications are unavailable
/// (e.g. widget tests or denied permissions).
class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(android: android, iOS: ios),
      );
      _initialized = true;
    } catch (e) {
      AppLogger.warn('Notifications', 'Init skipped: $e');
    }
  }

  Future<void> scheduleEveningReminder(ScheduledMeal meal) async {
    await initialize();
    if (!_initialized) return;
    try {
      final eveningBefore = DateTime(
        meal.scheduledAt.year,
        meal.scheduledAt.month,
        meal.scheduledAt.day - 1,
        20,
        0,
      );
      if (eveningBefore.isBefore(DateTime.now())) return;
      final tzTime = tz.TZDateTime.from(eveningBefore, tz.local);
      await _plugin.zonedSchedule(
        meal.id.hashCode & 0x7fffffff,
        'Tomorrow\'s ${meal.slot.label.toLowerCase()} is locked in',
        '${meal.itemName} from ${meal.kitchenName}. Tap to swap or skip before cutoff.',
        tzTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'stay_reminders',
            'Meal Reminders',
            channelDescription: 'Evening-before reminders for scheduled meals',
            importance: Importance.defaultImportance,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      AppLogger.warn('Notifications', 'Could not schedule reminder: $e');
    }
  }

  Future<void> cancelReminder(String mealId) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(mealId.hashCode & 0x7fffffff);
    } catch (e) {
      AppLogger.warn('Notifications', 'Could not cancel reminder: $e');
    }
  }
}

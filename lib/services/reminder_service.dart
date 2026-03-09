import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import '../models/activity.dart';

/// Service for managing activity reminders using local notifications
class ReminderService {
  static final ReminderService _instance = ReminderService._internal();
  factory ReminderService() => _instance;
  ReminderService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Initialize the reminder service
  Future<void> init() async {
    if (_initialized) return;

    try {
      // Initialize timezone data
      tz.initializeTimeZones();
      // Set local timezone (you might want to get this from device settings)
      tz.setLocalLocation(tz.getLocation('Africa/Douala')); // Default timezone

      // Android initialization settings
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      // iOS initialization settings
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Request permissions for Android 13+
      if (await _notifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false) {
        if (kDebugMode) {
          debugPrint('✅ Notification permissions granted');
        }
      }

      _initialized = true;

      if (kDebugMode) {
        debugPrint('📅 Reminder Service initialized');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Error initializing Reminder Service: $e');
      }
    }
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    if (kDebugMode) {
      debugPrint('📅 Notification tapped: ${response.payload}');
    }
    // You can navigate to activities page here if needed
  }

  /// Schedule a reminder for an activity
  Future<bool> scheduleReminder(Activity activity) async {
    if (!_initialized) {
      await init();
    }

    try {
      // Cancel existing reminder for this activity
      await cancelReminder(activity.id);

      // Schedule based on activity type
      if (activity.type == ActivityType.prayerRecall && activity.isActive) {
        // Schedule daily reminder at reminder time
        if (activity.reminderTime != null) {
          return await _scheduleDailyReminder(activity);
        }
      } else if (activity.type == ActivityType.onlinePrayer) {
        // Schedule reminder for meeting date (15 minutes before)
        if (activity.meetingDate != null) {
          return await _scheduleMeetingReminder(activity);
        }
      } else if (activity.scheduledAt != null) {
        // Schedule reminder for scheduled activities (1 hour before)
        return await _scheduleScheduledActivityReminder(activity);
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Error scheduling reminder: $e');
      }
      return false;
    }
  }

  /// Schedule daily reminder for prayer recall
  Future<bool> _scheduleDailyReminder(Activity activity) async {
    try {
      if (activity.reminderTime == null) return false;

      // Parse reminder time (HH:mm format)
      final timeParts = activity.reminderTime!.split(':');
      if (timeParts.length != 2) return false;

      final hour = int.tryParse(timeParts[0]);
      final minute = int.tryParse(timeParts[1]);

      if (hour == null || minute == null) return false;

      // Schedule for today first, then it will repeat daily
      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );

      // If time has passed today, schedule for tomorrow
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      final androidDetails = AndroidNotificationDetails(
        'activity_reminders',
        'Activity Reminders',
        channelDescription: 'Reminders for church activities',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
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

      // Schedule notification
      await _notifications.zonedSchedule(
        _getNotificationId(activity.id),
        activity.title,
        activity.content,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // Repeat daily
        payload: activity.id,
      );

      if (kDebugMode) {
        debugPrint(
          '✅ Scheduled daily reminder for activity ${activity.id} at ${activity.reminderTime}',
        );
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Error scheduling daily reminder: $e');
      }
      return false;
    }
  }

  /// Schedule reminder for online prayer meeting (15 minutes before)
  Future<bool> _scheduleMeetingReminder(Activity activity) async {
    try {
      if (activity.meetingDate == null) return false;

      // Schedule reminder 15 minutes before meeting
      final reminderTime = activity.meetingDate!.subtract(
        const Duration(minutes: 15),
      );

      // Don't schedule if reminder time has passed
      if (reminderTime.isBefore(DateTime.now())) {
        return false;
      }

      final scheduledDate = tz.TZDateTime.from(reminderTime, tz.local);

      final androidDetails = AndroidNotificationDetails(
        'activity_reminders',
        'Activity Reminders',
        channelDescription: 'Reminders for church activities',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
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

      await _notifications.zonedSchedule(
        _getNotificationId(activity.id),
        activity.title,
        'Meeting starts in 15 minutes${activity.meetingLink != null ? '\n${activity.meetingLink}' : ''}',
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: activity.id,
      );

      if (kDebugMode) {
        debugPrint(
          '✅ Scheduled meeting reminder for activity ${activity.id} at ${reminderTime.toIso8601String()}',
        );
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Error scheduling meeting reminder: $e');
      }
      return false;
    }
  }

  /// Schedule reminder for scheduled activities (1 hour before)
  Future<bool> _scheduleScheduledActivityReminder(Activity activity) async {
    try {
      if (activity.scheduledAt == null) return false;

      // Schedule reminder 1 hour before scheduled time
      final reminderTime = activity.scheduledAt!.subtract(
        const Duration(hours: 1),
      );

      // Don't schedule if reminder time has passed
      if (reminderTime.isBefore(DateTime.now())) {
        return false;
      }

      final scheduledDate = tz.TZDateTime.from(reminderTime, tz.local);

      final androidDetails = AndroidNotificationDetails(
        'activity_reminders',
        'Activity Reminders',
        channelDescription: 'Reminders for church activities',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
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

      await _notifications.zonedSchedule(
        _getNotificationId(activity.id),
        activity.title,
        activity.content,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: activity.id,
      );

      if (kDebugMode) {
        debugPrint(
          '✅ Scheduled reminder for activity ${activity.id} at ${reminderTime.toIso8601String()}',
        );
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Error scheduling activity reminder: $e');
      }
      return false;
    }
  }

  /// Cancel reminder for an activity
  Future<void> cancelReminder(String activityId) async {
    try {
      await _notifications.cancel(_getNotificationId(activityId));
      if (kDebugMode) {
        debugPrint('📅 Cancelled reminder for activity $activityId');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Error cancelling reminder: $e');
      }
    }
  }

  /// Cancel all reminders
  Future<void> cancelAllReminders() async {
    try {
      await _notifications.cancelAll();
      if (kDebugMode) {
        debugPrint('📅 Cancelled all reminders');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Error cancelling all reminders: $e');
      }
    }
  }

  /// Schedule reminders for all activities
  Future<void> scheduleRemindersForActivities(List<Activity> activities) async {
    if (!_initialized) {
      await init();
    }

    for (final activity in activities) {
      await scheduleReminder(activity);
    }

    if (kDebugMode) {
      debugPrint('📅 Scheduled reminders for ${activities.length} activities');
    }
  }

  /// Get notification ID from activity ID (convert to int)
  int _getNotificationId(String activityId) {
    // Use hash code of activity ID to get a consistent int
    return activityId.hashCode.abs() % 2147483647; // Max int32
  }
}

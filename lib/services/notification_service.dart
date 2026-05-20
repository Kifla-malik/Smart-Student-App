import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/subject_model.dart';

// Conditional import: dart:html on web, stub on mobile/desktop.
import '_notif_web_stub.dart'
    if (dart.library.html) '_notif_web_impl.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // Bump this version whenever channel settings change — Android permanently
  // locks a channel's sound/importance after first creation.
  static const _channelId = 'class_reminders_v3';
  static const _channelName = 'Class Reminders';

  static const _androidDetails = AndroidNotificationDetails(
    _channelId,
    _channelName,
    channelDescription: 'Reminds you 5 minutes before a class starts',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
  );

  static const _iosDetails = DarwinNotificationDetails(
    presentAlert: true,
    presentSound: true,
    presentBadge: true,
  );

  static const _details =
      NotificationDetails(android: _androidDetails, iOS: _iosDetails);

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> init() async {
    if (kIsWeb) return; // Web uses browser Notification API — no init needed.

    tz.initializeTimeZones();
    final localTz = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTz));

    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
      ),
    );

    // Delete stale channels so Android recreates them with correct settings.
    await _android?.deleteNotificationChannel('class_reminders');
    await _android?.deleteNotificationChannel('class_reminders_v2');
    await _android?.deleteNotificationChannel('class_reminders_v3');

    await _android?.requestNotificationsPermission();
  }

  /// Returns null on success, or an error string on failure.
  static Future<String?> sendTestNotification(SubjectModel subject) async {
    final body = subject.room.isNotEmpty
        ? '${subject.name} starts in 5 min • ${subject.room}'
        : '${subject.name} starts in 5 minutes';

    if (kIsWeb) {
      return showWebNotification('📚 Class Starting Soon!', body);
    }

    final enabled = await _android?.areNotificationsEnabled() ?? true;
    if (!enabled) {
      final granted =
          await _android?.requestNotificationsPermission() ?? false;
      if (!granted) {
        return 'Notification permission is blocked.\n\n'
            'Go to: Settings → Apps → Smart Student → Notifications → Enable';
      }
    }

    await _plugin.show(999999, '📚 Class Starting Soon!', body, _details);
    return null;
  }

  static Future<void> scheduleClassReminders(SubjectModel subject) async {
    if (kIsWeb) return; // Web uses a periodic check instead — no scheduling.
    if (subject.classDays.isEmpty || subject.classTime.isEmpty) return;

    await cancelSubjectReminders(subject.id);

    final parts = subject.classTime.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final totalMinutes = hour * 60 + minute - 5;
    final reminderHour = (totalMinutes ~/ 60).clamp(0, 23);
    final reminderMinute = (totalMinutes % 60).clamp(0, 59);

    for (final day in subject.classDays) {
      final id = _notifId(subject.id, day);
      final scheduled =
          _nextInstanceOfDayAndTime(day, reminderHour, reminderMinute);
      final body = subject.room.isNotEmpty
          ? '${subject.name} starts in 5 min • ${subject.room}'
          : '${subject.name} starts in 5 minutes';

      try {
        await _plugin.zonedSchedule(
          id,
          '📚 Class Starting Soon!',
          body,
          scheduled,
          _details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (_) {
        await _plugin.zonedSchedule(
          id,
          '📚 Class Starting Soon!',
          body,
          scheduled,
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }
  }

  static Future<void> cancelSubjectReminders(String subjectId) async {
    if (kIsWeb) return;
    for (int day = 1; day <= 7; day++) {
      await _plugin.cancel(_notifId(subjectId, day));
    }
  }

  static int _notifId(String subjectId, int day) =>
      (subjectId.hashCode.abs() % 9999999) * 10 + day;

  static tz.TZDateTime _nextInstanceOfDayAndTime(
      int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var candidate =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    while (candidate.weekday != weekday || candidate.isBefore(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }
}

/// Web-only background checker. Runs a timer every 30 s while the app is open
/// and fires a browser notification 5 minutes before each scheduled class.
class WebReminderService {
  static Timer? _timer;
  static StreamSubscription<List<SubjectModel>>? _sub;
  static List<SubjectModel> _subjects = [];

  static final _alarmController =
      StreamController<Map<String, String>>.broadcast();
  static Stream<Map<String, String>> get alarmStream =>
      _alarmController.stream;

  // Tracks which subject+day combos have already been notified today so we
  // don't spam the user if the 5-min window spans multiple timer ticks.
  static final Set<String> _firedKeys = {};

  static void start(Stream<List<SubjectModel>> subjectsStream) {
    if (!kIsWeb) return;

    // Keep subjects list in sync with Firestore.
    _sub?.cancel();
    _sub = subjectsStream.listen((list) => _subjects = list);

    // Check every 30 seconds for precision.
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tick());

    // Also check right away in case the user opens the app close to class time.
    _tick();
  }

  static void stop() {
    _timer?.cancel();
    _sub?.cancel();
    _timer = null;
    _sub = null;
    _subjects = [];
    _firedKeys.clear();
    stopAlarmLoop(); // stop any currently ringing alarm
  }

  static void _tick() {
    final now = DateTime.now();

    // Clear yesterday's fired keys so they work again tomorrow.
    final todayPrefix = '${now.year}${now.month.toString().padLeft(2,'0')}${now.day.toString().padLeft(2,'0')}';
    _firedKeys.removeWhere((k) => !k.startsWith(todayPrefix));

    for (final subject in _subjects) {
      if (subject.classDays.isEmpty || subject.classTime.isEmpty) continue;
      if (!subject.classDays.contains(now.weekday)) continue;

      final parts = subject.classTime.split(':');
      final classHour = int.parse(parts[0]);
      final classMinute = int.parse(parts[1]);

      final classAt = DateTime(now.year, now.month, now.day, classHour, classMinute);
      final remindAt = classAt.subtract(const Duration(minutes: 5));

      // Fire if we are inside the [remindAt, remindAt + 2 min) window.
      if (now.isAfter(remindAt) &&
          now.isBefore(remindAt.add(const Duration(minutes: 2)))) {
        final key = '${todayPrefix}_${subject.id}';
        if (!_firedKeys.contains(key)) {
          _firedKeys.add(key);
          final body = subject.room.isNotEmpty
              ? '${subject.name} starts in 5 min • ${subject.room}'
              : '${subject.name} starts in 5 minutes';
          const title = '📚 Class Starting Soon!';
          startAlarmLoop(title, body); // browser notification (when tab not focused)
          _alarmController.add({'title': title, 'body': body}); // in-app dialog
        }
      }
    }
  }
}

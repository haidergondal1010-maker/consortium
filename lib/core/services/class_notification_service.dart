import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:consortium/core/services/timetable_service.dart';
import 'package:consortium/core/services/user_profile_service.dart';

class ClassNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static bool _syncing = false;

  static Future<void> initialize() async {
    if (_initialized)
    {
      return;
    }
    tzdata.initializeTimeZones();
    try {
      final localZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localZone.identifier));
    } catch (_) {
      // UTC is a safe fallback; normal device builds should return the IANA zone.
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
    const android = AndroidInitializationSettings('consortium_notification');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _initialized = true;
  }

  static Future<bool> requestPermissions() async {
    await initialize();
    var granted = true;
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      granted = await android?.requestNotificationsPermission() ?? true;
      if (granted) {
        // Exact-alarm access is optional. If the OS declines it, reminders use
        // Android's inexact idle-aware scheduler instead of failing silently.
        await android?.requestExactAlarmsPermission();
      }
    } else if (Platform.isIOS) {
      granted =
          await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          true;
    }
    return granted;
  }

  static Future<void> syncForCurrentUser() async {
    if (_syncing)
    {
      return;
    }
    _syncing = true;
    try {
      await initialize();
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        await _plugin.cancelAll();
        return;
      }
      final profile = await UserProfileService.getMyProfile();
      final enabled = profile['classNotificationsEnabled'] == true;
      final role = (profile['role'] ?? '').toString().toLowerCase();
      if (!enabled || (role != 'student' && role != 'teacher')) {
        await _plugin.cancelAll();
        return;
      }
      final lead =
          (profile['classNotificationLeadMinutes'] as num?)?.toInt() ?? 15;
      await scheduleEntries(
        await TimetableService.forCurrentUser(),
        leadMinutes: [5, 10, 15, 20, 25, 30].contains(lead) ? lead : 15,
      );
    } finally {
      _syncing = false;
    }
  }

  static int _stableId(String value) {
    var hash = 2166136261;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  static int? _minuteOfDay(dynamic value) {
    final parts = (value ?? '').toString().split(':');
    if (parts.length != 2)
    {
      return null;
    }
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }

  static Future<void> scheduleEntries(
    List<Map<String, dynamic>> entries, {
    required int leadMinutes,
  }) async {
    await initialize();
    await _plugin.cancelAll();
    if (entries.isEmpty)
    {
      return;
    }

    final now = DateTime.now();
    final exactAllowed =
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.canScheduleExactNotifications() ??
        false;
    final scheduleMode = exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'class_reminders',
        'Class reminders',
        channelDescription: 'Reminders before your scheduled classes.',
        importance: Importance.high,
        priority: Priority.high,
        icon: 'consortium_notification',
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );

    for (final entry in entries) {
      final weekday =
          TimetableService.days.indexWhere(
            (day) =>
                day.toLowerCase() ==
                TimetableService.normalizeDay(entry['day']),
          ) +
          1;
      final start = _minuteOfDay(entry['startTime']);
      if (weekday <= 0 || start == null)
      {
        continue;
      }
      var daysAhead = (weekday - now.weekday + 7) % 7;
      var classDate = DateTime(
        now.year,
        now.month,
        now.day + daysAhead,
        start ~/ 60,
        start % 60,
      );
      if (!classDate.isAfter(now)) {
        classDate = classDate.add(const Duration(days: 7));
      }
      final reminder = classDate.subtract(Duration(minutes: leadMinutes));
      if (!reminder.isAfter(now))
      {
        continue;
      }
      final subject = (entry['courseTitle'] ?? entry['courseCode'] ?? 'Class')
          .toString();
      final room = (entry['room'] ?? '').toString();
      final session = (entry['session'] ?? '').toString();
      final parts = <String>[
        subject,
        if (session.isNotEmpty) session,
        if (room.isNotEmpty) 'Room $room',
      ];
      final identifier =
          '${entry['id'] ?? entry['courseCode']}_${entry['day']}_${entry['startTime']}';
      await _plugin.zonedSchedule(
        _stableId(identifier),
        'Upcoming class in $leadMinutes minutes',
        parts.join(' • '),
        tz.TZDateTime.from(reminder, tz.local),
        details,
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }
}

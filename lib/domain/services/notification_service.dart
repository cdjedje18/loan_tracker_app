import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../entities/loan.dart';
import '../enums/loan_status.dart';

class NotificationService {
  NotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  Future<void> initialize() async {
    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  Future<void> scheduleDueReminders(List<Loan> loans) async {
    await _plugin.cancelAll();

    for (final loan in loans.where((l) => l.status != LoanStatus.completed)) {
      final due = loan.endDate;
      final reminders = <Duration>[
        const Duration(days: 7),
        const Duration(days: 3),
        const Duration(days: 1),
      ];

      for (final offset in reminders) {
        final scheduleAt = due.subtract(offset);
        if (scheduleAt.isAfter(DateTime.now())) {
          await _plugin.zonedSchedule(
            _notificationId(loan.id ?? 0, offset.inDays),
            'Loan due reminder',
            'Loan #${loan.id ?? '-'} is due in ${offset.inDays} day(s).',
            tz.TZDateTime.from(scheduleAt, tz.local),
            _details,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        }
      }

      if (due.isBefore(DateTime.now())) {
        final nextMorning = DateTime.now().add(const Duration(days: 1));
        final scheduled = DateTime(
          nextMorning.year,
          nextMorning.month,
          nextMorning.day,
          9,
        );
        await _plugin.zonedSchedule(
          _notificationId(loan.id ?? 0, 99),
          'Overdue loan',
          'Loan #${loan.id ?? '-'} is overdue and requires follow-up.',
          tz.TZDateTime.from(scheduled, tz.local),
          _details,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    }
  }

  int _notificationId(int loanId, int type) => (loanId * 10) + type;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'loan_tracker_due_channel',
      'Loan Due Alerts',
      channelDescription: 'Reminders for due and overdue loans',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );
}

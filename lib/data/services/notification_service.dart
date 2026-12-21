import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/medication.dart';
import 'storage_service.dart';

/// Action IDs shared across Android and iOS notification buttons.
class AlarmActionIds {
  static const String categoryId = 'pill_reminder_alarm_category';
  static const String markTaken = 'ACTION_MARK_TAKEN';
  static const String snooze10 = 'ACTION_SNOOZE_10';
  static const String skipDose = 'ACTION_SKIP_DOSE';
}

/// Payload emitted when the user taps a notification or one of its action buttons.
class AlarmNotificationEvent {
  const AlarmNotificationEvent({
    required this.medicationId,
    this.actionId,
    this.notificationId,
  });

  final String medicationId;
  final String? actionId;
  final int? notificationId;
}

/// Background notification action entry point (required by flutter_local_notifications).
/// Persists "Sim, já tomei!" / "Não vou tomar" directly into [SharedPreferences]
/// and handles "Adiar 10m" even when the main UI isolate is closed or terminated.
@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  await handleBackgroundNotificationAction(response);
}

/// Extracted helper so background action persistence can also be unit-tested cleanly.
Future<void> handleBackgroundNotificationAction(
  NotificationResponse response, {
  StorageService? storageService,
  AlarmScheduler? scheduler,
}) async {
  final payload = response.payload;
  if (payload == null || payload.isEmpty) return;

  try {
    final decoded = jsonDecode(payload) as Map<String, dynamic>;
    final medId = decoded['medicationId'] as String?;
    if (medId == null || medId.isEmpty) return;

    final storage = storageService ?? StorageService();
    final now = DateTime.now();

    if (response.actionId == AlarmActionIds.markTaken) {
      await storage.recordDoseStatus(
        medicationId: medId,
        date: now,
        status: DoseStatus.taken,
      );
      return;
    }

    if (response.actionId == AlarmActionIds.skipDose) {
      await storage.recordDoseStatus(
        medicationId: medId,
        date: now,
        status: DoseStatus.skipped,
      );
      return;
    }

    if (response.actionId == AlarmActionIds.snooze10) {
      final meds = await storage.loadMedications();
      Medication? target;
      for (final m in meds) {
        if (m.id == medId) {
          target = m;
          break;
        }
      }
      if (target != null) {
        final alarmScheduler = scheduler ?? NotificationService();
        await alarmScheduler.initialize();
        await alarmScheduler.scheduleSnooze(
          target,
          delay: const Duration(minutes: 10),
        );
      }
    }
  } catch (e) {
    debugPrint('Background alarm action failed: $e');
  }
}

/// Abstract contract for scheduling/cancelling OS-level alarms (allows clean unit testing).
abstract class AlarmScheduler {
  Stream<AlarmNotificationEvent> get events;
  Future<void> initialize();
  AlarmNotificationEvent? consumePendingLaunchEvent();
  Future<AlarmNotificationEvent?> findActiveRingingAlarm(
    List<Medication> medications,
  );
  Future<bool> requestPermissions();
  Future<void> scheduleMedicationAlarms(Medication medication);
  Future<void> rescheduleRecurringOnly(Medication medication);
  Future<void> cancelMedicationAlarms(Medication medication);
  Future<void> cancelAllAlarms();
  Future<void> scheduleSnooze(Medication medication, {Duration delay});
  Future<void> showInstantTestAlarm(Medication medication);
  Future<void> silenceActiveNotification(int notificationId);
  Future<void> syncAll(List<Medication> medications);
}

/// Real cross-platform (Android & iOS) notification and continuous-ringing alarm scheduler.
class NotificationService implements AlarmScheduler {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  // Channel 1: continuous looping alarm (FLAG_INSISTENT + alarm audio stream)
  static const _alarmChannelId = 'pill_reminder_alarm_ring_v2';
  static const _alarmChannelName = 'Alarmes de Remédios';
  static const _alarmChannelDescription =
      'Toca continuamente no canal de alarme até você confirmar a dose';

  // Channel 2: standard notification only (single gentle ping)
  static const _notifChannelId = 'pill_reminder_gentle_notif_v1';
  static const _notifChannelName = 'Notificações de Remédios';
  static const _notifChannelDescription =
      'Notificação simples no horário do remédio (sem alarme contínuo)';

  /// Android Notification.FLAG_INSISTENT (0x00000004): loops alarm audio & vibration continuously.
  static const int _flagInsistent = 4;

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<AlarmNotificationEvent> _eventsController =
      StreamController<AlarmNotificationEvent>.broadcast();

  bool _initialized = false;
  AlarmNotificationEvent? _pendingLaunchEvent;

  @override
  Stream<AlarmNotificationEvent> get events => _eventsController.stream;

  @override
  AlarmNotificationEvent? consumePendingLaunchEvent() {
    final pending = _pendingLaunchEvent;
    _pendingLaunchEvent = null;
    return pending;
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final localTz = await FlutterTimezone.getLocalTimezone()
          .timeout(const Duration(seconds: 3));
      tz.setLocalLocation(tz.getLocation(localTz.identifier));
    } catch (e) {
      debugPrint('Fallback to UTC timezone: $e');
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    final darwinCategories = <DarwinNotificationCategory>[
      DarwinNotificationCategory(
        AlarmActionIds.categoryId,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(
            AlarmActionIds.markTaken,
            'Sim, já tomei!',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
          DarwinNotificationAction.plain(
            AlarmActionIds.snooze10,
            'Adiar 10m',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
          DarwinNotificationAction.plain(
            AlarmActionIds.skipDose,
            'Não vou tomar',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.destructive,
              DarwinNotificationActionOption.foreground,
            },
          ),
        ],
      ),
    ];

    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: darwinCategories,
    );

    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _handleResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    // Capture cold-start notification tap into _pendingLaunchEvent so it is NEVER
    // dropped before MedicationViewModel finishes loading medications.
    try {
      final launchDetails = await _plugin
          .getNotificationAppLaunchDetails()
          .timeout(const Duration(seconds: 3));
      if (launchDetails != null &&
          launchDetails.didNotificationLaunchApp &&
          launchDetails.notificationResponse != null) {
        _pendingLaunchEvent =
            _parseResponse(launchDetails.notificationResponse!);
      }
    } catch (e) {
      debugPrint('Failed to inspect launch notification details: $e');
    }

    _initialized = true;
  }

  AlarmNotificationEvent? _parseResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload) as Map<String, dynamic>;
      final medId = decoded['medicationId'] as String?;
      if (medId != null && medId.isNotEmpty) {
        return AlarmNotificationEvent(
          medicationId: medId,
          actionId: response.actionId,
          notificationId: response.id,
        );
      }
    } catch (e) {
      debugPrint('Failed to parse alarm payload: $e');
    }
    return null;
  }

  void _handleResponse(NotificationResponse response) {
    final event = _parseResponse(response);
    if (event != null) {
      _eventsController.add(event);
    }
  }

  @override
  Future<bool> requestPermissions() async {
    bool granted = true;

    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final notifGranted = await android.requestNotificationsPermission();
        await android.requestExactAlarmsPermission();
        granted = notifGranted ?? true;
      }

      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final iosGranted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        granted = iosGranted ?? true;
      }
    } catch (e) {
      debugPrint('Permission request error: $e');
    }

    return granted;
  }

  NotificationDetails _buildNotificationDetails(Medication medication) {
    const actions = <AndroidNotificationAction>[
      AndroidNotificationAction(
        AlarmActionIds.markTaken,
        'Sim, já tomei!',
        showsUserInterface: true,
        cancelNotification: true,
      ),
      AndroidNotificationAction(
        AlarmActionIds.snooze10,
        'Adiar 10m',
        showsUserInterface: true,
        cancelNotification: true,
      ),
      AndroidNotificationAction(
        AlarmActionIds.skipDose,
        'Não vou tomar',
        showsUserInterface: true,
        cancelNotification: true,
      ),
    ];

    final AndroidNotificationDetails androidDetails;
    final DarwinNotificationDetails iosDetails;

    if (medication.ringLikeAlarm) {
      // Full continuous ringing alarm mode
      androidDetails = AndroidNotificationDetails(
        _alarmChannelId,
        _alarmChannelName,
        channelDescription: _alarmChannelDescription,
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        ongoing: true,
        autoCancel: true,
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('gentle_alarm'),
        enableVibration: true,
        vibrationPattern: Int64List.fromList(<int>[0, 700, 400, 700, 400]),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        additionalFlags: Int32List.fromList(<int>[_flagInsistent]),
        actions: actions,
      );
      iosDetails = const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'gentle_alarm.wav',
        interruptionLevel: InterruptionLevel.timeSensitive,
        categoryIdentifier: AlarmActionIds.categoryId,
      );
    } else {
      // Standard notification only (single default ping, no looping alarm)
      androidDetails = const AndroidNotificationDetails(
        _notifChannelId,
        _notifChannelName,
        channelDescription: _notifChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        autoCancel: true,
        playSound: true,
        enableVibration: true,
        actions: actions,
      );
      iosDetails = const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.active,
        categoryIdentifier: AlarmActionIds.categoryId,
      );
    }

    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  String _payloadFor(Medication medication) =>
      jsonEncode({'medicationId': medication.id});

  tz.TZDateTime _nextInstanceOfWeekdayAndTime(
    int weekday,
    int hour,
    int minute,
  ) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<void> _zonedScheduleSafe({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required String payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: matchDateTimeComponents,
        payload: payload,
      );
    } catch (e) {
      // Graceful fallback if exact alarm permission was revoked on Android 14+.
      debugPrint('Exact alarm failed ($e), falling back to inexact schedule');
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: matchDateTimeComponents,
        payload: payload,
      );
    }
  }

  @override
  Future<void> cancelMedicationAlarms(Medication medication) async {
    final base = medication.notificationBaseId;
    for (int i = 1; i <= 9; i++) {
      await _plugin.cancel(id: base + i);
    }
  }

  @override
  Future<void> cancelAllAlarms() async {
    if (!_initialized) await initialize();
    await _plugin.cancelAll();
  }

  @override
  Future<void> silenceActiveNotification(int notificationId) async {
    try {
      await _plugin.cancel(id: notificationId);
    } catch (e) {
      debugPrint('Failed to silence active notification $notificationId: $e');
    }
  }

  /// Inspects currently active OS notifications (Android & iOS) to detect an
  /// alarm that just fired via full-screen intent even without a user tap.
  @override
  Future<AlarmNotificationEvent?> findActiveRingingAlarm(
    List<Medication> medications,
  ) async {
    if (medications.isEmpty) return null;
    try {
      final active = await _plugin
          .getActiveNotifications()
          .timeout(const Duration(seconds: 2));
      for (final notif in active) {
        final id = notif.id;
        if (id != null) {
          for (final med in medications) {
            final base = med.notificationBaseId;
            if (id >= base + 1 && id <= base + 9) {
              return AlarmNotificationEvent(
                medicationId: med.id,
                notificationId: id,
              );
            }
          }
        }
        final payload = notif.payload;
        if (payload != null && payload.isNotEmpty) {
          final decoded = jsonDecode(payload) as Map<String, dynamic>;
          final medId = decoded['medicationId'] as String?;
          if (medId != null && medications.any((m) => m.id == medId)) {
            return AlarmNotificationEvent(
              medicationId: medId,
              notificationId: id,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Active notification lookup unavailable: $e');
    }
    return null;
  }

  @override
  Future<void> scheduleMedicationAlarms(Medication medication) async {
    if (!_initialized) await initialize();
    await cancelMedicationAlarms(medication);
    await _scheduleWithoutCancelling(medication);
  }

  /// Restores future weekly recurring alarms without cancelling any active snooze (+8).
  @override
  Future<void> rescheduleRecurringOnly(Medication medication) async {
    if (!_initialized) await initialize();
    await _scheduleWithoutCancelling(medication);
  }

  Future<void> _scheduleWithoutCancelling(Medication medication) async {
    if (!medication.enabled || medication.weekdays.isEmpty) return;

    final details = _buildNotificationDetails(medication);
    final payload = _payloadFor(medication);
    final base = medication.notificationBaseId;

    for (final weekday in medication.weekdays) {
      final scheduledDate = _nextInstanceOfWeekdayAndTime(
        weekday,
        medication.hour,
        medication.minute,
      );
      await _zonedScheduleSafe(
        id: base + weekday,
        title: 'Hora do remédio: ${medication.name}',
        body: '${medication.dosage} • Toque para confirmar no calendário',
        scheduledDate: scheduledDate,
        notificationDetails: details,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: payload,
      );
    }
  }

  @override
  Future<void> scheduleSnooze(
    Medication medication, {
    Duration delay = const Duration(minutes: 10),
  }) async {
    if (!_initialized) await initialize();
    final snoozeTime = tz.TZDateTime.now(tz.local).add(delay);
    await _zonedScheduleSafe(
      id: medication.notificationBaseId + 8,
      title: 'Lembrete adiado: ${medication.name}',
      body: '${medication.dosage} • Hora de tomar seu remédio!',
      scheduledDate: snoozeTime,
      notificationDetails: _buildNotificationDetails(medication),
      payload: _payloadFor(medication),
    );
  }

  @override
  Future<void> showInstantTestAlarm(Medication medication) async {
    if (!_initialized) await initialize();
    await _plugin.show(
      id: medication.notificationBaseId + 9,
      title: 'Hora do remédio: ${medication.name}',
      body: '${medication.dosage} • Toque para confirmar no calendário',
      notificationDetails: _buildNotificationDetails(medication),
      payload: _payloadFor(medication),
    );
  }

  /// Wipes ALL OS-scheduled notifications first so stale/orphaned alarms from
  /// deleted medications or earlier builds can NEVER fire again, then schedules
  /// only the user's current active medications.
  @override
  Future<void> syncAll(List<Medication> medications) async {
    if (!_initialized) await initialize();
    await _plugin.cancelAll();
    for (final med in medications) {
      await _scheduleWithoutCancelling(med);
    }
  }
}

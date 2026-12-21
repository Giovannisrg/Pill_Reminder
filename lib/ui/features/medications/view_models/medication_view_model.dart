import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/medication_repository.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../domain/models/medication.dart';
import '../../../core/theme/app_theme.dart';

/// MVVM ViewModel driving Onboarding, Calendar, Alarms, and Alarm Ringing views.
class MedicationViewModel extends ChangeNotifier {
  MedicationViewModel({
    required this._repository,
    DateTime? initialDate,
  })  : _selectedDate = _stripTime(initialDate ?? DateTime.now()),
        _lastKnownToday = _stripTime(DateTime.now());

  final MedicationRepository _repository;

  List<Medication> _medications = [];
  Map<String, Map<String, DoseStatus>> _doseLogs = {};
  DateTime _selectedDate;
  DateTime _lastKnownToday;
  bool _isLoading = true;
  bool _onboardingCompleted = false;
  String _userName = '';
  AppThemeId _themeId = AppThemeId.purpleDark;
  bool _notificationsGranted = false;
  Medication? _ringingMedication;
  StreamSubscription<AlarmNotificationEvent>? _alarmSub;

  List<Medication> get medications => List.unmodifiable(_medications);
  DateTime get selectedDate => _selectedDate;
  bool get isLoading => _isLoading;
  bool get onboardingCompleted => _onboardingCompleted;
  String get userName => _userName;
  AppThemeId get themeId => _themeId;
  AppPalette get palette => AppPalettes.byId(_themeId);
  bool get notificationsGranted => _notificationsGranted;
  Medication? get ringingMedication => _ringingMedication;

  static DateTime _stripTime(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    // 1. Load local user data first (fast) so UI can render immediately.
    final loaded = await _repository.loadInitialData();
    _onboardingCompleted = loaded.onboardingCompleted;
    _userName = loaded.userName;
    _themeId = loaded.themeId;
    _medications = List<Medication>.from(loaded.medications)
      ..sort(_compareMedications);
    _doseLogs = loaded.logs;

    // 2. Subscribe to live notification events BEFORE initializing the plugin.
    _alarmSub?.cancel();
    _alarmSub = _repository.alarmScheduler.events.listen(_onAlarmEvent);

    try {
      await _repository.alarmScheduler.initialize();
    } catch (e) {
      debugPrint('AlarmScheduler initialization error: $e');
    }

    // 3. Process any cold-start alarm tap OR active full-screen alarm notification
    // BEFORE running syncAll (which clears active/ghost notifications).
    final launchEvent =
        _repository.alarmScheduler.consumePendingLaunchEvent() ??
            await _repository.alarmScheduler
                .findActiveRingingAlarm(_medications);
    if (launchEvent != null) {
      await _onAlarmEvent(launchEvent);
    }

    _isLoading = false;
    notifyListeners();

    // 4. Sync OS alarms in the background (always runs cancelAll() first so
    // stale/ghost alarms from older versions or deleted meds can never fire).
    try {
      await _repository.syncAllAlarms(_medications);
    } catch (e) {
      debugPrint('Background alarm sync error: $e');
    }
  }

  /// Called when the app returns to the foreground: advances selected date if
  /// midnight passed, reloads fresh disk data (picking up any dose marked from
  /// `notificationTapBackground`), and checks if a full-screen alarm is active.
  Future<void> onAppResumed() async {
    if (_isLoading) return;

    final currentToday = _stripTime(DateTime.now());
    if (currentToday != _lastKnownToday) {
      if (_selectedDate == _lastKnownToday) {
        _selectedDate = currentToday;
      }
      _lastKnownToday = currentToday;
    }

    try {
      final fresh = await _repository.reloadFromDisk();
      _medications = List<Medication>.from(fresh.medications)
        ..sort(_compareMedications);
      _doseLogs = fresh.logs;
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to reload storage on resume: $e');
    }

    await checkActiveRingingAlarm();
  }

  /// Checks if a full-screen alarm notification is currently active in the OS.
  Future<void> checkActiveRingingAlarm() async {
    if (_isLoading || _ringingMedication != null || _medications.isEmpty) {
      return;
    }
    final activeEvent = await _repository.alarmScheduler
        .findActiveRingingAlarm(_medications);
    if (activeEvent != null) {
      await _onAlarmEvent(activeEvent);
    }
  }

  /// Requests OS notification & exact alarm permissions (called during onboarding).
  Future<bool> requestAlarmPermissions() async {
    _notificationsGranted =
        await _repository.alarmScheduler.requestPermissions();
    notifyListeners();
    return _notificationsGranted;
  }

  /// Completes onboarding, optionally saving the user's first medication & scheduling its alarm.
  Future<void> completeOnboarding({
    required String userName,
    Medication? firstMedication,
  }) async {
    _userName = userName.trim();
    _onboardingCompleted = true;

    if (firstMedication != null) {
      _medications.add(firstMedication);
      _medications.sort(_compareMedications);
      await _repository.saveMedications(_medications);
      await _repository.syncAlarm(firstMedication);
    }

    await _repository.completeOnboarding(userName: _userName);
    notifyListeners();
  }

  Future<void> updateUserName(String name) async {
    _userName = name.trim();
    notifyListeners();
    await _repository.saveUserName(_userName);
  }

  /// Switches the app color theme live and persists the user's choice.
  Future<void> setTheme(AppThemeId themeId) async {
    if (_themeId == themeId) return;
    _themeId = themeId;
    notifyListeners();
    await _repository.saveThemeId(themeId);
  }

  /// Resets everything back to the first-time onboarding flow.
  Future<void> resetApp() async {
    await _repository.resetAllData(_medications);
    _medications = [];
    _doseLogs = {};
    _userName = '';
    _themeId = AppThemeId.purpleDark;
    _onboardingCompleted = false;
    _ringingMedication = null;
    _selectedDate = _stripTime(DateTime.now());
    notifyListeners();
  }

  Future<void> _onAlarmEvent(AlarmNotificationEvent event) async {
    final silenced = event.notificationId != null;
    if (silenced) {
      await _repository.alarmScheduler
          .silenceActiveNotification(event.notificationId!);
    }

    final med = _findById(event.medicationId);
    if (med == null) return;

    // On Android, flutter_local_notifications.cancel(id) also clears the
    // recurring AlarmManager entry for that weekday — restore next week's slot!
    if (silenced && med.enabled) {
      try {
        await _repository.restoreRecurringAlarms(med);
      } catch (e) {
        debugPrint('Failed to restore recurring alarm for ${med.id}: $e');
      }
    }

    final today = _stripTime(DateTime.now());
    if (event.actionId == AlarmActionIds.markTaken) {
      await markDose(med.id, today, DoseStatus.taken);
      return;
    }
    if (event.actionId == AlarmActionIds.skipDose) {
      await markDose(med.id, today, DoseStatus.skipped);
      return;
    }
    if (event.actionId == AlarmActionIds.snooze10) {
      await snoozeMedication(med);
      return;
    }

    _ringingMedication = med;
    notifyListeners();
  }

  Medication? _findById(String id) {
    for (final m in _medications) {
      if (m.id == id) return m;
    }
    return null;
  }

  int _compareMedications(Medication a, Medication b) {
    final aMin = a.hour * 60 + a.minute;
    final bMin = b.hour * 60 + b.minute;
    if (aMin != bMin) return aMin.compareTo(bMin);
    return a.name.compareTo(b.name);
  }

  void selectDate(DateTime date) {
    _selectedDate = _stripTime(date);
    notifyListeners();
  }

  List<DateTime> get visibleWeekDays {
    final today = _stripTime(DateTime.now());
    final diff = _selectedDate.difference(today).inDays;
    final anchor = (diff >= -4 && diff <= 2) ? today : _selectedDate;
    return List.generate(7, (i) => anchor.add(Duration(days: i - 4)));
  }

  List<Medication> medicationsForDate(DateTime date) {
    return _medications
        .where((m) => m.enabled && m.isScheduledForWeekday(date.weekday))
        .toList();
  }

  DoseStatus statusFor(String medicationId, DateTime date) {
    return _doseLogs[dateKey(date)]?[medicationId] ?? DoseStatus.pending;
  }

  DaySummaryStatus daySummaryFor(DateTime date) {
    final today = _stripTime(DateTime.now());
    final normalized = _stripTime(date);
    final meds = medicationsForDate(normalized);
    if (meds.isEmpty) return DaySummaryStatus.none;
    if (normalized.isAfter(today)) return DaySummaryStatus.future;

    int taken = 0;
    int skipped = 0;
    for (final med in meds) {
      final st = statusFor(med.id, normalized);
      if (st == DoseStatus.taken) taken++;
      if (st == DoseStatus.skipped) skipped++;
    }

    if (taken == meds.length) return DaySummaryStatus.done;
    if (skipped > 0 && taken == 0) return DaySummaryStatus.missed;
    if (normalized.isBefore(today) && taken < meds.length) {
      return DaySummaryStatus.missed;
    }
    return DaySummaryStatus.partial;
  }

  ({int taken, int total, double ratio}) get selectedDayProgress {
    final meds = medicationsForDate(_selectedDate);
    if (meds.isEmpty) return (taken: 0, total: 0, ratio: 0);
    final taken = meds
        .where((m) => statusFor(m.id, _selectedDate) == DoseStatus.taken)
        .length;
    return (taken: taken, total: meds.length, ratio: taken / meds.length);
  }

  ({Medication medication, DateTime nextTime})? get nextUpcomingAlarm {
    final now = DateTime.now();
    Medication? bestMed;
    DateTime? bestTime;
    for (final med in _medications) {
      final next = med.nextOccurrence(now);
      if (next != null && (bestTime == null || next.isBefore(bestTime))) {
        bestTime = next;
        bestMed = med;
      }
    }
    if (bestMed == null || bestTime == null) return null;
    return (medication: bestMed, nextTime: bestTime);
  }

  Future<void> markDose(
    String medicationId,
    DateTime date,
    DoseStatus status,
  ) async {
    final key = dateKey(date);
    final dayMap = Map<String, DoseStatus>.from(_doseLogs[key] ?? {});
    if (status == DoseStatus.pending) {
      dayMap.remove(medicationId);
    } else {
      dayMap[medicationId] = status;
    }
    _doseLogs[key] = dayMap;
    notifyListeners();
    await _repository.saveDoseLogs(_doseLogs);
  }

  Future<void> toggleAlarm(String medicationId, bool enabled) async {
    final idx = _medications.indexWhere((m) => m.id == medicationId);
    if (idx == -1) return;
    final updated = _medications[idx].copyWith(enabled: enabled);
    _medications[idx] = updated;
    notifyListeners();
    await _repository.saveMedications(_medications);
    await _repository.syncAlarm(updated);
  }

  /// Switches between continuous alarm ringing (`ringLikeAlarm = true`)
  /// and standard single-ping notification (`ringLikeAlarm = false`).
  Future<void> toggleAlarmMode(String medicationId, bool ringLikeAlarm) async {
    final idx = _medications.indexWhere((m) => m.id == medicationId);
    if (idx == -1) return;
    final updated = _medications[idx].copyWith(ringLikeAlarm: ringLikeAlarm);
    _medications[idx] = updated;
    notifyListeners();
    await _repository.saveMedications(_medications);
    await _repository.syncAlarm(updated);
  }

  Future<void> saveMedication(Medication medication) async {
    final idx = _medications.indexWhere((m) => m.id == medication.id);
    if (idx == -1) {
      _medications.add(medication);
    } else {
      _medications[idx] = medication;
    }
    _medications.sort(_compareMedications);
    notifyListeners();
    await _repository.saveMedications(_medications);
    await _repository.syncAlarm(medication);
  }

  Future<void> deleteMedication(String medicationId) async {
    final med = _findById(medicationId);
    if (med == null) return;
    _medications.removeWhere((m) => m.id == medicationId);
    notifyListeners();
    await _repository.cancelAlarm(med);
    await _repository.saveMedications(_medications);
  }

  void openRingingScreen(Medication medication) {
    _ringingMedication = medication;
    notifyListeners();
  }

  void dismissRingingScreen() {
    _ringingMedication = null;
    notifyListeners();
  }

  Future<void> snoozeMedication(Medication medication) async {
    await _repository.snoozeAlarm(
      medication,
      delay: const Duration(minutes: 10),
    );
    _ringingMedication = null;
    notifyListeners();
  }

  Future<void> sendTestNotification(Medication medication) async {
    await _repository.sendTestAlarmNotification(medication);
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    super.dispose();
  }
}

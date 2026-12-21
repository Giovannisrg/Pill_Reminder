import '../../domain/models/medication.dart';
import '../../ui/core/theme/app_theme.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

/// Single source of truth for onboarding state, user name, medications, dose logs,
/// and OS alarm synchronization.
class MedicationRepository {
  MedicationRepository({
    required StorageService storageService,
    required AlarmScheduler alarmScheduler,
  })  : _storage = storageService,
        _scheduler = alarmScheduler;

  final StorageService _storage;
  final AlarmScheduler _scheduler;

  AlarmScheduler get alarmScheduler => _scheduler;

  /// Loads persisted user data cleanly starting from scratch on first install.
  Future<
      ({
        bool onboardingCompleted,
        String userName,
        AppThemeId themeId,
        List<Medication> medications,
        Map<String, Map<String, DoseStatus>> logs,
      })> loadInitialData() async {
    final onboardingCompleted = await _storage.isOnboardingCompleted();
    final userName = await _storage.loadUserName();
    final themeId = AppThemeId.fromString(await _storage.loadThemeId());
    final meds = await _storage.loadMedications();
    final logs = await _storage.loadDoseLogs();

    return (
      onboardingCompleted: onboardingCompleted,
      userName: userName,
      themeId: themeId,
      medications: meds,
      logs: logs,
    );
  }

  Future<void> saveThemeId(AppThemeId themeId) async {
    await _storage.saveThemeId(themeId.name);
  }

  Future<void> completeOnboarding({required String userName}) async {
    await _storage.saveUserName(userName);
    await _storage.setOnboardingCompleted(true);
  }

  Future<void> saveUserName(String name) async {
    await _storage.saveUserName(name);
  }

  Future<void> saveMedications(List<Medication> medications) async {
    await _storage.saveMedications(medications);
  }

  Future<void> saveDoseLogs(Map<String, Map<String, DoseStatus>> logs) async {
    await _storage.saveDoseLogs(logs);
  }

  /// Reloads fresh dose logs and medications from disk (`prefs.reload()`),
  /// picking up any dose marked from a background notification action.
  Future<({List<Medication> medications, Map<String, Map<String, DoseStatus>> logs})>
      reloadFromDisk() async {
    final meds = await _storage.loadMedications();
    final logs = await _storage.loadDoseLogs();
    return (medications: meds, logs: logs);
  }

  Future<void> syncAlarm(Medication medication) async {
    await _scheduler.scheduleMedicationAlarms(medication);
  }

  Future<void> restoreRecurringAlarms(Medication medication) async {
    await _scheduler.rescheduleRecurringOnly(medication);
  }

  Future<void> cancelAlarm(Medication medication) async {
    await _scheduler.cancelMedicationAlarms(medication);
  }

  Future<void> syncAllAlarms(List<Medication> medications) async {
    await _scheduler.syncAll(medications);
  }

  Future<void> snoozeAlarm(
    Medication medication, {
    Duration delay = const Duration(minutes: 10),
  }) async {
    await _scheduler.scheduleSnooze(medication, delay: delay);
  }

  Future<void> sendTestAlarmNotification(Medication medication) async {
    await _scheduler.showInstantTestAlarm(medication);
  }

  Future<void> resetAllData(List<Medication> currentMedications) async {
    await _scheduler.cancelAllAlarms();
    await _storage.clearAll();
  }
}

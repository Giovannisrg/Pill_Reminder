import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/medication.dart';

/// Stateless wrapper around [SharedPreferences] for persisting onboarding state,
/// user profile name, medications, and daily dose logs.
class StorageService {
  static const _medicationsKey = 'pilula_roxa_medications_v2';
  static const _doseLogsKey = 'pilula_roxa_dose_logs_v2';
  static const _onboardingCompletedKey = 'pilula_roxa_onboarding_done_v2';
  static const _userNameKey = 'pilula_roxa_user_name_v2';
  static const _themeKey = 'pilula_roxa_theme_v2';

  Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingCompletedKey) ?? false;
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompletedKey, completed);
  }

  Future<String> loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey) ?? '';
  }

  Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name.trim());
  }

  Future<String?> loadThemeId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey);
  }

  Future<void> saveThemeId(String themeName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, themeName);
  }

  Future<List<Medication>> loadMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_medicationsKey);
    if (raw == null || raw.isEmpty) return [];
    return Medication.decodeList(raw);
  }

  Future<void> saveMedications(List<Medication> medications) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_medicationsKey, Medication.encodeList(medications));
  }

  /// Loads dose logs keyed by `yyyy-MM-dd` -> `medicationId` -> [DoseStatus].
  Future<Map<String, Map<String, DoseStatus>>> loadDoseLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_doseLogsKey);
    if (raw == null || raw.isEmpty) return {};

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final result = <String, Map<String, DoseStatus>>{};
    for (final entry in decoded.entries) {
      final dayMap = entry.value as Map<String, dynamic>;
      result[entry.key] = dayMap.map(
        (medId, statusStr) => MapEntry(
          medId,
          DoseStatus.fromString(statusStr as String?),
        ),
      );
    }
    return result;
  }

  Future<void> saveDoseLogs(Map<String, Map<String, DoseStatus>> logs) async {
    final prefs = await SharedPreferences.getInstance();
    final serializable = logs.map(
      (day, dayMap) => MapEntry(
        day,
        dayMap.map((medId, status) => MapEntry(medId, status.name)),
      ),
    );
    await prefs.setString(_doseLogsKey, jsonEncode(serializable));
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_medicationsKey);
    await prefs.remove(_doseLogsKey);
    await prefs.remove(_onboardingCompletedKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_themeKey);
  }
}

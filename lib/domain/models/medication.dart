import 'dart:convert';

/// Cute icon choices for medications matching the Figma design.
enum MedicationIconType {
  sun,
  heart,
  moon,
  pill;

  static MedicationIconType fromString(String? value) {
    return MedicationIconType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MedicationIconType.pill,
    );
  }
}

/// Dose status for a given medication on a specific calendar date.
enum DoseStatus {
  pending,
  taken,
  skipped;

  static DoseStatus fromString(String? value) {
    return DoseStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DoseStatus.pending,
    );
  }
}

/// Day-level summary used for the weekly calendar dots.
enum DaySummaryStatus {
  done,
  missed,
  partial,
  future,
  none,
}

/// Formats a [DateTime] as a normalized `yyyy-MM-dd` key.
String dateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Domain model for a scheduled medication & its alarm configuration.
class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.hour,
    required this.minute,
    required this.weekdays,
    this.notes = '',
    this.enabled = true,
    this.ringLikeAlarm = true,
    this.icon = MedicationIconType.pill,
  });

  /// Unique string ID (also used to derive stable integer notification IDs).
  final String id;
  final String name;
  final String dosage;
  final String notes;
  final int hour;
  final int minute;

  /// Active weekdays using ISO 8601 (`DateTime.monday` = 1 .. `DateTime.sunday` = 7).
  final List<int> weekdays;
  final bool enabled;

  /// When true, rings continuously like an alarm clock; when false, fires a standard notification only.
  final bool ringLikeAlarm;
  final MedicationIconType icon;

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  bool isScheduledForWeekday(int weekday) => weekdays.contains(weekday);

  /// Computes the next scheduled [DateTime] from [from], or null if disabled or no weekdays.
  DateTime? nextOccurrence(DateTime from) {
    if (!enabled || weekdays.isEmpty) return null;
    for (int offset = 0; offset <= 7; offset++) {
      final candidate = DateTime(
        from.year,
        from.month,
        from.day + offset,
        hour,
        minute,
      );
      if (weekdays.contains(candidate.weekday) && candidate.isAfter(from)) {
        return candidate;
      }
    }
    return null;
  }

  /// Stable base integer ID for scheduling up to 7 weekday notifications + 1 snooze.
  int get notificationBaseId => (id.hashCode & 0x00FFFFFF) * 10;

  Medication copyWith({
    String? id,
    String? name,
    String? dosage,
    String? notes,
    int? hour,
    int? minute,
    List<int>? weekdays,
    bool? enabled,
    bool? ringLikeAlarm,
    MedicationIconType? icon,
  }) {
    return Medication(
      id: id ?? this.id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      notes: notes ?? this.notes,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      weekdays: weekdays ?? this.weekdays,
      enabled: enabled ?? this.enabled,
      ringLikeAlarm: ringLikeAlarm ?? this.ringLikeAlarm,
      icon: icon ?? this.icon,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'notes': notes,
        'hour': hour,
        'minute': minute,
        'weekdays': weekdays,
        'enabled': enabled,
        'ringLikeAlarm': ringLikeAlarm,
        'icon': icon.name,
      };

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: json['id'] as String,
      name: json['name'] as String,
      dosage: json['dosage'] as String,
      notes: (json['notes'] as String?) ?? '',
      hour: json['hour'] as int,
      minute: json['minute'] as int,
      weekdays: (json['weekdays'] as List<dynamic>).map((e) => e as int).toList(),
      enabled: (json['enabled'] as bool?) ?? true,
      ringLikeAlarm: (json['ringLikeAlarm'] as bool?) ?? true,
      icon: MedicationIconType.fromString(json['icon'] as String?),
    );
  }

  static String encodeList(List<Medication> items) =>
      jsonEncode(items.map((m) => m.toJson()).toList());

  static List<Medication> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Medication.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

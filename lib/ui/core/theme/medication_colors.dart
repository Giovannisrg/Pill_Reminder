import 'package:material_ui/material_ui.dart';

import '../../../domain/models/medication.dart';
import 'app_theme.dart';

/// Resolved accent colors for a single medication/alarm, adapting cleanly to
/// both dark and light global themes (and inheriting the active theme when
/// [MedicationColorId.themeDefault] is selected).
class MedicationAccent {
  const MedicationAccent({
    required this.id,
    required this.label,
    required this.main,
    required this.soft,
    required this.onMain,
    required this.tintBg,
    required this.tintText,
    required this.ringBg,
    required this.ringCardBg,
    required this.ringBorder,
    required this.pillTop,
    required this.pillBot,
    required this.pillFace,
  });

  final MedicationColorId id;
  final String label;
  final Color main;
  final Color soft;
  final Color onMain;
  final Color tintBg;
  final Color tintText;
  final Color ringBg;
  final Color ringCardBg;
  final Color ringBorder;
  final Color pillTop;
  final Color pillBot;
  final Color pillFace;

  /// Resolves [colorId] against the active global [palette].
  static MedicationAccent resolve(
    MedicationColorId colorId,
    AppPalette palette,
  ) {
    if (colorId == MedicationColorId.themeDefault) {
      return MedicationAccent(
        id: MedicationColorId.themeDefault,
        label: 'Tema',
        main: palette.primary,
        soft: palette.accent,
        onMain: palette.onPrimary,
        tintBg: palette.surfaceGlow,
        tintText: palette.isDark ? palette.accent : palette.primary,
        ringBg: palette.bg,
        ringCardBg: palette.surface,
        ringBorder: palette.border,
        pillTop: palette.pillTop,
        pillBot: palette.pillBot,
        pillFace: palette.pillFace,
      );
    }

    final spec = _specs[colorId]!;
    final isDark = palette.isDark;

    return MedicationAccent(
      id: colorId,
      label: spec.label,
      main: spec.main,
      soft: spec.soft,
      onMain: spec.onMain,
      tintBg: isDark ? spec.darkBg : spec.lightBg,
      tintText: isDark ? spec.darkText : spec.lightText,
      ringBg: isDark ? spec.ringDarkBg : spec.ringLightBg,
      ringCardBg: isDark ? spec.ringDarkCard : Colors.white,
      ringBorder: isDark ? spec.ringDarkBorder : spec.ringLightBorder,
      pillTop: spec.soft,
      pillBot: spec.main,
      pillFace: const Color(0xFF1D1827),
    );
  }

  /// Display color for the swatch circle in the color picker.
  static Color swatchColor(MedicationColorId id, AppPalette palette) {
    return resolve(id, palette).main;
  }

  static String labelFor(MedicationColorId id) {
    if (id == MedicationColorId.themeDefault) return 'Tema';
    return _specs[id]!.label;
  }

  static const Map<MedicationColorId, _ColorSpec> _specs = {
    MedicationColorId.purple: _ColorSpec(
      label: 'Roxo',
      main: Color(0xFF8B5CF6),
      soft: Color(0xFFC4B5FD),
      onMain: Colors.white,
      darkBg: Color(0xFF271E42),
      lightBg: Color(0xFFEDE9FE),
      darkText: Color(0xFFD8B4FE),
      lightText: Color(0xFF6D28D9),
      ringDarkBg: Color(0xFF120F18),
      ringDarkCard: Color(0xFF1D1827),
      ringDarkBorder: Color(0xFF3A3052),
      ringLightBg: Color(0xFFF6F2FF),
      ringLightBorder: Color(0xFFD8C8FA),
    ),
    MedicationColorId.pink: _ColorSpec(
      label: 'Rosa',
      main: Color(0xFFEC4899),
      soft: Color(0xFFF9A8D4),
      onMain: Colors.white,
      darkBg: Color(0xFF3D172B),
      lightBg: Color(0xFFFCE7F3),
      darkText: Color(0xFFF9A8D4),
      lightText: Color(0xFFBE185D),
      ringDarkBg: Color(0xFF160D14),
      ringDarkCard: Color(0xFF241420),
      ringDarkBorder: Color(0xFF4D253E),
      ringLightBg: Color(0xFFFFF2F8),
      ringLightBorder: Color(0xFFF8C4DF),
    ),
    MedicationColorId.coral: _ColorSpec(
      label: 'Coral',
      main: Color(0xFFEF4444),
      soft: Color(0xFFFCA5A5),
      onMain: Colors.white,
      darkBg: Color(0xFF3D191B),
      lightBg: Color(0xFFFEE2E2),
      darkText: Color(0xFFFCA5A5),
      lightText: Color(0xFFB91C1C),
      ringDarkBg: Color(0xFF160D0E),
      ringDarkCard: Color(0xFF241416),
      ringDarkBorder: Color(0xFF4F2429),
      ringLightBg: Color(0xFFFFF3F3),
      ringLightBorder: Color(0xFFFAC7C7),
    ),
    MedicationColorId.orange: _ColorSpec(
      label: 'Laranja',
      main: Color(0xFFF97316),
      soft: Color(0xFFFDBA74),
      onMain: Colors.white,
      darkBg: Color(0xFF3D2212),
      lightBg: Color(0xFFFFEDD5),
      darkText: Color(0xFFFDBA74),
      lightText: Color(0xFFC2410C),
      ringDarkBg: Color(0xFF17100B),
      ringDarkCard: Color(0xFF261A10),
      ringDarkBorder: Color(0xFF52331A),
      ringLightBg: Color(0xFFFFF6EE),
      ringLightBorder: Color(0xFFFBD5B0),
    ),
    MedicationColorId.yellow: _ColorSpec(
      label: 'Amarelo',
      main: Color(0xFFF5B700),
      soft: Color(0xFFFEF08A),
      onMain: Color(0xFF362400),
      darkBg: Color(0xFF382C0C),
      lightBg: Color(0xFFFEF3C7),
      darkText: Color(0xFFFDE047),
      lightText: Color(0xFFA16207),
      ringDarkBg: Color(0xFF16130B),
      ringDarkCard: Color(0xFF241F10),
      ringDarkBorder: Color(0xFF4D3F18),
      ringLightBg: Color(0xFFFFFDF0),
      ringLightBorder: Color(0xFFF0DF95),
    ),
    MedicationColorId.green: _ColorSpec(
      label: 'Menta',
      main: Color(0xFF10B981),
      soft: Color(0xFF6EE7B7),
      onMain: Colors.white,
      darkBg: Color(0xFF11332A),
      lightBg: Color(0xFFD1FAE5),
      darkText: Color(0xFF6EE7B7),
      lightText: Color(0xFF047857),
      ringDarkBg: Color(0xFF0B1612),
      ringDarkCard: Color(0xFF11241D),
      ringDarkBorder: Color(0xFF1F4D3D),
      ringLightBg: Color(0xFFF0FDF8),
      ringLightBorder: Color(0xFFA7EBD1),
    ),
    MedicationColorId.blue: _ColorSpec(
      label: 'Azul',
      main: Color(0xFF3B82F6),
      soft: Color(0xFF93C5FD),
      onMain: Colors.white,
      darkBg: Color(0xFF162847),
      lightBg: Color(0xFFDBEAFE),
      darkText: Color(0xFF93C5FD),
      lightText: Color(0xFF1D4ED8),
      ringDarkBg: Color(0xFF0B101B),
      ringDarkCard: Color(0xFF141D2F),
      ringDarkBorder: Color(0xFF2B3E66),
      ringLightBg: Color(0xFFF3F8FF),
      ringLightBorder: Color(0xFFC6DCFA),
    ),
    MedicationColorId.cyan: _ColorSpec(
      label: 'Turquesa',
      main: Color(0xFF06B6D4),
      soft: Color(0xFF67E8F9),
      onMain: Color(0xFF083344),
      darkBg: Color(0xFF11323D),
      lightBg: Color(0xFFCFFAFE),
      darkText: Color(0xFF67E8F9),
      lightText: Color(0xFF0E7490),
      ringDarkBg: Color(0xFF0A1418),
      ringDarkCard: Color(0xFF102229),
      ringDarkBorder: Color(0xFF1E4957),
      ringLightBg: Color(0xFFECFEFF),
      ringLightBorder: Color(0xFFA5E8F3),
    ),
  };
}

class _ColorSpec {
  const _ColorSpec({
    required this.label,
    required this.main,
    required this.soft,
    required this.onMain,
    required this.darkBg,
    required this.lightBg,
    required this.darkText,
    required this.lightText,
    required this.ringDarkBg,
    required this.ringDarkCard,
    required this.ringDarkBorder,
    required this.ringLightBg,
    required this.ringLightBorder,
  });

  final String label;
  final Color main;
  final Color soft;
  final Color onMain;
  final Color darkBg;
  final Color lightBg;
  final Color darkText;
  final Color lightText;
  final Color ringDarkBg;
  final Color ringDarkCard;
  final Color ringDarkBorder;
  final Color ringLightBg;
  final Color ringLightBorder;
}

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// All 6 selectable cute themes matching our Figma design boards.
enum AppThemeId {
  purpleDark,
  palmeirasGreen,
  flamengoRed,
  blueDark,
  blueLight,
  pastelYellow;

  static AppThemeId fromString(String? value) {
    return AppThemeId.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemeId.purpleDark,
    );
  }
}

/// Complete semantic color palette attached to [ThemeData] via [ThemeExtension].
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.id,
    required this.name,
    required this.tag,
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceGlow,
    required this.surfaceDisabled,
    required this.navBg,
    required this.border,
    required this.borderDisabled,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.pastel,
    required this.trackBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.taken,
    required this.takenBg,
    required this.skip,
    required this.skipBg,
    required this.pillTop,
    required this.pillBot,
    required this.pillFace,
    required this.tabActiveText,
    required this.tabActiveOpacity,
    required this.inactiveSwitchTrack,
    required this.inactiveChipBg,
  });

  final AppThemeId id;
  final String name;
  final String tag;
  final bool isDark;

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color surfaceGlow;
  final Color surfaceDisabled;
  final Color navBg;

  final Color border;
  final Color borderDisabled;

  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color pastel;
  final Color trackBg;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  final Color taken;
  final Color takenBg;
  final Color skip;
  final Color skipBg;

  final Color pillTop;
  final Color pillBot;
  final Color pillFace;

  final Color tabActiveText;
  final double tabActiveOpacity;
  final Color inactiveSwitchTrack;
  final Color inactiveChipBg;

  static AppPalette of(BuildContext context) {
    return Theme.of(context).extension<AppPalette>() ?? AppPalettes.purpleDark;
  }

  @override
  AppPalette copyWith({
    AppThemeId? id,
    String? name,
    String? tag,
    bool? isDark,
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? surfaceGlow,
    Color? surfaceDisabled,
    Color? navBg,
    Color? border,
    Color? borderDisabled,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? pastel,
    Color? trackBg,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? taken,
    Color? takenBg,
    Color? skip,
    Color? skipBg,
    Color? pillTop,
    Color? pillBot,
    Color? pillFace,
    Color? tabActiveText,
    double? tabActiveOpacity,
    Color? inactiveSwitchTrack,
    Color? inactiveChipBg,
  }) {
    return AppPalette(
      id: id ?? this.id,
      name: name ?? this.name,
      tag: tag ?? this.tag,
      isDark: isDark ?? this.isDark,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      surfaceGlow: surfaceGlow ?? this.surfaceGlow,
      surfaceDisabled: surfaceDisabled ?? this.surfaceDisabled,
      navBg: navBg ?? this.navBg,
      border: border ?? this.border,
      borderDisabled: borderDisabled ?? this.borderDisabled,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      pastel: pastel ?? this.pastel,
      trackBg: trackBg ?? this.trackBg,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      taken: taken ?? this.taken,
      takenBg: takenBg ?? this.takenBg,
      skip: skip ?? this.skip,
      skipBg: skipBg ?? this.skipBg,
      pillTop: pillTop ?? this.pillTop,
      pillBot: pillBot ?? this.pillBot,
      pillFace: pillFace ?? this.pillFace,
      tabActiveText: tabActiveText ?? this.tabActiveText,
      tabActiveOpacity: tabActiveOpacity ?? this.tabActiveOpacity,
      inactiveSwitchTrack: inactiveSwitchTrack ?? this.inactiveSwitchTrack,
      inactiveChipBg: inactiveChipBg ?? this.inactiveChipBg,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      id: t < 0.5 ? id : other.id,
      name: t < 0.5 ? name : other.name,
      tag: t < 0.5 ? tag : other.tag,
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      surfaceGlow: Color.lerp(surfaceGlow, other.surfaceGlow, t)!,
      surfaceDisabled: Color.lerp(surfaceDisabled, other.surfaceDisabled, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderDisabled: Color.lerp(borderDisabled, other.borderDisabled, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      pastel: Color.lerp(pastel, other.pastel, t)!,
      trackBg: Color.lerp(trackBg, other.trackBg, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      taken: Color.lerp(taken, other.taken, t)!,
      takenBg: Color.lerp(takenBg, other.takenBg, t)!,
      skip: Color.lerp(skip, other.skip, t)!,
      skipBg: Color.lerp(skipBg, other.skipBg, t)!,
      pillTop: Color.lerp(pillTop, other.pillTop, t)!,
      pillBot: Color.lerp(pillBot, other.pillBot, t)!,
      pillFace: Color.lerp(pillFace, other.pillFace, t)!,
      tabActiveText: Color.lerp(tabActiveText, other.tabActiveText, t)!,
      tabActiveOpacity:
          tabActiveOpacity + (other.tabActiveOpacity - tabActiveOpacity) * t,
      inactiveSwitchTrack:
          Color.lerp(inactiveSwitchTrack, other.inactiveSwitchTrack, t)!,
      inactiveChipBg: Color.lerp(inactiveChipBg, other.inactiveChipBg, t)!,
    );
  }
}

/// Exact color definitions matching our Figma boards.
class AppPalettes {
  AppPalettes._();

  static const AppPalette purpleDark = AppPalette(
    id: AppThemeId.purpleDark,
    name: 'Roxo e Preto',
    tag: 'Original Fofo',
    isDark: true,
    bg: Color(0xFF120F18),
    surface: Color(0xFF1D1827),
    surfaceAlt: Color(0xFF282136),
    surfaceGlow: Color(0xFF2A1F42),
    surfaceDisabled: Color(0xFF171320),
    navBg: Color(0xFF211B2E),
    border: Color(0xFF3A3052),
    borderDisabled: Color(0xFF272036),
    primary: Color(0xFF8B5CF6),
    onPrimary: Colors.white,
    accent: Color(0xFFC4B5FD),
    pastel: Color(0xFFE9D8FD),
    trackBg: Color(0xFF151021),
    textPrimary: Color(0xFFF8F5FF),
    textSecondary: Color(0xFFB8ACD1),
    textMuted: Color(0xFF7E7099),
    taken: Color(0xFF6EE7B7),
    takenBg: Color(0xFF16332B),
    skip: Color(0xFFFDA4AF),
    skipBg: Color(0xFF361D28),
    pillTop: Color(0xFFC4B5FD),
    pillBot: Color(0xFF8B5CF6),
    pillFace: Color(0xFF1D1827),
    tabActiveText: Color(0xFFE9D8FD),
    tabActiveOpacity: 0.22,
    inactiveSwitchTrack: Color(0xFF2F2740),
    inactiveChipBg: Color(0xFF231C32),
  );

  static const AppPalette palmeirasGreen = AppPalette(
    id: AppThemeId.palmeirasGreen,
    name: 'Verde e Branco',
    tag: 'Estilo Palmeiras',
    isDark: false,
    bg: Color(0xFFF4FAF6),
    surface: Colors.white,
    surfaceAlt: Color(0xFFECF7F0),
    surfaceGlow: Color(0xFFE1F4E8),
    surfaceDisabled: Color(0xFFF1F6F3),
    navBg: Colors.white,
    border: Color(0xFFC6E5D3),
    borderDisabled: Color(0xFFDCEEE3),
    primary: Color(0xFF006437),
    onPrimary: Colors.white,
    accent: Color(0xFF22A06B),
    pastel: Color(0xFFA7F3D0),
    trackBg: Color(0xFFCCEBD9),
    textPrimary: Color(0xFF0E291C),
    textSecondary: Color(0xFF476A58),
    textMuted: Color(0xFF7A9A89),
    taken: Color(0xFF047857),
    takenBg: Color(0xFFD1FAE5),
    skip: Color(0xFFE11D48),
    skipBg: Color(0xFFFFE4E6),
    pillTop: Color(0xFFA7F3D0),
    pillBot: Color(0xFF006437),
    pillFace: Color(0xFF0E291C),
    tabActiveText: Color(0xFF006437),
    tabActiveOpacity: 0.12,
    inactiveSwitchTrack: Color(0xFFD2E5DA),
    inactiveChipBg: Color(0xFFEBF5EF),
  );

  static const AppPalette flamengoRed = AppPalette(
    id: AppThemeId.flamengoRed,
    name: 'Vermelho e Preto',
    tag: 'Estilo Flamengo',
    isDark: true,
    bg: Color(0xFF120B0D),
    surface: Color(0xFF1D1316),
    surfaceAlt: Color(0xFF29191E),
    surfaceGlow: Color(0xFF32141B),
    surfaceDisabled: Color(0xFF170F12),
    navBg: Color(0xFF1F1418),
    border: Color(0xFF4A242D),
    borderDisabled: Color(0xFF31191F),
    primary: Color(0xFFDC2626),
    onPrimary: Colors.white,
    accent: Color(0xFFFB7185),
    pastel: Color(0xFFFECDD3),
    trackBg: Color(0xFF1C0D11),
    textPrimary: Color(0xFFFFF5F6),
    textSecondary: Color(0xFFCFA9B0),
    textMuted: Color(0xFF8F6A72),
    taken: Color(0xFF6EE7B7),
    takenBg: Color(0xFF14332A),
    skip: Color(0xFFFDA4AF),
    skipBg: Color(0xFF421A24),
    pillTop: Color(0xFFFCA5A5),
    pillBot: Color(0xFFDC2626),
    pillFace: Color(0xFF1D1316),
    tabActiveText: Color(0xFFFECDD3),
    tabActiveOpacity: 0.24,
    inactiveSwitchTrack: Color(0xFF3B2027),
    inactiveChipBg: Color(0xFF2B181D),
  );

  static const AppPalette blueDark = AppPalette(
    id: AppThemeId.blueDark,
    name: 'Azul e Preto',
    tag: 'Noite Azul',
    isDark: true,
    bg: Color(0xFF0B101B),
    surface: Color(0xFF141D2F),
    surfaceAlt: Color(0xFF1C2842),
    surfaceGlow: Color(0xFF18294A),
    surfaceDisabled: Color(0xFF101726),
    navBg: Color(0xFF162036),
    border: Color(0xFF2B3E66),
    borderDisabled: Color(0xFF1E2C47),
    primary: Color(0xFF3B82F6),
    onPrimary: Colors.white,
    accent: Color(0xFF93C5FD),
    pastel: Color(0xFFDBEAFE),
    trackBg: Color(0xFF0E172A),
    textPrimary: Color(0xFFF4F8FF),
    textSecondary: Color(0xFF9FB6DC),
    textMuted: Color(0xFF687FA8),
    taken: Color(0xFF6EE7B7),
    takenBg: Color(0xFF12332B),
    skip: Color(0xFFFDA4AF),
    skipBg: Color(0xFF361C29),
    pillTop: Color(0xFF93C5FD),
    pillBot: Color(0xFF3B82F6),
    pillFace: Color(0xFF141D2F),
    tabActiveText: Color(0xFFDBEAFE),
    tabActiveOpacity: 0.24,
    inactiveSwitchTrack: Color(0xFF253454),
    inactiveChipBg: Color(0xFF1B2740),
  );

  static const AppPalette blueLight = AppPalette(
    id: AppThemeId.blueLight,
    name: 'Azul e Branco',
    tag: 'Nuvem Celeste',
    isDark: false,
    bg: Color(0xFFF3F8FF),
    surface: Colors.white,
    surfaceAlt: Color(0xFFEBF3FF),
    surfaceGlow: Color(0xFFE0EEFF),
    surfaceDisabled: Color(0xFFF1F5FB),
    navBg: Colors.white,
    border: Color(0xFFC6DCFA),
    borderDisabled: Color(0xFFDCE8FA),
    primary: Color(0xFF2563EB),
    onPrimary: Colors.white,
    accent: Color(0xFF60A5FA),
    pastel: Color(0xFFBFDBFE),
    trackBg: Color(0xFFCBE0FD),
    textPrimary: Color(0xFF0F1F3D),
    textSecondary: Color(0xFF4B648F),
    textMuted: Color(0xFF7E96BD),
    taken: Color(0xFF047857),
    takenBg: Color(0xFFD1FAE5),
    skip: Color(0xFFE11D48),
    skipBg: Color(0xFFFFE4E6),
    pillTop: Color(0xFF93C5FD),
    pillBot: Color(0xFF2563EB),
    pillFace: Color(0xFF0F1F3D),
    tabActiveText: Color(0xFF2563EB),
    tabActiveOpacity: 0.12,
    inactiveSwitchTrack: Color(0xFFD0DFF7),
    inactiveChipBg: Color(0xFFEAF2FF),
  );

  static const AppPalette pastelYellow = AppPalette(
    id: AppThemeId.pastelYellow,
    name: 'Amarelo Claro',
    tag: 'Solzinho Pastel',
    isDark: false,
    bg: Color(0xFFFFFDF0),
    surface: Colors.white,
    surfaceAlt: Color(0xFFFFF8D6),
    surfaceGlow: Color(0xFFFEF3BF),
    surfaceDisabled: Color(0xFFFAF6E6),
    navBg: Colors.white,
    border: Color(0xFFF0DF95),
    borderDisabled: Color(0xFFF5EBC0),
    primary: Color(0xFFF5B700),
    onPrimary: Color(0xFF362400),
    accent: Color(0xFFE09F00),
    pastel: Color(0xFFFEF08A),
    trackBg: Color(0xFFF4E4A1),
    textPrimary: Color(0xFF362400),
    textSecondary: Color(0xFF785E24),
    textMuted: Color(0xFFA89159),
    taken: Color(0xFF047857),
    takenBg: Color(0xFFD1FAE5),
    skip: Color(0xFFE11D48),
    skipBg: Color(0xFFFFE4E6),
    pillTop: Color(0xFFFEF08A),
    pillBot: Color(0xFFF5B700),
    pillFace: Color(0xFF362400),
    tabActiveText: Color(0xFF6B4900),
    tabActiveOpacity: 0.22,
    inactiveSwitchTrack: Color(0xFFEFE2B4),
    inactiveChipBg: Color(0xFFFFF6D1),
  );

  static const List<AppPalette> all = [
    purpleDark,
    palmeirasGreen,
    flamengoRed,
    blueDark,
    blueLight,
    pastelYellow,
  ];

  static AppPalette byId(AppThemeId id) {
    return all.firstWhere((p) => p.id == id, orElse: () => purpleDark);
  }
}

class AppTheme {
  AppTheme._();

  static TextStyle display({
    double size = 24,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? height,
  }) {
    return GoogleFonts.fredoka(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? height,
  }) {
    return GoogleFonts.nunito(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static ThemeData buildTheme(AppPalette p) {
    final base = p.isDark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);

    final scheme = p.isDark
        ? ColorScheme.dark(
            primary: p.primary,
            secondary: p.accent,
            surface: p.surface,
            error: p.skip,
            onPrimary: p.onPrimary,
            onSecondary: p.bg,
            onSurface: p.textPrimary,
          )
        : ColorScheme.light(
            primary: p.primary,
            secondary: p.accent,
            surface: p.surface,
            error: p.skip,
            onPrimary: p.onPrimary,
            onSecondary: p.textPrimary,
            onSurface: p.textPrimary,
          );

    return base.copyWith(
      scaffoldBackgroundColor: p.bg,
      colorScheme: scheme,
      extensions: [p],
      textTheme: GoogleFonts.nunitoTextTheme(base.textTheme).apply(
        bodyColor: p.textPrimary,
        displayColor: p.textPrimary,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.surfaceGlow,
        contentTextStyle: body(
          size: 13,
          weight: FontWeight.w700,
          color: p.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

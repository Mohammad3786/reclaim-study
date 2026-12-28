import 'package:flutter/material.dart';

class ReclaimPalette {
  final String id;
  final String name;
  final String subtitle;
  final bool isDark;
  final Color bg;
  final Color bgElevated;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color secondary; // Amber / Streak / Strict
  final Color secondarySoft;
  final Color danger;
  final Color skyTop;
  final Color skyMid;
  final Color mountainFar;
  final Color mountainMid;
  final Color mountainNear;

  const ReclaimPalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.isDark,
    required this.bg,
    required this.bgElevated,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.secondary,
    required this.secondarySoft,
    required this.danger,
    required this.skyTop,
    required this.skyMid,
    required this.mountainFar,
    required this.mountainMid,
    required this.mountainNear,
  });

  ThemeData toThemeData() {
    final brightness = isDark ? Brightness.dark : Brightness.light;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'PlusJakartaSans',
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: accent,
        onPrimary: isDark ? const Color(0xFF07110E) : Colors.white,
        secondary: secondary,
        onSecondary: isDark ? const Color(0xFF1A1002) : Colors.white,
        error: danger,
        onError: Colors.white,
        surface: surface,
        onSurface: textPrimary,
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.5,
        ),
        headlineMedium: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
        titleLarge: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(
          color: textSecondary,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          color: textMuted,
          height: 1.4,
        ),
      ),
      dividerColor: border,
      dialogTheme: DialogThemeData(
        backgroundColor: bgElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: bgElevated,
        modalBackgroundColor: bgElevated,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: surfaceAlt,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.16),
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? const Color(0xFF07110E) : Colors.white;
          }
          return textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return surfaceAlt;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return border;
        }),
      ),
      splashColor: accent.withValues(alpha: 0.08),
      highlightColor: Colors.transparent,
    );
  }
}

class ReclaimThemes {
  static const alpineNight = ReclaimPalette(
    id: 'alpine_night',
    name: 'Alpine Night',
    subtitle: 'Obsidian slate & calm emerald',
    isDark: true,
    bg: Color(0xFF0B1014),
    bgElevated: Color(0xFF111820),
    surface: Color(0xFF141C24),
    surfaceAlt: Color(0xFF1C2733),
    border: Color(0xFF243240),
    textPrimary: Color(0xFFF3F6F9),
    textSecondary: Color(0xFFA2B2C0),
    textMuted: Color(0xFF6B7D8E),
    accent: Color(0xFF34D399),
    accentSoft: Color(0xFF132C26),
    secondary: Color(0xFFF5A623),
    secondarySoft: Color(0xFF2B2112),
    danger: Color(0xFFF46A6A),
    skyTop: Color(0xFF0B1014),
    skyMid: Color(0xFF11202A),
    mountainFar: Color(0xFF13222B),
    mountainMid: Color(0xFF0F1B22),
    mountainNear: Color(0xFF0B1318),
  );

  static const forestMoss = ReclaimPalette(
    id: 'forest_moss',
    name: 'Forest Moss',
    subtitle: 'Deep pine & warm gold',
    isDark: true,
    bg: Color(0xFF09120E),
    bgElevated: Color(0xFF0F1C16),
    surface: Color(0xFF13231C),
    surfaceAlt: Color(0xFF1B3027),
    border: Color(0xFF244034),
    textPrimary: Color(0xFFF2F7F4),
    textSecondary: Color(0xFF9EB9AC),
    textMuted: Color(0xFF678375),
    accent: Color(0xFF4ADE80),
    accentSoft: Color(0xFF143122),
    secondary: Color(0xFFFBBF24),
    secondarySoft: Color(0xFF2D2512),
    danger: Color(0xFFF87171),
    skyTop: Color(0xFF09120E),
    skyMid: Color(0xFF10241C),
    mountainFar: Color(0xFF142A20),
    mountainMid: Color(0xFF0F2019),
    mountainNear: Color(0xFF0A1611),
  );

  static const midnightOcean = ReclaimPalette(
    id: 'midnight_ocean',
    name: 'Midnight Ocean',
    subtitle: 'Deep sea slate & sky teal',
    isDark: true,
    bg: Color(0xFF08101A),
    bgElevated: Color(0xFF0E1A28),
    surface: Color(0xFF112031),
    surfaceAlt: Color(0xFF192D44),
    border: Color(0xFF223B58),
    textPrimary: Color(0xFFF0F6FC),
    textSecondary: Color(0xFF9AB4CC),
    textMuted: Color(0xFF647F99),
    accent: Color(0xFF38BDF8),
    accentSoft: Color(0xFF10293B),
    secondary: Color(0xFFFB923C),
    secondarySoft: Color(0xFF2C1E14),
    danger: Color(0xFFFB7185),
    skyTop: Color(0xFF08101A),
    skyMid: Color(0xFF0F2236),
    mountainFar: Color(0xFF12273D),
    mountainMid: Color(0xFF0D1E2F),
    mountainNear: Color(0xFF091420),
  );

  static const warmEspresso = ReclaimPalette(
    id: 'warm_espresso',
    name: 'Warm Espresso',
    subtitle: 'Late-night cafe & terracotta',
    isDark: true,
    bg: Color(0xFF130F0D),
    bgElevated: Color(0xFF1C1613),
    surface: Color(0xFF221B17),
    surfaceAlt: Color(0xFF2F2520),
    border: Color(0xFF3E322B),
    textPrimary: Color(0xFFF8F2EE),
    textSecondary: Color(0xFFBBA89C),
    textMuted: Color(0xFF867367),
    accent: Color(0xFFE8A87C),
    accentSoft: Color(0xFF332219),
    secondary: Color(0xFF7EC8A7),
    secondarySoft: Color(0xFF162922),
    danger: Color(0xFFEC7A7A),
    skyTop: Color(0xFF130F0D),
    skyMid: Color(0xFF261C17),
    mountainFar: Color(0xFF2A1F1A),
    mountainMid: Color(0xFF1E1713),
    mountainNear: Color(0xFF15100E),
  );

  static const morningPaper = ReclaimPalette(
    id: 'morning_paper',
    name: 'Morning Paper',
    subtitle: 'Calm cream light & pine ink',
    isDark: false,
    bg: Color(0xFFF5F3EE),
    bgElevated: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFECE9E1),
    border: Color(0xFFDFDAD0),
    textPrimary: Color(0xFF16202A),
    textSecondary: Color(0xFF4F5D6B),
    textMuted: Color(0xFF7E8C98),
    accent: Color(0xFF0F766E),
    accentSoft: Color(0xFFE1F3F0),
    secondary: Color(0xFFD97706),
    secondarySoft: Color(0xFFFDF0DA),
    danger: Color(0xFFDC2626),
    skyTop: Color(0xFFF5F3EE),
    skyMid: Color(0xFFE6EFEA),
    mountainFar: Color(0xFFD3E1DC),
    mountainMid: Color(0xFFBDD0CA),
    mountainNear: Color(0xFFA8BFB8),
  );

  static const List<ReclaimPalette> all = [
    alpineNight,
    forestMoss,
    midnightOcean,
    warmEspresso,
    morningPaper,
  ];

  static ReclaimPalette byId(String id) {
    return all.firstWhere(
      (p) => p.id == id,
      orElse: () => alpineNight,
    );
  }
}

class TabularText {
  static const List<FontFeature> features = [FontFeature.tabularFigures()];
}

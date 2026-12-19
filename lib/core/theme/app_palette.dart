import 'package:flutter/material.dart';

/// Semantic color tokens for Pebble. — Liquid Mercury & Titanium Chrome (Atmosphere).
/// Monochrome obsidian / brushed-silver studio surfaces with one cool chrome-blue accent.
class AppPalette {
  const AppPalette._();

  // Brand anchors (Titanium Chrome)
  static const Color forestInk = Color(0xFF0E1014);
  static const Color forest = Color(0xFF1D2028);
  static const Color chromeLight = Color(0xFF3B6EE8);
  static const Color chromeDark = Color(0xFFA8C7FA);
  static const Color sage = chromeLight;
  static const Color sageAccent = chromeLight;
  static const Color blossom = chromeDark;
  static const Color blossomDot = chromeLight;
  static const Color blossomDeep = chromeLight;
  static const Color apricot = chromeDark;
  static const Color apricotDeep = chromeLight;

  // Light surfaces & ink (Brushed Silver)
  static const Color lightCanvas = Color(0xFFF3F4F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFE8EBF0);
  static const Color lightSageWash = Color(0xFFEAF0FD);
  static const Color lightBlossomWash = Color(0xFFEAF0FD);
  static const Color lightBorder = Color(0xFFE1E4EB);
  static const Color lightInk = Color(0xFF0E1014);
  static const Color lightInkMuted = Color(0xFF6B7280);

  // Dark surfaces & ink (Titanium Obsidian)
  static const Color darkCanvas = Color(0xFF0A0B0E);
  static const Color darkSurface = Color(0xFF14161B);
  static const Color darkSurfaceMuted = Color(0xFF1D2028);
  static const Color darkSageWash = Color(0xFF182235);
  static const Color darkBlossomWash = Color(0xFF182235);
  static const Color darkBorder = Color(0xFF262A34);
  static const Color darkInk = Color(0xFFF5F7FA);
  static const Color darkInkMuted = Color(0xFF8E95A3);
  static const Color darkPrimary = Color(0xFFF2F4F8);
  static const Color darkSageAccent = chromeDark;
  static const Color darkBlossomAccent = chromeDark;

  // Semantic feedback (errors & destructive actions only)
  static const Color dangerLight = Color(0xFFC83E4D);
  static const Color dangerDark = Color(0xFFF07575);

  /// Single cohesive chrome-blue accent regardless of legacy habit colorKey.
  static HabitTone toneFor(String key, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return HabitTone(
      key: key,
      label: 'Chrome',
      accent: isDark ? chromeDark : chromeLight,
      wash: isDark ? darkSageWash : lightSageWash,
      onAccent: isDark ? darkCanvas : Colors.white,
    );
  }

  static const List<String> habitToneKeys = [
    'sage',
    'blossom',
    'forest',
    'apricot',
    'berry',
  ];

  /// Unified 5-step titanium-to-ice-chrome ramp for calendar intensity cells.
  static List<Color> heatmapScale(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        Color(0xFF191C22),
        Color(0xFF23324D),
        Color(0xFF345285),
        Color(0xFF638CD9),
        Color(0xFFA8C7FA),
      ];
    }
    return const [
      Color(0xFFE8EBF0),
      Color(0xFFD2E0FC),
      Color(0xFF9DBCF8),
      Color(0xFF6390F0),
      Color(0xFF3B6EE8),
    ];
  }
}

class HabitTone {
  const HabitTone({
    required this.key,
    required this.label,
    required this.accent,
    required this.wash,
    required this.onAccent,
  });

  final String key;
  final String label;
  final Color accent;
  final Color wash;
  final Color onAccent;
}

class HappitsColors extends ThemeExtension<HappitsColors> {
  const HappitsColors({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.sageWash,
    required this.sageInk,
    required this.blossomWash,
    required this.blossomAccent,
    required this.blossomInk,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color sageWash;
  final Color sageInk;
  final Color blossomWash;
  final Color blossomAccent;
  final Color blossomInk;

  /// Canonical single chrome-blue accent.
  Color get accent => blossomInk;

  static const light = HappitsColors(
    canvas: AppPalette.lightCanvas,
    surface: AppPalette.lightSurface,
    surfaceMuted: AppPalette.lightSurfaceMuted,
    border: AppPalette.lightBorder,
    ink: AppPalette.lightInk,
    inkMuted: AppPalette.lightInkMuted,
    sageWash: AppPalette.lightSageWash,
    sageInk: AppPalette.chromeLight,
    blossomWash: AppPalette.lightBlossomWash,
    blossomAccent: AppPalette.chromeLight,
    blossomInk: AppPalette.chromeLight,
  );

  static const dark = HappitsColors(
    canvas: AppPalette.darkCanvas,
    surface: AppPalette.darkSurface,
    surfaceMuted: AppPalette.darkSurfaceMuted,
    border: AppPalette.darkBorder,
    ink: AppPalette.darkInk,
    inkMuted: AppPalette.darkInkMuted,
    sageWash: AppPalette.darkSageWash,
    sageInk: AppPalette.chromeDark,
    blossomWash: AppPalette.darkBlossomWash,
    blossomAccent: AppPalette.chromeDark,
    blossomInk: AppPalette.chromeDark,
  );

  @override
  HappitsColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? sageWash,
    Color? sageInk,
    Color? blossomWash,
    Color? blossomAccent,
    Color? blossomInk,
  }) {
    return HappitsColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      sageWash: sageWash ?? this.sageWash,
      sageInk: sageInk ?? this.sageInk,
      blossomWash: blossomWash ?? this.blossomWash,
      blossomAccent: blossomAccent ?? this.blossomAccent,
      blossomInk: blossomInk ?? this.blossomInk,
    );
  }

  @override
  HappitsColors lerp(ThemeExtension<HappitsColors>? other, double t) {
    if (other is! HappitsColors) return this;
    return HappitsColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      sageWash: Color.lerp(sageWash, other.sageWash, t)!,
      sageInk: Color.lerp(sageInk, other.sageInk, t)!,
      blossomWash: Color.lerp(blossomWash, other.blossomWash, t)!,
      blossomAccent: Color.lerp(blossomAccent, other.blossomAccent, t)!,
      blossomInk: Color.lerp(blossomInk, other.blossomInk, t)!,
    );
  }
}

extension HappitsThemeContext on BuildContext {
  HappitsColors get happitsColors =>
      Theme.of(this).extension<HappitsColors>() ?? HappitsColors.light;
}

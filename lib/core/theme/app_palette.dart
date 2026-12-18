import 'package:flutter/material.dart';

/// Semantic color tokens anchored to the Happits mascot artwork:
/// - Light mode: Warm porcelain paper (#FAF7F4), crisp white cards, deep forest ink (#263327),
///   botanical sage (#537547), and blossom coral-rose (#B8524B / #FDB3AD).
/// - Dark mode: Warm Obsidian & Soft Botanical (#141312 / #1E1C1A), warm cream ink (#F5F1EB),
///   unified luminous blossom-coral (#EAA099) & soft sage (#92B384) accents.
class AppPalette {
  const AppPalette._();

  // Brand anchors (mascot-derived)
  static const Color forestInk = Color(0xFF263327);
  static const Color forest = Color(0xFF2F5D3A);
  static const Color sage = Color(0xFF7B966B);
  static const Color sageAccent = Color(0xFF537547);
  static const Color blossom = Color(0xFFFDB3AD);
  static const Color blossomDot = Color(0xFFD9433E);
  static const Color blossomDeep = Color(0xFFB8524B);
  static const Color apricot = Color(0xFFEACFB4);
  static const Color apricotDeep = Color(0xFF9E622E);

  // Light surfaces & ink
  static const Color lightCanvas = Color(0xFFFAF7F4);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFF3EEE8);
  static const Color lightSageWash = Color(0xFFE9F2E5);
  static const Color lightBlossomWash = Color(0xFFFBECE9);
  static const Color lightBorder = Color(0xFFEAE4DC);
  static const Color lightInk = Color(0xFF252E25);
  static const Color lightInkMuted = Color(0xFF737C72);

  // Dark surfaces & ink (Warm Obsidian & Soft Botanical)
  static const Color darkCanvas = Color(0xFF141312);
  static const Color darkSurface = Color(0xFF1E1C1A);
  static const Color darkSurfaceMuted = Color(0xFF282522);
  static const Color darkSageWash = Color(0xFF1E261E);
  static const Color darkBlossomWash = Color(0xFF2A201F);
  static const Color darkBorder = Color(0xFF302C28);
  static const Color darkInk = Color(0xFFF5F1EB);
  static const Color darkInkMuted = Color(0xFFA69E95);
  static const Color darkPrimary = Color(0xFFF0EAE1);
  static const Color darkSageAccent = Color(0xFF92B384);
  static const Color darkBlossomAccent = Color(0xFFEAA099);

  // Semantic feedback
  static const Color dangerLight = Color(0xFFB83B35);
  static const Color dangerDark = Color(0xFFF28B82);

  /// 5 cohesive pastel-to-rich habit tones aligned with the mascot in both modes.
  static HabitTone toneFor(String key, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (key) {
      case 'blossom':
        return HabitTone(
          key: 'blossom',
          label: 'Blossom',
          accent: isDark ? darkBlossomAccent : blossomDeep,
          wash: isDark ? const Color(0xFF332322) : const Color(0xFFF9E6E4),
          onAccent: isDark ? darkCanvas : Colors.white,
        );
      case 'apricot':
        return HabitTone(
          key: 'apricot',
          label: 'Apricot',
          accent: isDark ? const Color(0xFFE6BE96) : apricotDeep,
          wash: isDark ? const Color(0xFF30271E) : const Color(0xFFF6ECDD),
          onAccent: isDark ? darkCanvas : Colors.white,
        );
      case 'forest':
        return HabitTone(
          key: 'forest',
          label: 'Sky Mist',
          accent: isDark ? const Color(0xFF93BCDD) : const Color(0xFF477294),
          wash: isDark ? const Color(0xFF1E2831) : const Color(0xFFE6EFF7),
          onAccent: isDark ? darkCanvas : Colors.white,
        );
      case 'berry':
        return HabitTone(
          key: 'berry',
          label: 'Lavender',
          accent: isDark ? const Color(0xFFCDA8DF) : const Color(0xFF7B5791),
          wash: isDark ? const Color(0xFF2B2231) : const Color(0xFFF1EBF6),
          onAccent: isDark ? darkCanvas : Colors.white,
        );
      case 'sage':
      default:
        return HabitTone(
          key: 'sage',
          label: 'Sage',
          accent: isDark ? darkSageAccent : sageAccent,
          wash: isDark ? const Color(0xFF212B20) : lightSageWash,
          onAccent: isDark ? darkCanvas : Colors.white,
        );
    }
  }

  static const List<String> habitToneKeys = [
    'sage',
    'blossom',
    'forest',
    'apricot',
    'berry',
  ];

  /// Unified 5-step warm blossom ramp for calendar intensity cells.
  static List<Color> heatmapScale(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        Color(0xFF262320),
        Color(0xFF472E2C),
        Color(0xFF73433F),
        Color(0xFFAC615B),
        Color(0xFFEAA099),
      ];
    }
    return const [
      Color(0xFFF3EEE8),
      Color(0xFFF7DCD7),
      Color(0xFFEEB6AE),
      Color(0xFFD67E76),
      Color(0xFFB8524B),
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

  static const light = HappitsColors(
    canvas: AppPalette.lightCanvas,
    surface: AppPalette.lightSurface,
    surfaceMuted: AppPalette.lightSurfaceMuted,
    border: AppPalette.lightBorder,
    ink: AppPalette.lightInk,
    inkMuted: AppPalette.lightInkMuted,
    sageWash: AppPalette.lightSageWash,
    sageInk: AppPalette.sageAccent,
    blossomWash: AppPalette.lightBlossomWash,
    blossomAccent: AppPalette.blossom,
    blossomInk: AppPalette.blossomDeep,
  );

  static const dark = HappitsColors(
    canvas: AppPalette.darkCanvas,
    surface: AppPalette.darkSurface,
    surfaceMuted: AppPalette.darkSurfaceMuted,
    border: AppPalette.darkBorder,
    ink: AppPalette.darkInk,
    inkMuted: AppPalette.darkInkMuted,
    sageWash: AppPalette.darkSageWash,
    sageInk: AppPalette.darkSageAccent,
    blossomWash: AppPalette.darkBlossomWash,
    blossomAccent: AppPalette.darkBlossomAccent,
    blossomInk: AppPalette.darkBlossomAccent,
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

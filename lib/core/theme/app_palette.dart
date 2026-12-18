import 'package:flutter/material.dart';

/// Semantic color tokens for Pebble. in the Lavender Cloud & Midnight Indigo palette:
/// - Light mode: Lavender mist (#F7F6FC), crisp white cards, deep indigo ink (#1E1B3A),
///   vibrant iris accent (#5E54E8), and fresh mint (#129C74).
/// - Dark mode: Midnight indigo (#111021 / #1B1A33), lavender-white ink (#F4F3FC),
///   luminous periwinkle (#A59EFF), and glowing mint (#5CE0B8).
class AppPalette {
  const AppPalette._();

  // Brand anchors (Lavender Cloud & Midnight Indigo)
  static const Color forestInk = Color(0xFF1E1B3A);
  static const Color forest = Color(0xFF2B2754);
  static const Color sage = Color(0xFF34B38A);
  static const Color sageAccent = Color(0xFF129C74);
  static const Color blossom = Color(0xFFA59EFF);
  static const Color blossomDot = Color(0xFF5E54E8);
  static const Color blossomDeep = Color(0xFF5E54E8);
  static const Color apricot = Color(0xFFF2B6A4);
  static const Color apricotDeep = Color(0xFFD66B4F);

  // Light surfaces & ink (Lavender Cloud)
  static const Color lightCanvas = Color(0xFFF7F6FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFEEECF8);
  static const Color lightSageWash = Color(0xFFE4F7F1);
  static const Color lightBlossomWash = Color(0xFFEEECFD);
  static const Color lightBorder = Color(0xFFE3E0F2);
  static const Color lightInk = Color(0xFF1E1B3A);
  static const Color lightInkMuted = Color(0xFF6B678E);

  // Dark surfaces & ink (Midnight Indigo)
  static const Color darkCanvas = Color(0xFF111021);
  static const Color darkSurface = Color(0xFF1B1A33);
  static const Color darkSurfaceMuted = Color(0xFF252445);
  static const Color darkSageWash = Color(0xFF172E2B);
  static const Color darkBlossomWash = Color(0xFF242242);
  static const Color darkBorder = Color(0xFF302F57);
  static const Color darkInk = Color(0xFFF4F3FC);
  static const Color darkInkMuted = Color(0xFFA3A0C7);
  static const Color darkPrimary = Color(0xFFEFEEFC);
  static const Color darkSageAccent = Color(0xFF5CE0B8);
  static const Color darkBlossomAccent = Color(0xFFA59EFF);

  // Semantic feedback
  static const Color dangerLight = Color(0xFFC83E4D);
  static const Color dangerDark = Color(0xFFF88D97);

  /// 5 cohesive pastel-to-rich habit tones aligned with Lavender Cloud in both modes.
  static HabitTone toneFor(String key, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (key) {
      case 'blossom':
        return HabitTone(
          key: 'blossom',
          label: 'Iris',
          accent: isDark ? darkBlossomAccent : blossomDeep,
          wash: isDark ? const Color(0xFF25234A) : const Color(0xFFEEECFD),
          onAccent: isDark ? darkCanvas : Colors.white,
        );
      case 'apricot':
        return HabitTone(
          key: 'apricot',
          label: 'Peach',
          accent: isDark ? const Color(0xFFF59E88) : apricotDeep,
          wash: isDark ? const Color(0xFF312126) : const Color(0xFFFCECE7),
          onAccent: isDark ? darkCanvas : Colors.white,
        );
      case 'forest':
        return HabitTone(
          key: 'forest',
          label: 'Sky',
          accent: isDark ? const Color(0xFF82B4FF) : const Color(0xFF3B7DDD),
          wash: isDark ? const Color(0xFF1A2642) : const Color(0xFFE8F1FC),
          onAccent: isDark ? darkCanvas : Colors.white,
        );
      case 'berry':
        return HabitTone(
          key: 'berry',
          label: 'Plum',
          accent: isDark ? const Color(0xFFE69BC9) : const Color(0xFFB24C8B),
          wash: isDark ? const Color(0xFF301F34) : const Color(0xFFF9EAF4),
          onAccent: isDark ? darkCanvas : Colors.white,
        );
      case 'sage':
      default:
        return HabitTone(
          key: 'sage',
          label: 'Mint',
          accent: isDark ? darkSageAccent : sageAccent,
          wash: isDark ? darkSageWash : lightSageWash,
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

  /// Unified 5-step iris/periwinkle ramp for calendar intensity cells.
  static List<Color> heatmapScale(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        Color(0xFF242342),
        Color(0xFF34306B),
        Color(0xFF4A439C),
        Color(0xFF6B62DB),
        Color(0xFFA59EFF),
      ];
    }
    return const [
      Color(0xFFEEECF8),
      Color(0xFFDAD6FA),
      Color(0xFFB4AEF7),
      Color(0xFF847CEF),
      Color(0xFF5E54E8),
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

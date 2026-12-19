# Pebble. Brand & Design System

This document captures the **Liquid Mercury & Titanium Chrome** visual, shader, motion, and acoustic identity of **Pebble.** so UI changes, GLSL shaders, Android drawables, and home screen widgets stay cohesive across Light and Dark modes.

---

## Emblem & Wordmark

- **Wordmark:** `Pebble.` in **Plus Jakarta Sans Bold/ExtraBold (700–800)** with tight tracking (`-0.8`), rendered in Carbon Ink (`#0E1014`) on Light surfaces and Brushed White (`#F5F7FA`) on Dark surfaces, paired with a signature chrome-blue dot (`.`) in Cobalt Chrome (`#3B6EE8` Light / `#A8C7FA` Dark).
- **Hero Artifact:** A floating, sculpted 3D liquid-mercury pebble rendered live at 60 fps by [`shaders/liquid_mercury.frag`](../shaders/liquid_mercury.frag) — pure mirror-silver and jet-black studio softbox reflections with a razor-thin ice-blue right-edge flare and a wide soft elliptical studio floor shadow.
- **Droplet Coalescence:** Every habit check-off launches a gleaming chrome droplet from below that stretches a 3D smooth-minimum (`smin`) liquid bridge into the hero orb, merges seamlessly, and sends harmonic ripples across the metal surface.
- **Runtime source:** [`lib/shared/widgets/pebble_artwork.dart`](../lib/shared/widgets/pebble_artwork.dart) (`AnimatedPebbleCairn`, `AnimatedPebbleProgressCairn`, `PebbleLaunchSplashOverlay`).
- **Android assets:**
  - Launcher icons: `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`
  - Android 12+ Splash icons: `drawable-xxhdpi/launch_pebble_icon.png` (Light) and `drawable-night-xxhdpi/launch_pebble_icon.png` (Dark), wired in `values-v31/styles.xml` and `values-night-v31/styles.xml`.
  - Pre-Android 12 launch drawables: `drawable-xxhdpi/launch_pebble.png` and `drawable-night-xxhdpi/launch_pebble.png`.

---

## Color Tokens — Brushed Silver & Titanium Obsidian

Defined in [`lib/core/theme/app_palette.dart`](../lib/core/theme/app_palette.dart) and exposed via the `HappitsColors` `ThemeExtension`. Full design spec also lives in [`DESIGN.md`](../DESIGN.md).

### Surfaces & Ink

| Token | Light (Brushed Silver) | Dark (Titanium Obsidian) | Usage |
| --- | --- | --- | --- |
| `canvas` | `#F3F4F6` | `#0A0B0E` | Base studio scaffold & backdrop |
| `surface` | `#FFFFFF` | `#14161B` | Frosted glass cards, inputs, bottom sheets |
| `surfaceMuted` | `#E8EBF0` | `#1D2028` | Secondary containers, shimmer base, segmented tracks |
| `border` | `#E1E4EB` | `#262A34` | Hairline glass rims & dividers |
| `ink` | `#0E1014` | `#F5F7FA` | Primary headings, score display, active labels |
| `inkMuted` | `#6B7280` | `#8E95A3` | Captions, subtitles, inactive tabs |
| `accent` | `#3B6EE8` | `#A8C7FA` | Single cohesive chrome-blue accent (wordmark dot, checkmarks, active trend arrow, CTA focus) |
| `sageWash` / `blossomWash` | `#EAF0FD` | `#182235` | Subtle ice-blue highlight tint |
| `danger` | `#C83E4D` | `#F07575` | Destructive actions & validation errors only |

### Insights Heatmap Scale (5 Steps)

- **Light:** `#E8EBF0` → `#D2E0FC` → `#9DBCF8` → `#6390F0` → `#3B6EE8`
- **Dark:** `#191C22` → `#23324D` → `#345285` → `#638CD9` → `#A8C7FA`

---

## Frosted Glass & Studio Depth

- **Cards & Metric Pills (`BotanicalCard`):** True `BackdropFilter` frosted glass (`sigmaX: 20, sigmaY: 20`) with subtle diagonal specular gradients, crisp hairline highlight borders, and soft drop shadows so scrolled habit cards physically blur the liquid mercury orb behind them.
- **Floating Bottom Dock (`GlassTabBar`):** Pill-shaped frosted capsule (`sigmaX: 26, sigmaY: 26`) with a sliding luminous glass indicator pill across `Today`, `Habits`, `Insights`, and `Profile`.
- **Adaptive Today Stage:** For 1–2 habits, the lower score, 3 metric pills, and task rows rest directly above the floating bottom dock so the 3D liquid mercury orb commands the entire upper half of the screen; for 3+ habits, the glass task sheet steps upward task-by-task and glides over the orb on scroll.

---

## Typography

Bundled offline under `assets/fonts/` (SIL Open Font License — zero runtime network font fetches):

- **Family:** `Plus Jakarta Sans` (`Regular 400`, `Medium 500`, `SemiBold 600`, `Bold 700`, `ExtraBold 800`)
- **Tabular figures:** Enabled via `FontFeature.tabularFigures()` on scores, percentages, streaks, multi-count progress (`3 / 6`), and reminder timestamps so digits never jitter during live updates.

---

## Motion & Accessibility

- **Launch splash (`PebbleLaunchSplashOverlay`):** `1450 ms` live liquid-mercury coalescence into the wordmark reveal and smooth crossfade.
- **Droplet merge (`AnimatedPebbleProgressCairn`):** `820 ms` 3D metaball droplet pull + `950 ms` dampened surface ripple on every check-off or orb tap.
- **Tactile press-scale (`PebbleTapScale`):** Fast press compression with spring release and platform haptic feedback.
- **Reduced motion:** Every shader animation, shimmer sweep, splash overlay, and press animation respects `MediaQuery.disableAnimationsOf(context)` and degrades cleanly to calm static frames.

---

## Acoustic Sound Design

Preloaded into native Android `SoundPool` from `android/app/src/main/res/raw/` (`22.05 kHz`, 16-bit mono PCM WAV, normalized):

| Asset | Trigger | Character |
| --- | --- | --- |
| `pebble_open.wav` | Launch splash start | Low sub-liquid resonance + crisp crystalline titanium shimmer bloom |
| `pebble_add.wav` | Single or batch habit creation | Clean metallic click + rising liquid-silver harmonic fifth |
| `pebble_check.wav` | Individual habit check-off | Rising fluid pitch-glide *bloop-merge* + gleaming chrome overtone bell |
| `pebble_complete.wav` | 100% daily goal reached | Luminous full-luster titanium chord shimmer |

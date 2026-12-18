# Pebble. Brand & Design System

This document captures the visual, motion, and acoustic identity of **Pebble.** so UI changes, Android drawables, and home screen widgets stay cohesive across Light and Dark modes.

---

## Emblem & Wordmark

- **Wordmark:** `Pebble.` in **Nunito Black (900)** with tight tracking (`-0.9`), rendered in Deep Indigo (`#1E1B3A`) on Light surfaces and Lavender White (`#F4F3FC`) on Dark surfaces, paired with a signature iris dot (`.`) in Vibrant Iris (`#5E54E8` Light / `#A59EFF` Dark).
- **Symbol:** Three organic, slightly asymmetric river pebbles stacked in calm vertical balance with a sprouting fresh mint leaf tucked beside the top stone — representing small daily actions compounding into steady momentum.
- **Runtime Canvas source:** [`lib/shared/widgets/pebble_artwork.dart`](../lib/shared/widgets/pebble_artwork.dart) (`PebbleCairnPainter`, `AnimatedPebbleCairn`, `AnimatedPebbleProgressCairn`, `PebbleLaunchSplashOverlay`).
- **Android assets:**
  - Launcher icons: `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`
  - Android 12+ Splash icons (66% circular safe zone): `drawable-xxhdpi/launch_pebble_icon.png` (Light) and `drawable-night-xxhdpi/launch_pebble_icon.png` (Dark), wired in `values-v31/styles.xml` and `values-night-v31/styles.xml`.
  - Pre-Android 12 launch drawables: `drawable-xxhdpi/launch_pebble.png` and `drawable-night-xxhdpi/launch_pebble.png`.

---

## Color Tokens — Lavender Cloud & Midnight Indigo

Defined in [`lib/core/theme/app_palette.dart`](../lib/core/theme/app_palette.dart) and exposed via the `HappitsColors` `ThemeExtension`.

### Surfaces & Ink

| Token | Light (Lavender Cloud) | Dark (Midnight Indigo) | Usage |
| --- | --- | --- | --- |
| `canvas` | `#F7F6FC` | `#111021` | Base scaffold & backdrop center |
| `surface` | `#FFFFFF` | `#1B1A33` | Cards, inputs, bottom sheets |
| `surfaceMuted` | `#EEECF8` | `#252445` | Secondary containers, shimmer base, segmented tracks |
| `border` | `#E3E0F2` | `#302F57` | 1px card/input borders |
| `ink` | `#1E1B3A` | `#F4F3FC` | Primary headings & body text |
| `inkMuted` | `#6B678E` | `#A3A0C7` | Secondary captions, subtitles, inactive tabs |
| `blossomInk` / Accent | `#5E54E8` | `#A59EFF` | Primary iris accent, active dock tab, wordmark dot |
| `blossomWash` | `#EEECFD` | `#242242` | Daily progress banner & iris icon chips |
| `sageInk` / Mint | `#129C74` | `#5CE0B8` | Mint sprout leaf, 100% completion state, sync confirmation |
| `sageWash` | `#E4F7F1` | `#172E2B` | 100% completed hero card & success pills |
| `danger` | `#C83E4D` | `#F88D97` | Destructive actions & validation errors |

### Atmospheric Backdrops (`PebbleBackdrop`)

- **Light gradient:** `#FAF9FE` → `#F5F3FC` → `#ECE9FA` with soft radial corner glows (`#A59EFF` at 24% top-right, `#5CE0B8` at 14% bottom-left).
- **Dark gradient:** `#0C0B1B` → `#121126` → `#1A1838` with soft aurora glows (`#5E54E8` at 22% top-right, `#5CE0B8` at 9% bottom-left).

### Habit Category Tones

| Key | Label | Light Accent / Wash | Dark Accent / Wash |
| --- | --- | --- | --- |
| `sage` | Mint | `#129C74` / `#E4F7F1` | `#5CE0B8` / `#172E2B` |
| `blossom` | Iris | `#5E54E8` / `#EEECFD` | `#A59EFF` / `#25234A` |
| `forest` | Sky | `#3B7DDD` / `#E8F1FC` | `#82B4FF` / `#1A2642` |
| `apricot` | Peach | `#D66B4F` / `#FCECE7` | `#F59E88` / `#312126` |
| `berry` | Plum | `#B24C8B` / `#F9EAF4` | `#E69BC9` / `#301F34` |

### Insights Heatmap Scale (5 Steps)

- **Light:** `#EEECF8` → `#DAD6FA` → `#B4AEF7` → `#847CEF` → `#5E54E8`
- **Dark:** `#242342` → `#34306B` → `#4A439C` → `#6B62DB` → `#A59EFF`

---

## Typography

Bundled offline under `assets/fonts/` (SIL Open Font License — zero runtime font network fetches):

- **Family:** `Nunito` (`Regular 400`, `SemiBold 600`, `Bold 700`, `ExtraBold 800`, `Black 900`)
- **Tabular figures:** Enabled via `FontFeature.tabularFigures()` on percentages, streaks, multi-count progress (`3 / 6`), and reminder timestamps so numbers never jitter when incremented.

---

## Motion & Accessibility

- **Launch splash (`PebbleLaunchSplashOverlay`):** `1650 ms` staggered spring stack (bottom → middle → top stone → mint leaf bloom → sheen sweep → crossfade).
- **Interactive progress cairn (`AnimatedPebbleProgressCairn`):** Bottom stone stays grounded; middle stone illuminates above `0%`, top stone above `50%`, and the mint leaf + celebratory shimmer bloom at `100%`.
- **Tactile press-scale (`PebbleTapScale`):** `95 ms` ease-out press to `0.96`, `190 ms` `easeOutBack` release.
- **Reduced motion:** Every repeating controller, shimmer sweep, splash overlay, and press animation inspects `MediaQuery.disableAnimationsOf(context)` and degrades cleanly to calm static frames.

---

## Acoustic Sound Design

Preloaded into native Android `SoundPool` from `android/app/src/main/res/raw/` (`22.05 kHz`, 16-bit mono PCM WAV, normalized to `-4 dB` peak, ~118 KB total):

| Asset | Trigger | Character |
| --- | --- | --- |
| `pebble_open.wav` | Launch splash start | Soft woody pebble taps + rising `D5 → F#5 → A5 → D6` pentatonic kalimba bloom (`1.15 s`) |
| `pebble_add.wav` | Single or batch habit creation | Warm river-stone tap + rising `C5 → G5` marimba fifth (`0.48 s`) |
| `pebble_check.wav` | Individual habit check-off | Tactile upward `580 → 980 Hz` water-droplet pop + soft bell (`0.24 s`) |
| `pebble_complete.wav` | 100% daily goal reached | Gentle `C5 → E5 → G5 → C6` chord shimmer (`0.82 s`) |

<p align="center">
  <img src="docs/brand/pebble-logo.png" width="112" alt="Pebble logo" />
</p>

<h1 align="center">Pebble.</h1>

<p align="center">
  <b>Small stones. Daily paths.</b><br/>
  Liquid Mercury &amp; Titanium Chrome offline-first habit tracker for Android, with a real-time 3D GLSL mercury orb, device-bound 4-digit PIN lock, and live Supabase sync, built with Flutter.
</p>

<p align="center">
  <a href="https://github.com/ammar-yasser-SA/pebble/actions/workflows/ci.yml"><img alt="Flutter CI" src="https://github.com/ammar-yasser-SA/pebble/actions/workflows/ci.yml/badge.svg" /></a>
  <img alt="Flutter 3.38 / Dart 3.10" src="https://img.shields.io/badge/Flutter-3.38%20%7C%20Dart%203.10-02569B?logo=flutter&logoColor=white" />
  <img alt="GLSL 3D Fragment Shader" src="https://img.shields.io/badge/Shader-3D%20GLSL%20Raymarch-3B6EE8" />
  <img alt="Supabase Auth & Postgres RLS" src="https://img.shields.io/badge/Supabase-Auth%20%7C%20Postgres%20RLS-3ECF8E?logo=supabase&logoColor=white" />
  <img alt="Android" src="https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white" />
  <img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue" />
</p>

<p align="center">
  <img src="docs/screenshots/11_pin_dark.png" width="190" alt="Pebble device-bound 4-box PIN unlock screen" />
  <img src="docs/screenshots/03_today_light.png" width="190" alt="Pebble Today screen in Brushed Silver light mode" />
  <img src="docs/screenshots/07_today_dark.png" width="190" alt="Pebble Today screen in Titanium Obsidian dark mode" />
  <img src="docs/screenshots/09_insights_dark.png" width="190" alt="Pebble Insights calendar and bar chart" />
</p>

---

**Pebble.** turns daily consistency into a tactile studio ritual. Its centerpiece is a real-time 60 fps **3D raymarched Liquid Mercury shader** (`shaders/liquid_mercury.frag`) — every habit check-off launches a gleaming droplet of titanium liquid that stretches, merges into the hero orb via 3D smooth-minimum metaball blending, ripples across the reflective surface, and plays custom synthesized liquid-metal chimes. Under the hood, Pebble. runs offline-first on Android with a device-bound 4-digit PIN and syncs privately to Supabase Postgres behind strict Row-Level Security.

## Why

Most mobile habit trackers either lock out completely without Wi-Fi or keep all data trapped locally with no cloud backup. Pebble. combines both cleanly across three layers:

1. **Offline-first by default.** Habit creation, multi-count check-offs, edits, and deletes update the UI in 0 ms, persist to a per-user local snapshot cache, and queue mutations automatically until connectivity returns.
2. **Device-bound PIN lock.** New accounts register once with email, password, and a 4-digit PIN. Each install binds the salted SHA-256 PIN hash to a private local device secret — unlocking works identically online and offline on this phone, and refuses to open on any other device.
3. **Zero heavy dependencies.** Built on Flutter's native `ChangeNotifier` + `ListenableBuilder`, a custom GLSL `FragmentProgram` raymarcher, true `BackdropFilter` frosted glass, and native Android `SoundPool`, `ConnectivityManager`, and `AppWidgetProvider` channels.

## Features

**Liquid Mercury hero & daily tracking**
- Real-time 60 fps 3D SDF raymarched **Liquid Mercury & Titanium Chrome** orb (`shaders/liquid_mercury.frag`) with pure mirror-silver studio reflections, ice-blue rim flare, wide elliptical floor shadow, and live 3D droplet coalescence on every check-off.
- Adaptive **Today** stage: for 1–2 tasks, the consistency score, 3 frosted-glass metric pills (`Today · Streak · Week`), and habit rows rest cleanly above the floating dock while the liquid orb commands the upper half of the screen; for 3+ tasks, the frosted-glass task sheet steps upward and glides over the orb on scroll.
- Collapsible 7-day calendar strip (`WeekStrip`) toggled from the top-left date button, single-tap and multi-count habits (for example `0 / 6 glasses`), `Hide done` toggle, and first-run starter habit picker (`HabitPickerOnboarding`) with 0 ms optimistic batch creation.
- **Habits** library with Active / Archived segmentation, custom target days (Daily, Weekdays, or Mon–Sun), and per-habit `HH:mm` daily reminders.
- **Insights** tab with `Last 7 days` / `Last 30 days` capsule bar chart, interactive monthly completion heatmap calendar, and schedule-aware streak math where scheduled rest days never break an active streak.

**Offline & security**
- Device-bound 4-digit PIN vault (`PinCrypto`: 32-byte per-install `device_secret` + 16-byte random salt + 2,048-round stretched SHA-256 + constant-time verification).
- Cold-launch PIN gate (`authController.initialize()` before `runApp`) with 4 visual PIN boxes, auto-unlock on the 4th digit, and shake + haptic error feedback on wrong PIN.
- **Lock app** in Profile locks back to the PIN screen without revoking the device's Supabase session, while **Sign out & unlink this device** clears the local PIN and revokes the cloud session.
- Persistent per-user offline write queue (`PrefsOfflineSyncQueue`) with operation coalescing, `local-*` → server UUID remapping on reconnect, and automatic fallback on network drops, `12 s` timeouts, or expired JWTs.
- Email verification & deep-link password reset (`happits://login-callback` → `UpdatePasswordScreen`) with strong-password rules.

**Polish & platform**
- **Brushed Silver** (`#F3F4F6`) & **Titanium Obsidian** (`#0A0B0E`) themes with studio gradient backdrops (`PebbleBackdrop`), true `BackdropFilter` frosted-glass cards (`BotanicalCard`), floating frosted 4-tab dock (`GlassTabBar`), and spring press-scale buttons (`PebbleTapScale`, `PebbleGradientButton`).
- Custom 60 fps live-shader opening splash ritual (`PebbleLaunchSplashOverlay`) paired with native Android 12+ Light/Dark splash drawables (`values-v31` / `values-night-v31`).
- Diagonal sweeping shimmer skeletons (`SkeletonBox`, `ShimmerHabitCard`) across Today, Habits, and Insights.
- Global frosted-glass animated connectivity pill (`GlobalConnectivityOverlay`) driven by Android's `ConnectivityManager.NetworkCallback` across every screen (Offline → Syncing → Back online).
- 4 custom synthesized liquid-titanium audio effects (`pebble_open`, `pebble_add`, `pebble_check`, `pebble_complete`) played via native Android `SoundPool`, with a persisted **Sounds & effects** toggle in Profile.
- Native Kotlin Android Home Screen Widget (`HappitsWidgetProvider`) showing today's progress bar, remaining habits, and a `+` quick-add launch action in both Light and Dark mode.

## Screenshots

### Light Mode — Brushed Silver (`#F3F4F6`)

| Splash | Today | Habits | Insights |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/01_splash_light.png" width="190" alt="Pebble light splash screen" /> | <img src="docs/screenshots/03_today_light.png" width="190" alt="Pebble Today light screen" /> | <img src="docs/screenshots/04_habits_light.png" width="190" alt="Pebble Habits light screen" /> | <img src="docs/screenshots/05_insights_light.png" width="190" alt="Pebble Insights light screen" /> |

### Dark Mode — Titanium Obsidian (`#0A0B0E`) & Security

| Splash | Device 4-Box PIN | Today | Profile & Sync |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/02_splash_dark.png" width="190" alt="Pebble dark splash screen" /> | <img src="docs/screenshots/11_pin_dark.png" width="190" alt="Pebble device-bound 4-digit PIN lock screen" /> | <img src="docs/screenshots/07_today_dark.png" width="190" alt="Pebble Today dark screen" /> | <img src="docs/screenshots/10_profile_dark.png" width="190" alt="Pebble Profile dark screen with PIN, Cloud sync, and Sounds toggle" /> |

<details>
<summary>More screens (Profile Light · Habits Dark · Insights Dark)</summary>

| Profile (Light) | Habits (Dark) | Insights (Dark) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/06_profile_light.png" width="190" alt="Pebble Profile light screen" /> | <img src="docs/screenshots/08_habits_dark.png" width="190" alt="Pebble Habits dark screen" /> | <img src="docs/screenshots/09_insights_dark.png" width="190" alt="Pebble Insights dark screen" /> |

</details>

## Tech stack

| Area | Choice |
| --- | --- |
| App | Flutter `3.38.7` · Dart `3.10.7` · Material 3 · built-in `ChangeNotifier` + `ListenableBuilder` |
| Graphics | Custom 3D SDF GLSL Fragment Shader (`shaders/liquid_mercury.frag`) + `BackdropFilter` frosted glass |
| Backend | Supabase Auth (Email/Password + PKCE deep-link recovery) · Supabase Postgres with Row-Level Security |
| Security | `crypto` (salted 2,048-round SHA-256 + device secret) · compile-time `--dart-define-from-file` · git-ignored signing |
| Offline storage | `shared_preferences` (scoped per-user habit snapshot cache, coalesced sync outbox, PIN vault, preferences) |
| Audio & haptics | Native Android `SoundPool` (`USAGE_ASSISTANCE_SONIFICATION`) + `HapticFeedback` via `MethodChannel` |
| Connectivity | Native Android `ConnectivityManager.NetworkCallback` streamed over `EventChannel` |
| Notifications | `flutter_local_notifications` + `timezone` (lazy-initialized only when a reminder is set) + R8 ProGuard keep rules |
| Home widget | Native Kotlin `AppWidgetProvider` synced over `MethodChannel` (`com.happits.happits/widget`) |
| Typography | Bundled offline **Plus Jakarta Sans** (`400`–`800`, SIL Open Font License) |

## Architecture

```text
shaders/
└── liquid_mercury.frag               # 60 fps 3D SDF raymarched liquid-mercury orb & smin droplet merge
lib/
├── main.dart                         # Supabase init, Theme/Sound/Auth pre-init, DI wiring
├── app.dart                          # Root router + GlobalConnectivityOverlay + PebbleLaunchSplashOverlay
├── core/
│   ├── config/app_config.dart        # Compile-time --dart-define Supabase config
│   ├── services/
│   │   ├── connectivity_service.dart # EventChannel live online/offline stream + banner phases
│   │   ├── habit_cache.dart          # Per-user local habit & log snapshot cache
│   │   ├── home_widget_service.dart  # MethodChannel bridge to Kotlin AppWidgetProvider
│   │   ├── offline_sync_queue.dart   # Persistent outbox with coalescing & local-ID replay
│   │   ├── pin_vault.dart            # Device-bound salted SHA-256 PIN crypto & vault
│   │   ├── reminder_service.dart     # Lazy local daily notification scheduler
│   │   └── sound_effects_service.dart# MethodChannel SoundPool player + mute toggle controller
│   ├── theme/                        # Brushed Silver & Titanium Obsidian tokens (AppPalette, AppTheme)
│   └── utils/date_utils.dart         # Normalized local-date keys & weekday formatting
├── data/
│   ├── models/                       # Habit, HabitDraft, HabitLog, UserProfile
│   └── repositories/                 # Abstract interfaces + 12s-timeout Supabase implementations
├── state/
│   ├── app_controllers.dart          # AuthController, HabitController, ThemeController
│   └── streak_calculator.dart        # Pure schedule-aware streak & consistency math
├── shared/widgets/                   # LiquidMercury shader host, BackdropFilter cards, PebbleBackdrop, SkeletonBox
└── features/
    ├── auth/                         # 4-box PIN unlock, Create account, Link email, Setup checklist, Password reset
    ├── onboarding/                   # First-run starter habit picker (optimistic batch save)
    ├── shell/                        # HomeShell + floating frosted-glass 4-tab dock
    ├── today/                        # Half-screen Liquid Mercury stage, collapsible WeekStrip, frosted HabitTile
    ├── habits/                       # Active/Archived habits library + Create/Edit modal sheet
    ├── insights/                     # 7d/30d capsule bar chart + interactive monthly heatmap calendar
    └── profile/                      # Display name, Device PIN, Cloud sync card, Sounds toggle, Theme, Lock/Unlink
```

```mermaid
flowchart LR
  UI["Flutter UI &amp; GLSL Shader<br/>(PIN / Today / Habits / Insights / Profile)"]
  Ctrl["Controllers<br/>(Auth · Habit · Connectivity · Sound · Theme)"]
  Local["On-Device Vaults<br/>(PinVault · HabitCache · SyncQueue)"]
  Native["Android Channels<br/>(SoundPool · NetworkCallback · AppWidget)"]
  RLS["Supabase Auth &amp; RLS<br/>(auth.uid() = user_id)"]
  DB[("Postgres<br/>profiles · habits · habit_logs")]

  UI --> Ctrl
  Ctrl <--> Local
  Ctrl --> Native
  Ctrl -- "JWT + 12s timeout" --> RLS
  RLS --> DB
```

### Security & Threat Model

| Threat | Blocked by |
| --- | --- |
| Cross-user read or write on habits/logs/profiles | Postgres RLS `to authenticated` using `(select auth.uid()) = user_id` / `id` on every table |
| Reusing a user's 4-digit PIN on another phone | Per-install 32-byte `device_secret` mixed into 2,048-round salted SHA-256; PIN hashes never sync across devices |
| Cold-launch exposure of private habits | `await authController.initialize()` locks to the 4-box PIN screen before `runApp` renders the first frame |
| Raw Supabase hostnames or SQL errors leaking in UI | `isNetworkError` and `isRlsOrAuthSessionError` intercept transport/RLS errors before display and fall back to local queue |
| Leaked API keys or signing credentials in Git | `.env.json`, `android/key.properties`, `*.jks`, and `*.keystore` are git-ignored; credentials injected via `--dart-define-from-file` |
| `SECURITY DEFINER` search-path hijacking | Trigger functions lock `set search_path = ''` and revoke public execution; passes Supabase DB security advisor with 0 DB/RLS warnings |

## Getting started

### 1. Supabase project (one time)

1. Create a free project in [Supabase](https://supabase.com).
2. In **SQL Editor**, run the 4 migrations in [`supabase/migrations/`](supabase/migrations/) in order — or restore the entire schema in one step using [`supabase/backup/happits_schema_backup.sql`](supabase/backup/happits_schema_backup.sql).
3. In **Authentication → URL Configuration**, add `happits://login-callback` to **Redirect URLs** so email verification and password reset links reopen Pebble. on Android.
4. In **Project Settings → API**, copy your **Project URL** and **Publishable key**.

> **Why is the Supabase publishable key safe on the client?** Supabase's publishable/anon key only identifies your project; every table enforces Postgres Row-Level Security (`auth.uid() = user_id`), so unauthenticated clients cannot read or modify any user's rows. Even so, Pebble. keeps your credentials out of Git in `.env.json`.

### 2. Local config & run

Copy `.env.example.json` to `.env.json` (git-ignored):

```json
{
  "SUPABASE_URL": "https://your-project-ref.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "YOUR-SUPABASE-PUBLISHABLE-KEY"
}
```

Then install dependencies and launch on a connected Android device or emulator:

```powershell
flutter pub get
flutter run --dart-define-from-file=.env.json
```

> **Running without `.env.json`:** Building or launching without `--dart-define-from-file` compiles cleanly and opens the built-in **Connect your Supabase project** setup checklist screen (verified automatically by GitHub Actions CI).

### 3. Release signing & APK

For signed release builds, copy `android/key.properties.example` to `android/key.properties` (git-ignored) and point it at your `.jks` keystore. Without `key.properties`, Gradle falls back cleanly to debug signing for local phone testing.

```powershell
flutter build apk --release --dart-define-from-file=.env.json
```

### 4. Harden (recommended before production)

- In Supabase Dashboard → **Authentication → Settings**, enable **Leaked Password Protection** (HaveIBeenPwned checks).
- Keep **Email confirmations** enabled for production users.

## Testing

```powershell
flutter analyze --fatal-infos
flutter test -r compact
flutter build apk --debug
```

All 20 automated tests run in ~5 seconds with zero network calls across 4 suites:
- [`test/streak_calculator_test.dart`](test/streak_calculator_test.dart) — schedule-aware streak math, rest-day immunity, and multi-count completion thresholds.
- [`test/habit_controller_test.dart`](test/habit_controller_test.dart) — optimistic check-off rollback, offline cache hydration, home widget updates, and reminder scheduling/parsing.
- [`test/pin_and_offline_sync_test.dart`](test/pin_and_offline_sync_test.dart) — salted device-bound PIN verification, cross-device PIN rejection, hostname non-leak, offline queue + UUID remapping on reconnect, RLS 42501 local-queue guard, optimistic batch insert, and sound mute toggle.
- [`test/widget_test.dart`](test/widget_test.dart) — Setup screen without keys, opening splash animation transition, link-email + 4-box PIN lock/unlock flow, strong password & PIN validation, global animated offline pill, and password recovery deep-link routing.

GitHub Actions ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) pins Flutter `3.38.7` and runs `pub get`, `analyze --fatal-infos`, `test`, and `build apk --debug` on every push and pull request.

## Data model

### Supabase Postgres

| Table | Key | Columns & RLS Scope |
| --- | --- | --- |
| `public.profiles` | `id` (`uuid`, FK `auth.users`) | `email`, `display_name`, `pin_hash`, `pin_salt`, `created_at`, `updated_at` · RLS: `(select auth.uid()) = id` |
| `public.habits` | `id` (`uuid`) | `user_id`, `title`, `description`, `icon_key`, `color_key`, `frequency_type`, `target_days` (`int[]`), `target_count`, `reminder_time` (`HH:mm`), `is_archived`, `sort_order`, `created_at` · RLS: `(select auth.uid()) = user_id` |
| `public.habit_logs` | `id` (`uuid`) · `unique (habit_id, completed_on)` | `habit_id` (FK `habits` cascade), `user_id`, `completed_on` (`date`), `count`, `created_at` · RLS: `(select auth.uid()) = user_id` |

### On-Device Local Storage (`SharedPreferences`)

| Key | Purpose |
| --- | --- |
| `pebble_device_secret_v1` | Random 32-byte per-install secret used to bind 4-digit PIN hashes strictly to this device |
| `happits_pin_vault_v1` | Saved device-bound PIN records (`userId`, `email`, `displayName`, `pinSalt`, `pinHash`, `deviceBound`) |
| `happits_cache_v1_<uid>` | Per-user offline snapshot of habits & logs |
| `happits_outbox_v1_<uid>` | Coalesced pending offline mutations (`createHabit`, `updateHabit`, `deleteHabit`, `setLogCount`) |
| `happits_theme_mode` | Selected theme mode (`system` / `light` / `dark`) |
| `pebble_sounds_enabled_v1` | Persisted **Sounds & effects** toggle (`true` / `false`) |

## Backups & migrations

Migrations are tracked sequentially under [`supabase/migrations/`](supabase/migrations/):

1. [`20261218000000_init_happits.sql`](supabase/migrations/20261218000000_init_happits.sql) — core tables, indexes, RLS policies, and `auth.users` signup trigger.
2. [`20261218010000_add_habit_reminder_time.sql`](supabase/migrations/20261218010000_add_habit_reminder_time.sql) — `reminder_time` column (`HH:mm` check constraint).
3. [`20261218020000_add_profile_email.sql`](supabase/migrations/20261218020000_add_profile_email.sql) — `profiles.email` column + trigger sync on email updates.
4. [`20261218030000_add_profile_pin_hash.sql`](supabase/migrations/20261218030000_add_profile_pin_hash.sql) — optional salted PIN columns on `profiles`.

A clean, consolidated single-file schema backup is kept at [`supabase/backup/happits_schema_backup.sql`](supabase/backup/happits_schema_backup.sql) for one-step restoration on a fresh Supabase project.

## Known limits

- **Single active Supabase session per device:** While the local PIN vault can store multiple accounts on one phone, Supabase Flutter persists one active refresh token at a time; switching to a second email via PIN operates cleanly in local cache/queue mode until linked online via **Profile → Cloud sync → Link**.
- **Android-first native channels:** `SoundPool` chimes, `ConnectivityManager.NetworkCallback`, and `AppWidgetProvider` are implemented in Kotlin for Android; on iOS/Web/Desktop they degrade silently to safe no-ops.
- **Local secret storage:** `pebble_device_secret_v1` is stored in app-private Android `SharedPreferences` (sandboxed per UID on non-rooted devices) rather than hardware Android Keystore (`flutter_secure_storage`) to keep dependencies minimal; upgrading to Keystore is a drop-in change in `PinVault`.
- **Android package ID:** Retained `com.happits.happits` and deep-link scheme `happits://login-callback` under the hood so existing installs and Supabase redirect URLs stay compatible after rebranding to **Pebble.**.

## Brand

Pebble.'s Liquid Mercury & Titanium Chrome tokens, shader spec, frosted glass system, typography scale, motion timings, and acoustic chimes are documented in [`docs/BRAND.md`](docs/BRAND.md) and [`DESIGN.md`](DESIGN.md).

## License

[MIT](LICENSE) © 2026 Ammar Yasser

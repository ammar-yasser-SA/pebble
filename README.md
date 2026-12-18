# Happits.

<p align="center">
  <img src="assets/images/mascot_animated.webp" alt="Happits animated botanical mascot" width="220" />
</p>

<p align="center">
  <strong>One small habit at a time.</strong><br/>
  A botanical habit tracker built with Flutter, Supabase Auth & Postgres (RLS), local daily reminders, and a cohesive mascot-driven design system.
</p>

---

## Features

- **Animated Mascot Onboarding & Auth** — Full-bleed welcome flow and credential screens powered by a compressed 14 fps looping WebP animation (`976 KB`, zero video-player plugin bloat) with reduced-motion fallback.
- **Email Authentication & Deep-Link Recovery** — Email/password sign-up, sign-in, and deep-link password reset (`happits://login-callback`) powered by Supabase Auth with strong-password validation and automatic per-user email syncing via Postgres triggers.
- **Offline 4-Digit PIN & Auto-Sync Queue** — Each account sets a salted SHA-256 4-digit PIN (never stored in plaintext) to unlock offline without Wi-Fi, keep checking off or editing habits locally, and automatically sync pending changes to Supabase when connectivity returns.
- **Global Animated Connectivity Indicator** — Live Android `ConnectivityManager.NetworkCallback` stream powers a frosted-glass animated pill across every screen when offline, syncing, or back online.
- **Native Android Home Screen Widget** — Custom Kotlin `AppWidgetProvider` synced via a lightweight `MethodChannel` (`com.happits.happits/widget`) showing today's progress bar, upcoming habits, and a `+` quick-add shortcut in both Light and Warm Obsidian Dark mode.
- **Today & First-Run Habit Picker** — Interactive 7-day calendar strip, mascot daily progress banner, `Hide done` filter, single-tap and multi-count (`0 / 6 glasses`) check-offs with optimistic UI and automatic rollback on network failure.
- **Insights & Calendar** — `Last 7 days` / `Last 30 days` pill switcher, vertical capsule completion chart, interactive monthly calendar with completion shading, and per-habit streak breakdown.
- **Schedule-Aware Streaks** — Custom target days (Daily, Weekdays, or Mon–Sun) where scheduled rest days never break an active streak.
- **Daily Local Reminders** — Optional per-habit `HH:mm` reminder synced to Supabase and scheduled on-device via `flutter_local_notifications` with just-in-time Android 13+ permission prompts.
- **Light & Warm Obsidian Dark Themes** — Sampled directly from the mascot palette, persisted locally with `SharedPreferences`, paired with bundled offline **Nunito** typography and a floating frosted-glass 4-tab bar.

---

## Architecture

Happits. intentionally uses Flutter's built-in `ChangeNotifier` + `ListenableBuilder` over clean abstract repository interfaces — zero third-party state-management boilerplate and straightforward dependency injection for unit/widget tests.

```mermaid
flowchart LR
  UI["Screens & Widgets<br/>(Welcome, Today, Habits, Insights, Profile)"]
  Ctrl["State Controllers<br/>(AuthController, HabitController, ThemeController)"]
  Repo["Repository Interfaces<br/>(AuthRepository, HabitRepository, ReminderService)"]
  Supa["Supabase Auth + Postgres<br/>(RLS + Migrations)"]
  Notif["Local Notifications<br/>(flutter_local_notifications)"]

  UI --> Ctrl
  Ctrl --> Repo
  Repo --> Supa
  Ctrl --> Notif
  Ctrl --> Cache["HabitCache (SharedPreferences)"]
  Ctrl --> Widget["Native Kotlin AppWidget (MethodChannel)"]
```

### Database & Security (Supabase Postgres)

Schema migrations live in [`supabase/migrations/`](supabase/migrations/):

| Table | Purpose | Security |
| --- | --- | --- |
| `public.profiles` | User email, display name & salted SHA-256 offline PIN hash (auto-created and synced via `auth.users` triggers) | RLS `to authenticated` using `(select auth.uid()) = id` |
| `public.habits` | Title, cue, icon/color tokens, schedule days, target count, `reminder_time` | RLS `to authenticated` using `(select auth.uid()) = user_id` |
| `public.habit_logs` | Daily check-in counts with `unique (habit_id, completed_on)` | RLS `to authenticated` using `(select auth.uid()) = user_id` |

All trigger functions lock `search_path = ''`, revoke public execution on `SECURITY DEFINER` triggers, and pass Supabase's security advisor with **0 warnings**.

---

## Project Structure

```text
lib/
├── main.dart                     # Entrypoint, Supabase init, persisted ThemeController
├── app.dart                      # Root router + GlobalConnectivityOverlay
├── core/
│   ├── config/app_config.dart    # Compile-time --dart-define Supabase config
│   ├── services/                 # PIN vault, connectivity stream, offline sync queue, reminders, widget
│   ├── theme/                    # Mascot-derived light & Warm Obsidian dark tokens
│   └── utils/date_utils.dart
├── data/
│   ├── models/                   # Habit, HabitLog, UserProfile
│   └── repositories/             # Supabase auth & habit repositories
├── state/
│   ├── app_controllers.dart      # AuthController, HabitController, ThemeController
│   └── streak_calculator.dart    # Pure schedule-aware streak & consistency math
├── shared/widgets/               # MascotStage, GlobalConnectivityOverlay, BotanicalCard, SkeletonBox
└── features/
    ├── auth/                     # Welcome, Sign In / Sign Up, Setup guide
    ├── onboarding/               # First-run habit picker
    ├── shell/                    # HomeShell + floating frosted-glass 4-tab bar
    ├── today/                    # Daily progress banner, WeekStrip, HabitTile
    ├── habits/                   # Habits library + Create/Edit sheet with reminders
    ├── insights/                 # 7d/30d capsule bar chart + interactive Calendar
    └── profile/                  # Display name, theme switcher, archived habits
```

---

## Getting Started

### 1. Configure Supabase

1. Create a Supabase project.
2. Run the SQL migrations in [`supabase/migrations/`](supabase/migrations/) in order — or restore the entire schema in one step using [`supabase/backup/happits_schema_backup.sql`](supabase/backup/happits_schema_backup.sql).
3. In **Supabase Dashboard → Authentication → URL Configuration**, add `happits://login-callback` to **Redirect URLs** so email verification and password reset links reopen the app on Android.
4. Copy `.env.example.json` to `.env.json` (git-ignored) and fill in your credentials:

```json
{
  "SUPABASE_URL": "https://your-project-ref.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "YOUR-SUPABASE-PUBLISHABLE-KEY"
}
```

### 2. Run & Verify

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter run --dart-define-from-file=.env.json
```

### 3. Build Release APK

For Play Store / signed release builds, copy `android/key.properties.example` to `android/key.properties` (git-ignored) and point it at your `.jks` keystore. Without `key.properties`, Gradle falls back cleanly to debug signing for local testing.

```bash
flutter build apk --release --dart-define-from-file=.env.json
```

---

## License

MIT — see [LICENSE](LICENSE).

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/welcome.png" alt="Welcome screen with animated mascot" width="190" />
  <img src="docs/screenshots/today_light.png" alt="Today screen in light mode" width="190" />
  <img src="docs/screenshots/today_dark.png" alt="Today screen in Warm Obsidian dark mode" width="190" />
  <img src="docs/screenshots/insights_light.png" alt="Insights bar chart and monthly calendar" width="190" />
</p>

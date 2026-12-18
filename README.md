# Pebble.

<p align="center">
  <img src="docs/screenshots/pebble_brand_banner.png" alt="Pebble Light and Dark Splash Screens and App Icon" width="760" />
</p>

<p align="center">
  <strong>Small stones. Daily paths.</strong><br/>
  A calm, offline-first habit tracker built with Flutter, Supabase Auth &amp; Postgres (RLS), device-bound 4-digit PIN login, low-latency native Android sound effects, and a Lavender Cloud &amp; Midnight Indigo design system.
</p>

---

## Features

- **Animated Zen Pebbles Identity & Launch Splash** — Custom 60 fps Flutter Canvas **Zen Stacked Pebbles** with a sprouting mint leaf, spring-animated opening splash (Light `#F7F6FC` & Dark `#111021`), matching Android 12+ native splash & launcher icon, and live interactive progress cairn on Today.
- **Device-Bound 4-Digit PIN Login (Online & Offline)** — Create an account with Email + Password + 4-digit PIN; every install binds its salted SHA-256 PIN hash to a local device secret so your PIN unlocks **only on this phone** (online with live Supabase sync, or offline via local cache & sync queue) and automatically locks on cold launch.
- **Instant Optimistic Habit Creation & Offline Auto-Sync** — Onboarding batch selection and daily check-offs update the UI in 0 ms, persist locally in `SharedPreferences`, and sync via a single multi-row Supabase insert (or queue automatically until Wi-Fi returns).
- **Global Animated Connectivity Indicator** — Live Android `ConnectivityManager.NetworkCallback` stream drives a frosted-glass animated pill across every screen when offline, syncing, or back online.
- **Cozy Native Sound Effects & Settings Toggle** — Four custom synthesized acoustic pebble/kalimba chimes (`open`, `add`, `check`, `complete`) played via zero-dependency Android `SoundPool`, with a one-tap **Sounds & effects** toggle in Profile.
- **Atmospheric Gradients, Shimmer & Spring Motion** — Multi-stop Lavender Cloud & Midnight Indigo aurora backdrops, luminous gradient cards & primary buttons, sweeping shimmer loading skeletons across Today/Habits/Insights, and tactile spring press-scale.
- **Insights, Calendar & Schedule-Aware Streaks** — `Last 7 days` / `Last 30 days` capsule bar chart, interactive monthly completion calendar, and schedule-aware streaks where rest days never break momentum.
- **Daily Local Reminders & Native Kotlin Home Widget** — Per-habit `HH:mm` reminders via `flutter_local_notifications` (with Android R8 keep rules) plus a native Kotlin `AppWidgetProvider` synced via `MethodChannel`.

---

## Architecture

Pebble. uses Flutter's built-in `ChangeNotifier` + `ListenableBuilder` over clean abstract repository & service interfaces — zero third-party state-management bloat and straightforward unit/widget testing.

```mermaid
flowchart LR
  UI["Screens & Widgets<br/>(Auth/PIN, Today, Habits, Insights, Profile)"]
  Ctrl["State Controllers<br/>(Auth, Habit, Theme, Connectivity, SoundEffects)"]
  Repo["Repositories & Local Vaults<br/>(AuthRepo, HabitRepo, PinVault, SyncQueue, HabitCache)"]
  Supa["Supabase Auth + Postgres<br/>(RLS + Migrations)"]
  Native["Native Android Channels<br/>(SoundPool, NetworkCallback, AppWidget)"]

  UI --> Ctrl
  Ctrl --> Repo
  Repo --> Supa
  Ctrl --> Native
  Ctrl --> Notif["Local Notifications"]
```

### Database & Security (Supabase Postgres)

Schema migrations live in [`supabase/migrations/`](supabase/migrations/) and a single-file clean restore lives in [`supabase/backup/happits_schema_backup.sql`](supabase/backup/happits_schema_backup.sql):

| Table | Purpose | Security |
| --- | --- | --- |
| `public.profiles` | User email & display name (auto-created and synced via `auth.users` triggers) | RLS `to authenticated` using `(select auth.uid()) = id` |
| `public.habits` | Title, cue, icon/color tokens, schedule days, target count, `reminder_time` | RLS `to authenticated` using `(select auth.uid()) = user_id` |
| `public.habit_logs` | Daily check-in counts with `unique (habit_id, completed_on)` | RLS `to authenticated` using `(select auth.uid()) = user_id` |

All trigger functions lock `search_path = ''`, revoke public execution on `SECURITY DEFINER` triggers, and pass Supabase's database security advisor with **0 database/RLS warnings**.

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

> **Cloning without keys?** Running `flutter run` or `flutter build apk --debug` without `.env.json` builds cleanly and opens the built-in Supabase Setup Checklist screen.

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

# happits.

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
- **Interactive Demo Mode** — 1-tap guest demo right from the welcome screen with 5 pre-seeded habits and 12 weeks of natural activity history so reviewers can test every screen without creating an account.
- **Today & First-Run Habit Picker** — Interactive 7-day calendar strip, mascot daily progress banner, `Hide done` filter, single-tap and multi-count (`0 / 6 glasses`) check-offs with optimistic UI and automatic rollback on network failure.
- **Insights & Calendar** — `Last 7 days` / `Last 30 days` pill switcher, vertical capsule completion chart, interactive monthly calendar with completion shading, and per-habit streak breakdown.
- **Schedule-Aware Streaks** — Custom target days (Daily, Weekdays, or Mon–Sun) where scheduled rest days never break an active streak.
- **Daily Local Reminders** — Optional per-habit `HH:mm` reminder synced to Supabase and scheduled on-device via `flutter_local_notifications` with just-in-time Android 13+ permission prompts.
- **Light & Warm Obsidian Dark Themes** — Sampled directly from the mascot palette, persisted locally with `SharedPreferences`, paired with bundled offline **Nunito** typography and a floating frosted-glass 4-tab bar.

---

## Architecture

Happits intentionally uses Flutter's built-in `ChangeNotifier` + `ListenableBuilder` over clean abstract repository interfaces — zero third-party state-management boilerplate, straightforward dependency injection for unit/widget tests, and instant swap between live Supabase and in-memory Demo Mode.

```mermaid
flowchart LR
  UI["Screens & Widgets<br/>(Welcome, Today, Habits, Insights, Profile)"]
  Ctrl["State Controllers<br/>(AuthController, HabitController, ThemeController)"]
  Repo["Repository Interfaces<br/>(AuthRepository, HabitRepository, ReminderService)"]
  Supa["Supabase Auth + Postgres<br/>(RLS + Migrations)"]
  Demo["In-Memory Demo Repositories"]
  Notif["Local Notifications<br/>(flutter_local_notifications)"]

  UI --> Ctrl
  Ctrl --> Repo
  Repo --> Supa
  Repo --> Demo
  Ctrl --> Notif
```

### Database & Security (Supabase Postgres)

Schema migrations live in [`supabase/migrations/`](supabase/migrations/):

| Table | Purpose | Security |
| --- | --- | --- |
| `public.profiles` | User display name (auto-created via `on_auth_user_created` trigger) | RLS `to authenticated` using `(select auth.uid()) = id` |
| `public.habits` | Title, cue, icon/color tokens, schedule days, target count, `reminder_time` | RLS `to authenticated` using `(select auth.uid()) = user_id` |
| `public.habit_logs` | Daily check-in counts with `unique (habit_id, completed_on)` | RLS `to authenticated` using `(select auth.uid()) = user_id` |

All trigger functions lock `search_path = ''`, revoke public execution on `SECURITY DEFINER` triggers, and pass Supabase's security advisor with **0 warnings**.

---

## Project Structure

```text
lib/
├── main.dart                     # Entrypoint, Supabase init, persisted ThemeController
├── app.dart                      # Root router (Setup / Auth / Demo / Live HomeShell)
├── core/
│   ├── config/app_config.dart    # Compile-time --dart-define Supabase config
│   ├── services/reminder_service.dart
│   ├── theme/                    # Mascot-derived light & Warm Obsidian dark tokens
│   └── utils/date_utils.dart
├── data/
│   ├── models/                   # Habit, HabitLog, UserProfile
│   └── repositories/             # Supabase + Demo repository implementations
├── state/
│   ├── app_controllers.dart      # AuthController, HabitController, ThemeController
│   └── streak_calculator.dart    # Pure schedule-aware streak & consistency math
├── shared/widgets/               # MascotStage, BotanicalCard, SkeletonBox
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
2. Run the SQL migrations in [`supabase/migrations/`](supabase/migrations/) in order (`20261218000000_init_happits.sql`, then `20261218010000_add_habit_reminder_time.sql`).
3. Copy `.env.example.json` to `.env.json` (git-ignored) and fill in your credentials:

```json
{
  "SUPABASE_URL": "https://your-project-ref.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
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

```bash
flutter build apk --release --dart-define-from-file=.env.json
```

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/welcome.png" alt="Welcome screen with animated mascot" width="190" />
  <img src="docs/screenshots/today_light.png" alt="Today screen in light mode" width="190" />
  <img src="docs/screenshots/today_dark.png" alt="Today screen in Warm Obsidian dark mode" width="190" />
  <img src="docs/screenshots/insights_light.png" alt="Insights bar chart and monthly calendar" width="190" />
</p>

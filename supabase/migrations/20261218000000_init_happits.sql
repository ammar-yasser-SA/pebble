-- Happits initial schema: profiles, habits, habit_logs + strict RLS policies
-- Follows Supabase Postgres best practices: explicit `to authenticated`, `(select auth.uid())`,
-- locked `search_path`, and revoked public execution on trigger functions.

create extension if not exists pgcrypto;

-- 1. Profiles
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "Users can view their own profile"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

create policy "Users can insert their own profile"
  on public.profiles for insert
  to authenticated
  with check ((select auth.uid()) = id);

create policy "Users can update their own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Automatically create a profile row on new user signup
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', split_part(new.email, '@', 1))
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke all on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. Habits
create table if not exists public.habits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (char_length(trim(title)) > 0 and char_length(title) <= 80),
  description text not null default '' check (char_length(description) <= 240),
  icon_key text not null default 'spa',
  color_key text not null default 'sage',
  frequency_type text not null default 'daily'
    check (frequency_type in ('daily', 'weekdays', 'custom')),
  target_days smallint[] not null default '{1,2,3,4,5,6,7}'
    check (cardinality(target_days) >= 1 and target_days <@ array[1,2,3,4,5,6,7]::smallint[]),
  target_count integer not null default 1 check (target_count between 1 and 20),
  is_archived boolean not null default false,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_habits_user_active
  on public.habits (user_id, is_archived, sort_order, created_at);

alter table public.habits enable row level security;

create policy "Users can select own habits"
  on public.habits for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can insert own habits"
  on public.habits for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update own habits"
  on public.habits for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can delete own habits"
  on public.habits for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- 3. Habit Logs (one row per habit per calendar date)
create table if not exists public.habit_logs (
  id uuid primary key default gen_random_uuid(),
  habit_id uuid not null references public.habits (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  completed_on date not null,
  count integer not null default 1 check (count >= 1 and count <= 99),
  note text not null default '' check (char_length(note) <= 280),
  created_at timestamptz not null default now(),
  unique (habit_id, completed_on)
);

create index if not exists idx_habit_logs_user_date
  on public.habit_logs (user_id, completed_on desc);

create index if not exists idx_habit_logs_habit_date
  on public.habit_logs (habit_id, completed_on desc);

alter table public.habit_logs enable row level security;

create policy "Users can select own habit logs"
  on public.habit_logs for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can insert own habit logs"
  on public.habit_logs for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update own habit logs"
  on public.habit_logs for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can delete own habit logs"
  on public.habit_logs for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- Keep updated_at current on edits
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

drop trigger if exists trg_habits_updated_at on public.habits;
create trigger trg_habits_updated_at
  before update on public.habits
  for each row execute function public.set_updated_at();

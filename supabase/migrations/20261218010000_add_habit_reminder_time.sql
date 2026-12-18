-- Add optional HH:mm daily reminder time per habit
alter table public.habits
  add column if not exists reminder_time text
  check (
    reminder_time is null
    or reminder_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
  );

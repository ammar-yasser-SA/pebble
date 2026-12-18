-- Store salted SHA-256 PIN hash & salt per user for offline account unlock (never plaintext)
alter table public.profiles
  add column if not exists pin_hash text,
  add column if not exists pin_salt text;

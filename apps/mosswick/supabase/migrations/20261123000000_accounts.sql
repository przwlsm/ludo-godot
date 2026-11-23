-- Mosswick accounts: one cloud save and one profile per player.
-- Row Level Security lets a signed-in player read and write only their own
-- rows; the anon key alone can read or write nothing.

create table if not exists public.saves (
  user_id uuid primary key references auth.users (id) on delete cascade,
  data jsonb not null,
  solved integer not null default 0 check (solved >= 0 and solved <= 100000),
  updated_at timestamptz not null default now(),
  -- A save is a few KB; refuse anything absurd.
  constraint saves_data_size check (pg_column_size(data) <= 262144),
  constraint saves_data_object check (jsonb_typeof(data) = 'object')
);

create table if not exists public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '' check (char_length(display_name) <= 20),
  avatar text not null default 'village'
    check (avatar in ('village', 'observatory', 'lantern_garden', 'woods', 'dragon_roost')),
  updated_at timestamptz not null default now()
);

-- Keep updated_at honest (the client never sends it).
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists saves_touch on public.saves;
create trigger saves_touch before insert or update on public.saves
  for each row execute function public.touch_updated_at();

drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch before insert or update on public.profiles
  for each row execute function public.touch_updated_at();

alter table public.saves enable row level security;
alter table public.profiles enable row level security;

drop policy if exists "own save: read" on public.saves;
create policy "own save: read" on public.saves
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "own save: insert" on public.saves;
create policy "own save: insert" on public.saves
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "own save: update" on public.saves;
create policy "own save: update" on public.saves
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own profile: read" on public.profiles;
create policy "own profile: read" on public.profiles
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "own profile: insert" on public.profiles;
create policy "own profile: insert" on public.profiles
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "own profile: update" on public.profiles;
create policy "own profile: update" on public.profiles
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- No delete policy: deleting the auth user (account deletion) cascades.
revoke all on public.saves, public.profiles from anon;
grant select, insert, update on public.saves, public.profiles to authenticated;

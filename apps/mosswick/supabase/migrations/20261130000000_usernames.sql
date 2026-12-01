-- Usernames: every player's name (profiles.display_name) is unique, ignoring
-- case, and is 3 to 20 letters, numbers or underscores, so names can't be
-- faked with spaces or look-alike characters. The app checks a name before
-- making the account (username_available, callable before signing in) and
-- the unique index settles any race.
--
-- Run after 20261128140000_league.sql. Safe to run again.

-- Older duplicate names (from before this rule): the earliest keeps it, the
-- others are cleared and their players pick a new one in the app.
with ranked as (
  select user_id,
         row_number() over (partition by lower(display_name) order by updated_at, user_id) as n
  from public.profiles
  where display_name <> ''
)
update public.profiles p
set display_name = ''
from ranked r
where r.user_id = p.user_id and r.n > 1;

create unique index if not exists profiles_username_unique
  on public.profiles (lower(display_name))
  where display_name <> '';

-- New and changed names must follow the rule. NOT VALID: names written
-- before it are left alone until their players change them.
alter table public.profiles drop constraint if exists profiles_username_format;
alter table public.profiles add constraint profiles_username_format
  check (display_name = '' or display_name ~ '^[A-Za-z0-9_]{3,20}$') not valid;

-- Is a name free? {"available": bool}. A badly formed name is never
-- available. Callable before signing in (the sign-up form asks), and a
-- signed-in player's own name counts as available to them. It reveals only
-- whether a name is in use, never who uses it.
create or replace function public.username_available(p_name text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if p_name is null or p_name !~ '^[A-Za-z0-9_]{3,20}$' then
    return jsonb_build_object('available', false);
  end if;
  return jsonb_build_object('available', not exists (
    select 1
    from public.profiles p
    where lower(p.display_name) = lower(p_name)
      and (me is null or p.user_id <> me)
  ));
end;
$$;

revoke all on function public.username_available(text) from public;
grant execute on function public.username_available(text) to anon, authenticated;

-- Titles: a title the player has earned in the game, shown by their name on
-- friends' boards. Only known titles; earned on the phone (restoring the
-- whole village makes a Village Keeper), so it's a badge, never a reward.
alter table public.profiles add column if not exists title text not null default '';
alter table public.profiles drop constraint if exists profiles_title_known;
alter table public.profiles add constraint profiles_title_known
  check (title in ('', 'village_keeper'));

-- friends_daily and friends_week, as before, plus each player's title.
create or replace function public.friends_daily(p_day integer) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  result jsonb;
begin
  if me is null then
    raise exception 'Please sign in again.' using errcode = '42501';
  end if;
  with circle as (
    select me as id
    union select case when f.a = me then f.b else f.a end from public.friendships f where f.a = me or f.b = me
  ), board as (
    select t.user_id, t.seconds, coalesce(p.display_name, '') as name, coalesce(p.avatar, 'village') as avatar,
           coalesce(p.title, '') as title
    from public.daily_times t
    join circle c on c.id = t.user_id
    left join public.profiles p on p.user_id = t.user_id
    where t.day = p_day
    order by t.seconds, t.created_at
    limit 50
  )
  select jsonb_build_object(
    'friends', (select count(*) - 1 from circle),
    'times', coalesce(jsonb_agg(jsonb_build_object('name', b.name, 'avatar', b.avatar, 'title', b.title, 'seconds', b.seconds, 'me', b.user_id = me) order by b.seconds), '[]'::jsonb)
  ) into result from board b;
  return result;
end;
$$;

create or replace function public.friends_week(p_day integer) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  week_start integer;
  result jsonb;
begin
  if me is null then
    raise exception 'Please sign in again.' using errcode = '42501';
  end if;
  if p_day is null or p_day < 19000 or p_day > 100000 then
    return jsonb_build_object('friends', 0, 'week_start', 0, 'rows', '[]'::jsonb);
  end if;
  -- Day 0 (1 Jan 1970) was a Thursday, so (day + 3) % 7 is 0 on Mondays.
  week_start := p_day - ((p_day + 3) % 7);
  with circle as (
    select me as id
    union select case when f.a = me then f.b else f.a end from public.friendships f where f.a = me or f.b = me
  ), week as (
    select t.user_id, count(*)::integer as days, sum(t.seconds)::integer as seconds
    from public.daily_times t
    join circle c on c.id = t.user_id
    where t.day between week_start and week_start + 6
    group by t.user_id
  ), board as (
    select w.user_id, w.days, w.seconds, coalesce(p.display_name, '') as name, coalesce(p.avatar, 'village') as avatar,
           coalesce(p.title, '') as title
    from week w
    left join public.profiles p on p.user_id = w.user_id
    order by w.days desc, w.seconds asc
    limit 50
  )
  select jsonb_build_object(
    'friends', (select count(*) - 1 from circle),
    'week_start', week_start,
    'rows', coalesce((select jsonb_agg(jsonb_build_object('name', b.name, 'avatar', b.avatar, 'title', b.title, 'days', b.days, 'seconds', b.seconds, 'me', b.user_id = me) order by b.days desc, b.seconds asc) from board b), '[]'::jsonb)
  ) into result;
  return result;
end;
$$;

revoke all on function public.friends_daily(integer) from public, anon;
revoke all on function public.friends_week(integer) from public, anon;
grant execute on function public.friends_daily(integer) to authenticated;
grant execute on function public.friends_week(integer) to authenticated;

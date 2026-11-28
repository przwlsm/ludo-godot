-- Mosswick friends and daily times: players linked by an invite (or by
-- entering each other's code) see each other's time on the daily puzzle.
-- Needs 20261123000000_accounts.sql and 20261125000000_invites.sql first.
--
-- Like the invites, the tables are closed to clients; players reach them only
-- through the functions at the bottom. A friend sees your keeper name, panda
-- avatar and daily times, nothing else.

create table if not exists public.friendships (
  a uuid not null references auth.users (id) on delete cascade,
  b uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (a, b),
  constraint friendships_ordered check (a < b)  -- one row per pair
);
create index if not exists friendships_by_b on public.friendships (b);

create table if not exists public.daily_times (
  user_id uuid not null references auth.users (id) on delete cascade,
  day integer not null check (day between 19000 and 100000),  -- days since 1970
  seconds integer not null check (seconds between 5 and 86400),
  created_at timestamptz not null default now(),
  primary key (user_id, day)
);

alter table public.friendships enable row level security;
alter table public.daily_times enable row level security;
revoke all on public.friendships, public.daily_times from anon, authenticated;

-- An invite makes the two players friends.
create or replace function public.referral_makes_friends() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.friendships (a, b)
    values (least(new.invitee, new.inviter), greatest(new.invitee, new.inviter))
    on conflict do nothing;
  return new;
end;
$$;

drop trigger if exists referrals_friends on public.referrals;
create trigger referrals_friends after insert on public.referrals
  for each row execute function public.referral_makes_friends();

-- Invites made before this migration count too.
insert into public.friendships (a, b)
  select least(invitee, inviter), greatest(invitee, inviter) from public.referrals
  on conflict do nothing;

-- Adds the owner of an invite code as a friend (no lamps: that is what
-- redeem_invite is for). Answers {"result": added | unknown | own | already
-- | full, "name": their keeper name}.
create or replace function public.add_friend(p_code text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  wanted text := upper(btrim(coalesce(left(p_code, 32), '')));
  friend uuid;
  friend_name text;
begin
  if me is null then
    raise exception 'Please sign in again.' using errcode = '42501';
  end if;
  if wanted !~ '^[2-9A-HJ-NP-Z]{6}$' then
    return jsonb_build_object('result', 'unknown');
  end if;
  select c.user_id into friend from public.invite_codes c where c.code = wanted;
  if friend is null then
    return jsonb_build_object('result', 'unknown');
  end if;
  if friend = me then
    return jsonb_build_object('result', 'own');
  end if;
  if (select count(*) from public.friendships f where f.a = me or f.b = me) >= 200 then
    return jsonb_build_object('result', 'full');
  end if;
  select coalesce(max(p.display_name), '') into friend_name from public.profiles p where p.user_id = friend;
  insert into public.friendships (a, b) values (least(me, friend), greatest(me, friend)) on conflict do nothing;
  if not found then
    return jsonb_build_object('result', 'already', 'name', friend_name);
  end if;
  return jsonb_build_object('result', 'added', 'name', friend_name);
end;
$$;

-- Records the player's time on a daily puzzle. The first time for a day
-- counts; replays don't change it. The day must be today give or take one
-- (time zones), so old days can't be filled in later.
create or replace function public.post_daily_time(p_day integer, p_seconds integer) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  today integer := floor(extract(epoch from now()) / 86400)::integer;
begin
  if me is null then
    raise exception 'Please sign in again.' using errcode = '42501';
  end if;
  if p_day is null or p_day < today - 1 or p_day > today + 1 or p_seconds is null or p_seconds < 5 or p_seconds > 86400 then
    return jsonb_build_object('result', 'refused');
  end if;
  insert into public.daily_times (user_id, day, seconds) values (me, p_day, p_seconds) on conflict do nothing;
  return jsonb_build_object('result', case when found then 'saved' else 'kept' end);
end;
$$;

-- The player's and their friends' times on a day, fastest first.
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
    select t.user_id, t.seconds, coalesce(p.display_name, '') as name, coalesce(p.avatar, 'village') as avatar
    from public.daily_times t
    join circle c on c.id = t.user_id
    left join public.profiles p on p.user_id = t.user_id
    where t.day = p_day
    order by t.seconds, t.created_at
    limit 50
  )
  select jsonb_build_object(
    'friends', (select count(*) - 1 from circle),
    'times', coalesce(jsonb_agg(jsonb_build_object('name', b.name, 'avatar', b.avatar, 'seconds', b.seconds, 'me', b.user_id = me) order by b.seconds), '[]'::jsonb)
  ) into result from board b;
  return result;
end;
$$;

revoke all on function public.referral_makes_friends() from public, anon, authenticated;
revoke all on function public.add_friend(text) from public, anon;
revoke all on function public.post_daily_time(integer, integer) from public, anon;
revoke all on function public.friends_daily(integer) from public, anon;
grant execute on function public.add_friend(text) to authenticated;
grant execute on function public.post_daily_time(integer, integer) to authenticated;
grant execute on function public.friends_daily(integer) to authenticated;

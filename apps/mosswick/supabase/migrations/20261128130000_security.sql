-- Mosswick security pass (2026-11-28). Needs every earlier migration.
--
-- 1. An account keeps the email it was made with. With email confirmation
--    off, Supabase would apply an email change at once, unproven; that would
--    let a squatter keep an address's account after its owner proves it, or
--    let one inbox verify many accounts.
-- 2. Proving the email locks the account to its owner in the same
--    transaction: every other login ends and any password stops working
--    (players sign in with emailed codes). Before, the phone did this after
--    the fact and could miss it.
-- 3. Invite lamps are paid once per inbox, ever, even across deleted
--    accounts. Gmail-style aliases (dots, +tags) count as one inbox. Only a
--    hash of the address is kept.
-- 4. Wrong invite or friend codes are limited per account per day, so codes
--    can't be guessed to find strangers.
-- 5. Keeper names can't hide control or direction-changing characters.
-- 6. Table and function permissions are set explicitly.


-- 1. Keep the account's email.
create or replace function public.keep_account_email() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if old.email is not null and new.email is distinct from old.email then
    raise exception 'A Mosswick account keeps the email it was made with.' using errcode = '42501';
  end if;
  return new;
end;
$$;

drop trigger if exists users_keep_email on auth.users;
create trigger users_keep_email before update of email on auth.users
  for each row execute function public.keep_account_email();


-- 3. One reward per inbox.
create table if not exists public.rewarded_inboxes (
  inbox text primary key check (inbox ~ '^[0-9a-f]{64}$'),
  created_at timestamptz not null default now()
);
alter table public.rewarded_inboxes enable row level security;

-- The SHA-256 of an address with aliases folded together: lower case, no
-- "+tag", and for Gmail no dots.
create or replace function public.inbox_key(p_email text) returns text
language sql immutable set search_path = ''
as $$
  with parts as (
    select split_part(split_part(lower(btrim(p_email)), '@', 1), '+', 1) as local,
           split_part(lower(btrim(p_email)), '@', 2) as domain
  )
  select encode(sha256(convert_to(
    case when domain in ('gmail.com', 'googlemail.com') then replace(local, '.', '') || '@gmail.com'
         else local || '@' || domain end, 'UTF8')), 'hex')
  from parts
$$;


-- 2. Proving the email: record it and lock the account to this login.
create or replace function public.confirm_email() returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  this_login uuid := nullif(auth.jwt() ->> 'session_id', '')::uuid;
  proved boolean;
  added integer;
begin
  if me is null then
    raise exception 'Please sign in again.' using errcode = '28000';
  end if;
  select exists (
    select 1 from jsonb_array_elements(coalesce(auth.jwt() -> 'amr', '[]'::jsonb)) as m(entry)
    where m.entry ->> 'method' in ('otp', 'magiclink', 'recovery')
  ) into proved;
  if not proved then
    return jsonb_build_object('verified', exists (select 1 from public.email_checks e where e.user_id = me), 'newly', false);
  end if;
  insert into public.email_checks (user_id) values (me) on conflict (user_id) do nothing;
  get diagnostics added = row_count;
  if added > 0 then
    -- Whoever made the account before its owner proved the email: out.
    delete from auth.sessions s where s.user_id = me and s.id is distinct from this_login;
    update auth.users set encrypted_password = '' where id = me;
    perform public.pay_referral(me);  -- an invite may have been waiting on this
  end if;
  return jsonb_build_object('verified', true, 'newly', added > 0);
end;
$$;


-- 3. Pays a referral once the friend has verified their email and solved
-- enough levels, and only if that inbox was never paid for before.
create or replace function public.pay_referral(p_invitee uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  rules public.invite_rules;
  ref public.referrals;
  solved_levels integer;
  paid integer;
  inbox text;
  invitee_name text;
  inviter_name text;
begin
  select * into ref from public.referrals where invitee = p_invitee and paid_at is null for update;
  if not found then
    return;
  end if;
  if not exists (select 1 from public.email_checks e where e.user_id = p_invitee) then
    return;
  end if;
  select public.inbox_key(u.email) into inbox from auth.users u where u.id = p_invitee;
  if inbox is null or exists (select 1 from public.rewarded_inboxes r where r.inbox = inbox) then
    return;
  end if;
  select * into rules from public.invite_rules where id;
  select coalesce(max(s.solved), 0) into solved_levels from public.saves s where s.user_id = p_invitee;
  if solved_levels < rules.solves_needed then
    return;
  end if;
  -- One payout at a time per inviter, so the cap holds under concurrent saves.
  select c.friends_paid into paid from public.invite_codes c where c.user_id = ref.inviter for update;
  if not found then
    return;
  end if;
  insert into public.rewarded_inboxes (inbox) values (inbox) on conflict do nothing;
  if not found then
    return;  -- paid for this inbox a moment ago
  end if;
  select coalesce(max(p.display_name), '') into invitee_name from public.profiles p where p.user_id = p_invitee;
  select coalesce(max(p.display_name), '') into inviter_name from public.profiles p where p.user_id = ref.inviter;
  update public.referrals set paid_at = now() where invitee = p_invitee;
  if rules.friend_lamps > 0 then
    insert into public.lamp_gifts (user_id, amount, reason, friend_name)
      values (p_invitee, rules.friend_lamps, 'joined_with_code', inviter_name);
  end if;
  if paid < rules.max_friends and rules.inviter_lamps > 0 then
    insert into public.lamp_gifts (user_id, amount, reason, friend_name)
      values (ref.inviter, rules.inviter_lamps, 'friend_joined', invitee_name);
    update public.invite_codes set friends_paid = friends_paid + 1 where user_id = ref.inviter;
  end if;
end;
$$;


-- 4. Wrong codes per account per day.
create table if not exists public.code_misses (
  user_id uuid not null references auth.users (id) on delete cascade,
  day integer not null,
  misses integer not null default 0 check (misses >= 0),
  primary key (user_id, day)
);
alter table public.code_misses enable row level security;

-- True when the player may try another code today.
create or replace function public.may_try_code(p_user uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce((select m.misses from public.code_misses m
                   where m.user_id = p_user and m.day = floor(extract(epoch from now()) / 86400)::integer), 0) < 20
$$;

create or replace function public.count_code_miss(p_user uuid) returns void
language sql security definer set search_path = ''
as $$
  insert into public.code_misses (user_id, day, misses)
    values (p_user, floor(extract(epoch from now()) / 86400)::integer, 1)
    on conflict (user_id, day) do update set misses = public.code_misses.misses + 1
$$;

-- As in 20261125000000_invites.sql, plus the daily limit on wrong codes
-- (answer "slow").
create or replace function public.redeem_invite(p_code text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  rules public.invite_rules;
  wanted text := upper(btrim(coalesce(left(p_code, 32), '')));
  friend uuid;
  friend_paid integer;
  joined_at timestamptz;
begin
  if me is null then
    raise exception 'Please sign in again.' using errcode = '42501';
  end if;
  if wanted !~ '^[2-9A-HJ-NP-Z]{6}$' then
    return jsonb_build_object('result', 'unknown');
  end if;
  select * into rules from public.invite_rules where id;
  if exists (select 1 from public.referrals r where r.invitee = me) then
    return jsonb_build_object('result', 'already');
  end if;
  select u.created_at into joined_at from auth.users u where u.id = me;
  if joined_at is null or joined_at < now() - make_interval(days => rules.join_days) then
    return jsonb_build_object('result', 'too_late');
  end if;
  if not public.may_try_code(me) then
    return jsonb_build_object('result', 'slow');
  end if;
  -- Lock the inviter's row: one join at a time per inviter.
  select c.user_id, c.friends_paid into friend, friend_paid from public.invite_codes c where c.code = wanted for update;
  if friend is null then
    perform public.count_code_miss(me);
    return jsonb_build_object('result', 'unknown');
  end if;
  -- Your own code, or the code of someone you invited.
  if friend = me or exists (select 1 from public.referrals r where r.invitee = friend and r.inviter = me) then
    return jsonb_build_object('result', 'own');
  end if;
  -- Full, or a pile of sign-ups that never played.
  if friend_paid >= rules.max_friends
     or (select count(*) from public.referrals r where r.inviter = friend and r.paid_at is null) >= greatest(rules.max_friends, 1) * 3 then
    return jsonb_build_object('result', 'full');
  end if;
  insert into public.referrals (invitee, inviter) values (me, friend) on conflict (invitee) do nothing;
  if not found then
    return jsonb_build_object('result', 'already');
  end if;
  perform public.pay_referral(me);
  return jsonb_build_object(
    'result', 'joined',
    'paid', exists (select 1 from public.referrals r where r.invitee = me and r.paid_at is not null)
  );
end;
$$;

-- As in 20261128000000_friends.sql, plus the daily limit on wrong codes.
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
  if not public.may_try_code(me) then
    return jsonb_build_object('result', 'slow');
  end if;
  select c.user_id into friend from public.invite_codes c where c.code = wanted;
  if friend is null then
    perform public.count_code_miss(me);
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


-- 5. Clean keeper names: no control characters, soft hyphens, zero-width or
-- direction-changing marks.
alter table public.profiles drop constraint if exists profiles_display_name_clean;
alter table public.profiles add constraint profiles_display_name_clean
  check (display_name !~ '[\u0001-\u001F\u007F-\u009F­​-‏ -‮⁠-⁯﻿]');


-- 6. Permissions, explicitly. Players may read and write their own save and
-- profile rows (Row Level Security picks the row), read their own email
-- check, and call the player functions; nothing else.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
grant select, insert, update on public.saves, public.profiles to authenticated;
grant select on public.email_checks to authenticated;

revoke all on all functions in schema public from public, anon, authenticated;
grant execute on function public.my_invite() to authenticated;
grant execute on function public.redeem_invite(text) to authenticated;
grant execute on function public.collect_gifts() to authenticated;
grant execute on function public.add_friend(text) to authenticated;
grant execute on function public.post_daily_time(integer, integer) to authenticated;
grant execute on function public.friends_daily(integer) to authenticated;
grant execute on function public.confirm_email() to authenticated;

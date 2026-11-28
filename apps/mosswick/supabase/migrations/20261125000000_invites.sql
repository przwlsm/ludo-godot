-- Mosswick invites: a friend who joins with a player's invite code and then
-- solves a few levels earns both of them hint lamps.
--
-- The phone never decides a reward. These tables are closed to clients (Row
-- Level Security on, no policies, no grants); players reach them only through
-- the security definer functions at the bottom, which check every rule.
--
-- The amounts live in public.invite_rules. Change them in the Table Editor at
-- any time; the app reads them from my_invite(), so no app update is needed.

create table if not exists public.invite_rules (
  id boolean primary key default true check (id),            -- a single row
  inviter_lamps integer not null default 20 check (inviter_lamps between 0 and 200),
  friend_lamps integer not null default 20 check (friend_lamps between 0 and 200),
  max_friends integer not null default 20 check (max_friends between 0 and 1000),
  solves_needed integer not null default 5 check (solves_needed between 0 and 1000),
  -- A code can only be entered by an account this many days old or younger.
  join_days integer not null default 14 check (join_days between 1 and 365)
);
insert into public.invite_rules (id) values (true) on conflict (id) do nothing;

create table if not exists public.invite_codes (
  user_id uuid primary key references auth.users (id) on delete cascade,
  code text not null unique check (code ~ '^[2-9A-HJ-NP-Z]{6}$'),
  -- Friends paid for, ever. It never goes down, so deleting a friend's account
  -- can't reopen a place under the cap.
  friends_paid integer not null default 0 check (friends_paid >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.referrals (
  invitee uuid primary key references auth.users (id) on delete cascade,  -- one code per account, ever
  inviter uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  paid_at timestamptz,
  constraint referrals_not_self check (invitee <> inviter)
);
create index if not exists referrals_by_inviter on public.referrals (inviter);

-- Lamps waiting for a player. The app collects them with collect_gifts().
create table if not exists public.lamp_gifts (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  amount integer not null check (amount between 1 and 1000),
  reason text not null check (reason in ('friend_joined', 'joined_with_code')),
  friend_name text not null default '' check (char_length(friend_name) <= 20),
  created_at timestamptz not null default now(),
  collected_at timestamptz
);
create index if not exists lamp_gifts_waiting on public.lamp_gifts (user_id) where collected_at is null;

alter table public.invite_rules enable row level security;
alter table public.invite_codes enable row level security;
alter table public.referrals enable row level security;
alter table public.lamp_gifts enable row level security;
revoke all on public.invite_rules, public.invite_codes, public.referrals, public.lamp_gifts from anon, authenticated;


-- Pays a referral once the friend has solved enough levels: the friend's
-- lamps always, the inviter's while they are under the cap. Internal: no
-- client may call it.
create or replace function public.pay_referral(p_invitee uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  rules public.invite_rules;
  ref public.referrals;
  solved_levels integer;
  paid integer;
  invitee_name text;
  inviter_name text;
begin
  select * into ref from public.referrals where invitee = p_invitee and paid_at is null for update;
  if not found then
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

-- A friend's backup reports their solved levels: pay the referral when it
-- crosses the line.
create or replace function public.saves_pay_referral() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select 1 from public.referrals r where r.invitee = new.user_id and r.paid_at is null) then
    perform public.pay_referral(new.user_id);
  end if;
  return new;
end;
$$;

drop trigger if exists saves_referral on public.saves;
create trigger saves_referral after insert or update of solved on public.saves
  for each row execute function public.saves_pay_referral();


-- The signed-in player's invite code (made on first ask) and how their
-- invites stand, with the current rules.
create or replace function public.my_invite() returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  rules public.invite_rules;
  my_code text;
  paid integer;
  joined public.referrals;
  joined_at timestamptz;
  alphabet constant text := '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  tries integer := 0;
begin
  if me is null then
    raise exception 'Please sign in again.' using errcode = '42501';
  end if;
  select * into rules from public.invite_rules where id;
  select c.code, c.friends_paid into my_code, paid from public.invite_codes c where c.user_id = me;
  while my_code is null loop
    tries := tries + 1;
    if tries > 10 then
      raise exception 'Could not make an invite code. Please try again.';
    end if;
    my_code := '';
    for i in 1..6 loop
      my_code := my_code || substr(alphabet, 1 + floor(random() * 32)::integer, 1);
    end loop;
    -- Taken by someone else (or made by a call running at the same time):
    -- nothing is inserted, and the read below decides.
    insert into public.invite_codes (user_id, code) values (me, my_code) on conflict do nothing;
    select c.code, c.friends_paid into my_code, paid from public.invite_codes c where c.user_id = me;
  end loop;
  select * into joined from public.referrals r where r.invitee = me;
  select u.created_at into joined_at from auth.users u where u.id = me;
  return jsonb_build_object(
    'code', my_code,
    'friends', paid,
    'waiting', (select count(*) from public.referrals r where r.inviter = me and r.paid_at is null),
    'max_friends', rules.max_friends,
    'inviter_lamps', rules.inviter_lamps,
    'friend_lamps', rules.friend_lamps,
    'solves_needed', rules.solves_needed,
    'joined', joined.invitee is not null,
    'joined_paid', joined.paid_at is not null,
    'can_join', joined.invitee is null and coalesce(joined_at > now() - make_interval(days => rules.join_days), false)
  );
end;
$$;

-- Enters a friend's invite code. Answers {"result": joined | unknown | own |
-- already | too_late | full} and, when joined, whether it paid at once (the
-- player had already solved enough).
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
  -- Lock the inviter's row: one join at a time per inviter.
  select c.user_id, c.friends_paid into friend, friend_paid from public.invite_codes c where c.code = wanted for update;
  if friend is null then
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

-- Hands over the lamps waiting for the signed-in player, once: a gift is
-- marked collected in the same statement that reads it.
create or replace function public.collect_gifts() returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  result jsonb;
begin
  if me is null then
    raise exception 'Please sign in again.' using errcode = '42501';
  end if;
  with taken as (
    update public.lamp_gifts g set collected_at = now()
    where g.user_id = me and g.collected_at is null
    returning g.amount, g.reason, g.friend_name
  )
  select jsonb_build_object(
    'lamps', coalesce(sum(t.amount), 0),
    'gifts', coalesce(jsonb_agg(jsonb_build_object('amount', t.amount, 'reason', t.reason, 'friend', t.friend_name)), '[]'::jsonb)
  ) into result from taken t;
  return result;
end;
$$;

-- Supabase grants new functions to anon and authenticated by default: take
-- that back, then open only the three player calls, to signed-in players.
revoke all on function public.pay_referral(uuid) from public, anon, authenticated;
revoke all on function public.saves_pay_referral() from public, anon, authenticated;
revoke all on function public.my_invite() from public, anon;
revoke all on function public.redeem_invite(text) from public, anon;
revoke all on function public.collect_gifts() from public, anon;
grant execute on function public.my_invite() to authenticated;
grant execute on function public.redeem_invite(text) to authenticated;
grant execute on function public.collect_gifts() to authenticated;

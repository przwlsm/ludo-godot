-- Mosswick: verify the email later.
--
-- Email confirmation is off in Auth, so a player is in as soon as they type
-- an email, and Supabase marks every address confirmed. Whether the player
-- really owns the address is recorded here instead: a row in email_checks.
--
-- Only confirm_email() writes it, and only for a login that was made with a
-- code emailed to the address (the JWT's "amr" says how the session began).
-- A login made at sign-up or with a password proves nothing.
--
-- Invite lamps now wait for the invited friend to verify, so throwaway
-- addresses can't farm them (email confirmation used to slow that down).

create table if not exists public.email_checks (
  user_id uuid primary key references auth.users (id) on delete cascade,
  verified_at timestamptz not null default now()
);

alter table public.email_checks enable row level security;
revoke all on public.email_checks from anon, authenticated;
grant select on public.email_checks to authenticated;

drop policy if exists "own email check: read" on public.email_checks;
create policy "own email check: read" on public.email_checks
  for select to authenticated using (auth.uid() = user_id);


-- Records that the signed-in player proved their email. Answers
-- {"verified": bool, "newly": bool}; "newly" is true the first time, when the
-- app also locks the account to its owner (new password, other logins end).
create or replace function public.confirm_email() returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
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
    perform public.pay_referral(me);  -- an invite may have been waiting on this
  end if;
  return jsonb_build_object('verified', true, 'newly', added > 0);
end;
$$;

revoke all on function public.confirm_email() from public, anon;
grant execute on function public.confirm_email() to authenticated;


-- Same as in 20261125000000_invites.sql, plus: the friend must have verified
-- their email.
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
  if not exists (select 1 from public.email_checks e where e.user_id = p_invitee) then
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

revoke all on function public.pay_referral(uuid) from public, anon, authenticated;

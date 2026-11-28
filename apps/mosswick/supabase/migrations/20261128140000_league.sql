-- Mosswick friends league: this week's daily puzzles among you and your
-- friends. Read only: it ranks the times post_daily_time() already keeps.
-- A week runs Monday to Sunday, in the same day numbers the app posts.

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
    select w.user_id, w.days, w.seconds, coalesce(p.display_name, '') as name, coalesce(p.avatar, 'village') as avatar
    from week w
    left join public.profiles p on p.user_id = w.user_id
    order by w.days desc, w.seconds asc
    limit 50
  )
  select jsonb_build_object(
    'friends', (select count(*) - 1 from circle),
    'week_start', week_start,
    'rows', coalesce((select jsonb_agg(jsonb_build_object('name', b.name, 'avatar', b.avatar, 'days', b.days, 'seconds', b.seconds, 'me', b.user_id = me) order by b.days desc, b.seconds asc) from board b), '[]'::jsonb)
  ) into result;
  return result;
end;
$$;

revoke all on function public.friends_week(integer) from public, anon;
grant execute on function public.friends_week(integer) to authenticated;

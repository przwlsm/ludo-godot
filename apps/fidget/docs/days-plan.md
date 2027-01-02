# Coming back each day

The app is for calm, so players come back because it is nice, never from guilt. No streaks, no loss, no countdowns, no red dots.

## Today's moment

One small task with one toy, about half a minute. `Moments` lists one for each toy; `for_day` goes through all toys before one comes again. `Moment` only watches the toy (hold, reach, or so many times). A thin line fills while it goes on; at the end come three soft notes and a kind word.

## The garden

- 15 seconds of real play bring the day's flower. Shape and colour come from the toy (`GardenPlan.KINDS`).
- Doing today's moment makes that flower glow.
- 30 flowers fill a bowl; a swipe shows earlier bowls. Missed days leave no mark.
- Touching a flower makes it nod, ring one of five notes that always agree, and tell its date.
- New flowers open while the player watches, and are buds on the home page until then.

## Gifts

After 3, 7, 14 and 30 days of play in all, not in a row: galaxy slime, solid gold spinner (real density of gold, so it turns longest), moonlight candles, aurora gyro ball. Told once, on the way back to the home page. "Later" loses nothing: the look is already among the toy's materials. New ones: `Gift.all()` and a material in the toy's data.

## Clock

Days are calendar days on the phone. A clock set back a little brings no second flower; one that once stood far ahead doesn't block the garden. Cheating with the clock harms nobody, so it isn't policed.

## Where

`DayBook` (save `days`), `Moment`, `Moments`, `Gift`, `GardenToy` in application; `GardenPlan` in domain; `presentation/garden`; `TodayCard` and `GiftCard` in `presentation/home`.

## Later

A gentle reminder (off until switched on), a home screen widget, gifts after 30 days.

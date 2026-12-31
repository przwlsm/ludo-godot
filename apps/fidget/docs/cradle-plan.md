# Newton's cradle: plan

Lift a ball, let go, listen. The calm is in the steady click, so the click and
the timing come first. Same method as `spinner-plan.md`: feel is numbers in
`data/toys/cradle.json`, tuned on the phone, not code to rewrite.

## What is measured and what is a guess

| Number | From |
|---|---|
| Swing height fades by 0.103 a second, about 3% energy a bounce | Filmed cradle: Chad Orzel, "Energy dissipation in a physics toy", scienceblogs.com, 2015 |
| Swing time (0.78 s) | Pendulum law, for the 15 cm strings of a desk cradle. The toy is drawn smaller to fit the phone but keeps the big one's time; at its own size it would look hectic |
| Time until it stops: last click 46 s, still at 74 s | Small steel cradles sway together for 40-120 s before stopping, mainly because of friction where the strings hang: Maiti and Ghosh, arXiv 2111.08902 (12 mm balls, 45 mm strings). No timed desk cradle found. A 1.3 m lab cradle takes about 1 h (Hutzler et al., Am. J. Phys. 2004), so size matters |
| Ball size, string length | A normal desk cradle; our choice |
| Brass, ceramic and stone bounce; every click note | **Guesses**, to tune by ear. No measured source found |

## Physics (`domain/cradle/`)

- Five pendulums that touch when their angles meet, 240 steps a second.
- Clicks are settled pair by pair, over and over within a step, as the shock
  runs through a real row. One in, one out; two in, two out, with no special rule.
- Each click is put back to the moment it really happened, so the frame rate
  neither adds nor costs energy.
- Two things slow it: air (less and less as it slows) and the rub of the strings
  on the frame (always the same), which is what really stops it.
- Any ball can be held, one per finger, and pushes its neighbours. Fingers are soft: no bounce, and a duller click.
- Only balls that were apart can click. Balls resting on each other are silent.

## Sound and vibration

- One click for the whole row, louder and brighter the harder it is.
- It comes from the side where the balls met. A click is over in 12-35 ms, so
  the sound must be on its side within 1 ms.
- Measured from the code: soft clicks peak near 0.03, the hardest at 0.28.
- One light tap with each clear click, never the heavy effect, never twice within
  0.2 s, and **none while a ball is held**: run together they feel like an alarm.

## Sensors

| Sensor | Does |
|---|---|
| Gravity | The balls hang towards the real ground. Only the sideways lean counts, and the first 2 degrees are ignored |
| Push | Moving or shaking the phone swings them |
| Near | A hand above calms the swing and muffles the click. After 6 s it counts as a cover, not a hand |
| Light | A dark room turns the lights down |

## Look

Balls are true spheres in one shader: each mirrors its neighbours, the base and
the room. Fast balls blur over the time the frame was open. Steel, brass,
ceramic and stone.

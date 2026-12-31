# Fidget toys: build list

Goal: each toy feels like a real object living inside the phone. Few toys, each
one perfect. We build them **one at a time, in this order**, and start the next
only when the current one passes the checks below. ("fidget" is a working name.)

| # | Toy | Group | Status |
|---|---|---|---|
| 1 | Spinner | Spin | Done |
| 2 | Newton's cradle | Loose and rolling | Done |
| 3 | Bubble popper | Soft | Done |
| 4 | Magnetic slider | Click and snap | Done |
| 5 | Sand tray | Calm | Done |
| 6 | Steel balls in a tray | Loose and rolling | Done |
| 7 | Clicky pen | Click and snap | Done |
| 8 | Magnetic liquid (ferrofluid) | Calm | Done |
| 9 | Singing bowl | Calm | Done |
| 10 | Flip lighter | Click and snap | Done |
| 11 | Combination lock | Click and snap | Done |
| 12 | Slime | Soft | Done |
| 13 | Wind-up music box | Calm | Done |
| 14 | Water with floating lights | Calm | Done |
| 15 | Gyro ball (instead of the gyroscope on a stand, which confused) | Spin | Done |
| 16 | Switches | Click and snap | Done |
| 17 | Dial | Click and snap | Planned |
| 18 | Spinning coin | Loose and rolling | Planned |
| 19 | Squishy ball | Soft | Planned (hardest to make real) |

More ideas, not chosen yet: keyboard keys, ratchet wheel, wind chimes, hourglass,
endless bubble wrap, slinky, iron filings.

Status words: Planned, Next, Building, Feel test, Done.

## A toy is done when

1. Its plan is written and its risky parts are tested before the real code
   (see `spinner-plan.md`), so later changes are numbers, not rewrites.
2. Touch, sound and vibration happen together, with no delay you can notice.
3. It reacts to the phone: tilt, turn and shake, where the real toy would.
4. Its numbers (speed, weight, how it stops) come from a real one, not a guess.
5. It runs smoothly on the test phone (Moto G24 Power).
6. It still feels good on a phone with a basic vibration motor, or with
   vibration off.
7. The user has played it on the phone and says it feels real.

## 1. Spinner: what we know

Full plan: `spinner-plan.md`.

- A real plastic spinner loses about 2.1 rad/s every second over its last 7 s,
  then stops dead. It does not fade out slowly.
  Measured from "Fidget spinner (Yellow) 2026.webm", Wikimedia Commons, CC BY-SA 4.0.
- A better one: about 1.35 rad/s every second, from 140 rad/s, so about 104 s.
  From Rhett Allain's laser experiment, read in secondary sources.
- Sound: the high hiss (4-12 kHz) falls about 30 dB as it slows; the low sound
  hardly changes and may be room noise.
- Look: the arms blur into a see-through disc, then become three arms again.
- Materials change weight, sound and spin time: plastic, steel, brass, ceramic.

## Rules for every toy

- It fits every phone, tablet and foldable, at its real size where there is room.
- It sounds good on the speaker and better with earphones, and survives them
  being plugged in or out. The player's own music keeps playing.
- No ads while playing.
- Sounds are made in code or CC0. The video above is a guide only; none of it
  goes in the game.
- The microphone (blow to spin) is optional and asks first.
- The test phone's motor can't change strength, only timing. Also test on a
  phone with a better motor.

## The order on the home page

The most played toys lie on top (`PlayLog`). Play counts only while the player
touches or moves the toy, at least 15 seconds in all, and counts half after two
weeks. The order changes when the app opens or comes back after ten minutes, never
while the player looks at it. New players see the order in `app.gd`.

## Adding a toy to the app

One `ToyKind` entry in `src/config/app.gd` puts it on the home page and opens it
in the shared toy screen. The toy itself is a `Toy` (application), a `ToyView`
with its shader (presentation) and one data file in `data/toys/`.

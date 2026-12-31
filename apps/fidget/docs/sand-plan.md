# Sand tray: plan

Draw with a finger, rake with two, shake it smooth. Slow and quiet: no clicks,
no vibration, nothing to win.

## What is measured and what is a guess

| Number | From |
|---|---|
| Dry sand stands at 33-35 degrees at most | Wikipedia "Angle of repose" (34), Engineering ToolBox (35), Dartmouth fluid mechanics table (35) |
| Pushing through shallow sand takes the same force at any speed, more with depth and width | APS March Meeting 2005, "Scaling behavior of drag forces in shallow granular media" |
| Shape of a line: flat bottom, walls and ridges at that angle, ridges made of what was dug out | Follows from the two above. No measured cross-section of a finger's line found |
| How deep a finger goes, how much packs down (25%), how fast it smooths, the sound | **Guesses**, to tune by feel |

## How it works

- The surface is 280 x 470 heights, moved by the graphics chip (`SandField`).
  Sand slides to a neighbour only where it is too steep; what one point loses the
  other gets.
- A line is about 6 mm across with its ridges, thinner than a real finger's, so
  the small tray has room for a whole drawing. Its edges break off in crumbs.
- A finger cuts its line and raises the ridges (`SandSpec.profile`). A new line
  cuts through old ones and buries what lies beside it.
- Two fingers more than 13 mm apart are a rake with teeth 3.6 mm apart.
- Shaking takes away the grip between grains, so it evens out in about a second.
  Tilting well away from how the phone is usually held lets it slide downhill.
- The drawing stays when you go to the home page and back. It is not kept when the
  app closes.

## Look, sound, sensors

- Low light from the upper left; ridges throw shadows. Light thrown from
  sand to sand keeps the shadows warm.
- Real grains from a baked tile (`tools/make_grains.py`): 0.16-0.6 mm, dark
  minerals, stained ones and clear quartz, which glints as the phone moves.
- A soft hiss that follows the finger's speed, with single grains when slow.
- Motion: shake and tilt. Light: a dark room dims it. Near: a hand hushes it.

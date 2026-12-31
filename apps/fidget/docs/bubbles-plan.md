# Bubble popper: plan

A silicone sheet of 24 bubbles. Press one: it resists, gives way and stays
inside out. Turn the sheet over and they are all up again. Life size on a phone.
Feel is numbers in `data/toys/bubbles.json`.

## Real physics it is built from

| What | From |
|---|---|
| Bubbles 12-20 mm wide, 8-12 mm tall (sheet included) | A pop-it maker's notes (rysilicone.com) |
| Push at which it snaps: `F = a E h^3 / R`, a = 5.3-8.5 | Abe and Sano, arXiv 2503.20670 (silicone shells) |
| Depth at which it snaps: `e = b h`, b = 1.8-4.5 | the same |
| Shape on the way: the middle turns inside out, bounded by a ring that runs outwards (mirror buckling) | the same |
| Note after the snap: `f = 2.17 c h / L^2`, c = sqrt(E / density) | Pandey, Moulton, Vella, Holmes, arXiv 1310.3703 |
| The snap takes under 5 ms | Gomez, Moulton, Vella, arXiv 1807.05978 (rubber popper) |
| Push drops 40-60% as a rubber dome gives way | Silicone keypad design guides; a pop-it goes further, or it would not stay down |

E: stiffness of the rubber, h: wall, R: radius of the dome, L: its width.
With E = 2 MPa, h = 1 mm: about 2 N (200 g), 2.8 mm, 540 Hz.

**Guesses, to tune by feel:** stiffness of each material, how soft a fingertip
is, how fast it comes down, how long the note rings. No measured pop-it force
or recording was found.

## How it works

- Each bubble is a mass on a spring with two resting places. Nothing says "now
  pop": it snaps when the finger's push beats the dome, and
  pressing near its edge takes longer.
- The glass can't feel force, so a finger is taken to come down at a finger's
  speed and to be soft. A bubble gives way about 20-35 ms after the touch.
  A push goes on until the bubble gives way, so the quickest tap or glide never misses. (A real
  one can be missed; on glass that only feels like a fault.)
- Glide over a row and each one pops as the finger passes.
- Turning: swipe from the edge or beside the sheet, or anywhere when all are
  down. Turning the phone face down and back within 4 s does it too; longer
  is someone lying in bed under the phone. What was down is up on
  the other side, mirrored.
- Sound: each bubble has its own note (a few percent apart, as moulded rubber
  has), louder the harder it snaps, from its own side.
- Vibration: one short tap a pop. Nothing while only pressing or turning.
- Light sensor: the "night" rubber glows in a dark room.

# Floating lights: the plan

A dish of dark water at night, seen from above, with small candles floating on it.
Research notes for whoever builds it. "Worked out" means computed by us from the
named formula; "measured ourselves" means measured in a photo, film or recording.
Clean water at 20 °C: surface tension 0.0728 N/m, density 998 kg/m3, viscosity 1.0e-6 m2/s.

## The five things that matter most

1. Nothing on water moves slower than 23 cm/s, and a ring leaves a flat, calm
   middle behind it. A 10 cm dish is crossed in under half a second.
2. The candles bob at about 3 Hz and stop within a second. They drift for ten.
3. The water is nearly black, right up to the candle. The candle's glow lies on the
   candle, the rim and the reflections, not on the water.
4. A reflection is about a tenth as bright as the thing, and redder. Ripples break it into bars.
5. The sound of water is bubbles: short notes of 700-3500 Hz, gone in 10-60 ms.

## Waves

Worked out from the standard rule for ripples: speed2 = (g/k + tension x k / density) x tanh(k x depth), k = 2 pi / wavelength.

| Wavelength (cm) | Times a second | Crest speed (cm/s) | Speed of the group (cm/s) | Fades to 37% in: clean water | with a skin on it |
|---|---|---|---|---|---|
| 0.3 | 132 | 40 | 58 | 0.11 s | 0.05 s |
| 0.5 | 63 | 31 | 45 | 0.32 s | 0.11 s |
| 1 | 25 | 25 | 31 | 1.3 s | 0.36 s |
| **1.7** | **13.5** | **23.1, the slowest** | 23 | 3.7 s | 0.83 s |
| 3 | 8.3 | 25 | 18.6 | 11 s | 1.9 s |
| 4.4 | 6.4 | 28 | **17.8, the slowest** | - | - |
| 5 | 5.9 | 29 | 18 | 32 s | 3.7 s |
| 10 | 4.0 | 40 (39 if 3 cm deep) | 21 | 127 s | 9 s |

- "Clean" is 2 x viscosity x k2. "With a skin" is a film that does not stretch:
  k x sqrt(viscosity x angular frequency / 2) / 2. Dust, soap and wax make such a film, so
  a real dish lies between the two, **nearer the skin (our judgement)**.
- Films raise the damping two to four times, says a review seen only as a search
  summary. Davies and Vose 1965 measured it; their paper could not be opened.
- 3 cm of water already counts as deep for every ripple. No depth needed in the ripple rule.

### The ring from a finger

Worked out by adding up all the waves above, with a skin on the water, for a round
dent let go at once. Open water, no walls. Heights are for a dent 1 mm deep.

| After | Tallest crest is at | Its height, dent 12 mm wide | Outside it |
|---|---|---|---|
| 0.1 s | 16 mm | 0.15 mm | hardly anything yet |
| 0.2 s | 40 mm | 0.10 mm | one more crest at 57 mm |
| 0.3 s | 64 mm | 0.065 mm | crests at 80, 92, 102 mm |
| 0.4 s | 88 mm | 0.03 mm | a crest at 104 mm |

- The tallest crest runs at 24 cm/s. The short ripples run ahead of it, closer
  together the further out: gaps of 16, 12, 10 mm after 0.3 s. That order is what looks real.
- After 0.1 s the middle is flat. The calm disc grows at about 18 cm/s.
- In a dish 10 cm wide the ring meets the wall after 0.2 s, turns back and crosses itself.
- A finger dragged slower than 23 cm/s makes no V-shaped wake of waves. Faster, it does.
- **Not found:** a measured height or shape of the ring from a real fingertip.

## Sloshing when the phone tilts

Worked out. Round dish, side to side: k = 1.841 / radius. Fading by Case and Parkinson's
1957 theory (their tests agreed with it). Our sum gives 0.00420 where a published
table (arXiv 2207.06907, 5 cm radius) has 0.00419.

| Dish width | Water depth | Side to side | Ring-shaped mode | Fades to 37% in: clean | with a skin |
|---|---|---|---|---|---|
| 7 cm | 3 cm | 3.5 Hz | 5.4 Hz | 10.6 s | 5.3 s |
| 8 cm | 3 cm | 3.2 Hz | 5.0 Hz | 12 s | 6.1 s |
| 10 cm | 2 cm | 2.4 Hz | 4.3 Hz | 12 s | 6.1 s |
| **10 cm** | **3 cm** | **2.7 Hz** | **4.4 Hz** | **15 s** | **7.5 s** |
| 10 cm | 4 cm | 2.9 Hz | 4.5 Hz | 17 s | 8.2 s |
| 12 cm | 3 cm | 2.4 Hz | 4.0 Hz | 17.5 s | 8.7 s |

- That is 0.3-1% of critical. Candles take energy out too, and water that clings to the
  wall adds more (doi 10.1017/jfm.2017.860, read as a summary: at small swings it acts like dry friction). **How much
  faster a dish with candles calms down was not found.** 2-4 s is our guess.
- Held at 10 degrees, the level in a 10 cm dish stands 8.8 mm higher at one side.
  Slowly tilted, the water just stays level: the dish moves, not the water.
- Shaken near 2.7 Hz it builds up strongly. Cap it below the breaking point.

## Candles

| Number | From |
|---|---|
| Floating candle: 45 mm wide, 25 mm tall, burns 4 h. A pack of 24 is 0.66 kg, so at most 27 g each | IKEA Fenomen, shop page (the UK page read directly; a search summary said 40 x 20 mm) |
| Others: 45 x 30 mm, 4.5 h; 50 x 30 mm, 4 h; 76 x 25-38 mm, 3.5-8 h | igefa, Wenzel, Hyoola and others, search summaries |
| Tealight 38 x 16 mm | Wikipedia. A pack of 100 is 1.30 kg, so at most 13 g each (IKEA Glimma) |
| Wax floats with about nine tenths under water | density about 0.9, textbook value |
| 27 g on 45 mm sits 17 mm deep on average; a 13 g tealight in its cup 11.5 mm of 16 | worked out |
| 3-inch candle in a glass: domed top, wide shoulders, waterline just below the shoulder | seen in "Floating wedding candles.jpg" |

### Bobbing

The best source is arXiv 2501.04857: plastic discs of 0.95 g/cm3, 15-60 mm wide and
5-20 mm thick, bobbing on 5 cm of water. **Measured: 2-6 Hz, slower when wider or
thicker, with a damping of 2-4 per second.** Their formula, with our candles:

| Candle | Bobs at | Settles (fades to 37%), worked out from the waves it sends out |
|---|---|---|
| Tealight, 38 mm, 13 g | 3.7 Hz | about 0.3 s, one swing |
| Floating candle, 45 mm, 27 g | 3.1 Hz | about 0.5 s, one or two swings |
| 76 x 38 mm, 155 g if a plain cylinder | 2.3 Hz | about 0.5 s, one swing |

- So a pushed candle dips once or twice and sends out its own ring, about 13-19 cm from
  crest to crest: in a dish that is a gentle lift of the whole surface, not a ripple.
- On waves longer than about three times its width a candle simply rides, tilting with the
  slope. Ripples under 2 cm hardly move it; they bounce off its side. (Our judgement.)
- Rocking: 1-3 Hz worked out for plain cylinders, very sensitive to shape. Treat as a guess.

### Drifting

- Worked out with ordinary plate and bluff-body drag: a candle pushed to 5 cm/s is still
  doing 0.5 cm/s after 13-17 s, having gone 17-22 cm. In a dish it reaches the wall first.
  Nobody's measurement was found.
- Tilt: the candle goes with the water, so let the water's own flow carry it.
- **Not found:** a measured drift speed from a flame's own warm air.

### Pulling together (the Cheerios effect)

| Number | From |
|---|---|
| The pull falls to 37% every 2.7 mm of gap (the capillary length of water) | Vella and Mahadevan 2005; same decay for discs, Ho, Pucci and Harris 2019, as given in arXiv 2403.01097 |
| Spheres 0.3 mm in radius in water crept together over seconds, film at one frame a second | Vella and Mahadevan, figure 8 |
| Spheres 3.2 mm wide in a very thick liquid: 0.01-0.07 mm/s; 18.5 mm apart took 13000 s | arXiv 1104.3820. Too thick to use for water |
| Cheerio-sized discs: about the weight of a mosquito; stronger than theory when very close, because they tilt towards each other | ScienceDaily on Ho et al. |

For candles nothing measured was found. Worked out for two 45 mm candles whose wax bends
the water by 17 degrees (water meets smooth paraffin at 105-112 degrees; Ray and Bartell 1953 have 112):

| Gap | Pull | Time to touch |
|---|---|---|
| 5 mm | 26-28 micronewtons | about 2 s |
| 10 mm | 4 | about 7 s |
| 15 mm | 0.7 | about 20 s |
| 20 mm | 0.12 | about 50 s |
| 30 mm and more | nothing | never, in practice |

- Fastest just before they touch: about 3-5 mm/s each. Then they stay together, gently.
- Wax pushes the water down; clean glass and wet metal pull it up. Like attracts like,
  so wax candles **keep a little away from a wet glass wall** and gather with each other.
  In the Diwali photograph below, two groups of three candles do touch.

## The flame

| Number | From |
|---|---|
| Height above the wax = 3.85 x wick^0.634, width = 3.38 x wick^0.201 (mm, paraffin, thin wick 0.7-1.5 mm) | Sunderland, Quintiere et al. 2011, measured |
| So an 8 mm wick gives 14 x 5 mm; 12 mm gives 19 x 6 mm | worked out |
| Big floating candle: 27 mm tall, 8 mm wide | measured ourselves in "Floating wedding candles.jpg", taking the candle as 76 mm |
| From straight above the flame is a spot about 32 x 31 px on a candle of 118 px: 0.27 of its width | measured ourselves in the Diwali photograph |
| **A single candle in still air does not flicker regularly** | arXiv 2207.02019, measured |
| Three candles bundled flicker at about 10 Hz; a disturbed single flame about 5 Hz for a moment | same paper and a Hackaday log, search summaries |
| 1 candela, 13 lumens, 77 W | Wikipedia, "Candle" |
| Brightest part about 16 000 cd/m2 | a measurement on amper.ped.muni.cz |
| 1850 K | Wikipedia, "Color temperature" |

So: steady, with a slow lean and stretch when a draught or a push comes, a short shiver of 5-10 Hz, then steady again. How often a real one shivers was not measured.

Pure glow colours, worked out from Planck's law, brightest channel at full:

| Kelvin | Colour | Linear red, green, blue |
|---|---|---|
| 1700 | #FF7A00 | 1, 0.195, 0 |
| **1850** | **#FF8400** | **1, 0.231, 0** |
| 2000 | #FF8D15 | 1, 0.267, 0.008 |
| 2200 | #FF982F | 1, 0.314, 0.028 |
| 2700 | #FFAE59 | 1, 0.424, 0.100 |
| 4100 (often given for moonlight; no source checked) | #FFD6AA | 1, 0.676, 0.404 |

Cameras and eyes correct this towards yellow: lit wax in the photographs is #FFE287, not #FF8400.
Use 1850 K for the light, and let exposure make the flame itself almost white.

## How water reflects

Worked out (Fresnel, water 1.333). The angle is measured from looking straight down.

| 0-30° | 45° | 60° | 70° | 75° | 80° | 85° |
|---|---|---|---|---|---|---|
| 2% | 2.8% | 6% | 13% | 21% | 35% | 58% |

A flame is so bright that 2% of it still shows almost full. Lit wax at 2% nearly vanishes.

How far the reflection of a flame 25 mm above the water spreads, worked out with rays,
eye 60 cm away, size of the area where sparkles can appear (length x width, mm):

| Looking from | Ripples up to 2° steep | 5° | 10° |
|---|---|---|---|
| straight above | 3 x 3 | 8 x 8 | 17 x 17 |
| 30° | 4 x 3 | 10 x 8 | 22 x 17 |
| 45° | 6 x 3 | 16 x 8 | 34 x 17 |
| 60° | 11 x 3 | 30 x 8 | 72 x 17 |
| 70° | 22 x 3 | 60 x 7 | 148 x 17 |

- A 1.7 cm ripple is 5° steep when only 0.24 mm high; a 6 cm wave when 0.84 mm high.
- **From straight above, a candle hides its own reflection**: 17 mm of spread is less than
  the 45 mm candle. The mirror spot lies 14 mm from
  the candle's middle at 30°, 24 mm at 45°, 40 mm at 60°, so it only clears a 45 mm candle
  from about 45° on. Look down at such a slant, or show the flame reflected in the slopes of passing rings.

## Photographs we measured ourselves

All from Wikimedia Commons. References only; nothing of them goes in the game. Colours are
as the camera saved them, so the brightness ratios are approximate.

| Photograph | Seen from | What we measured |
|---|---|---|
| **Floating candles on Diwali day.jpg**, CC BY 2.0 | straight above | Nine candles, each 0.155 of the bowl's width. Flame #FFFFFE. Wax #FFD677 near the wick, #FFE287 at its edge; dimmer ones #EC9834-#FDC160. **Four pixels past the edge the water is #531A02, then #3F1000-#481601 everywhere.** Table #1F0801-#360E00. The brightest thing after the candles is the glass rim, #A15411-#CC6E20 |
| **Floating paper lanterns ... Tokyo; July 2012 (04).jpg**, CC BY 2.0 | down at a slant, close | Lantern wall #FDDBC0-#FEE7D4. Its reflection #6C4723-#775125: **10-12% as bright**, same shape, soft. Water #05030E-#06040F. Beside a lantern the glow is #1B0E0E at the edge and gone after 10-15% of its width |
| **Eiheiji TourouNagashi.jpg**, CC BY-SA 3.0 | low, far | Below one lantern (its height = 1): solid mirror to 0.7, #BD8342; #9B5023 at 1; #732A15 at 1.3; #54180A at 1.7; #310A05 at 2; single thin bars to 4.7; then black #010000. As wide as the lantern all the way. Bars are level, bright ones #FBAB75 |
| Floating paper lanterns ... (01).jpg, CC BY 2.0 | far, at dusk | Water under a blue sky #01041A, in shadow #000000 |
| Floating wedding candles.jpg, public domain | side | Shape of the candle, the flame's size |

Film: "Japan, Yokohama - Ooka river toronagashi 2016 1.webm", CC BY 3.0. Lantern #C7772D, brightest
#FCB769, water #070005. A moored lantern's brightness changes by only 1.2%, slowly (0.3-0.6 times a
second). We cannot tell whether a real candle is inside.

For the picture:

- Water: #05030E where it reflects night sky, up to #3F1000 where a pale bottom is lit from above.
- No round halo painted on the water. Any bloom should end within about 15% of the candle's width.
- Reflection: linear brightness x 0.02-0.12 by angle, greener and bluer parts fading first.
- Warm light belongs on the wax, the rim of the dish and the neighbours' sides.

## Sound

Measured ourselves in recordings from Wikimedia Commons. A guide only; none goes in the game.

| Recording | What is heard |
|---|---|
| Water sound 02.ogg, CC BY-SA 4.0 (drops and trickling) | 22 clear notes: 846-2924 Hz for the middle 80%, half below 2130 Hz. 20 dB weaker after 7-59 ms, typically 13 |
| Water sound 01.ogg, CC BY-SA 4.0 | 19 clear notes: 943-3898 Hz, half below 2690. 20 dB weaker after 13-106 ms, typically 28 |
| Bathtub water splashes.ogg, public domain (a small plastic stand dipped in a bath) | Low, round notes of 320-880 Hz lasting 50-100 ms, and 1000-2500 Hz lasting 20-40 ms. The dip itself is a broad burst; the note follows 5-33 ms later and peaks 2-11 dB higher |
| Welling rivulet in the woods.ogg, public domain | 1081-2754 Hz, half below 1540; 20 dB weaker after 13-26 ms |
| Suikinkutsu recording.ogg, CC BY-SA 3.0 (drops in a buried jar) | 1248, 1500, 1680, 1900 Hz, ringing on: 40-70 dB/s, over 0.3 s for 20 dB. A drop every 0.5-1.5 s |
| Het kabbelen van water, CC BY-SA 3.0 (lapping) | A lap every 1-1.6 s, sometimes 0.3 or 3 s apart. Swings of 16 dB between quiet and loud |

One drop, close up (the clearest notes of Water sound 01 and 02):

| | Measured | Bubble theory |
|---|---|---|
| 667 Hz | fades 600 dB/s | 460 |
| 2280 Hz | 4100 | 2180 |
| 2780 Hz | 5500 | 2820 |
| 3360 Hz | 5600-5900 | 3620 |

- The note grows in 1-3 ms. All other sound is then 14-27 dB weaker. It stays within 2% of its pitch, or rises by up to 8%.
- Real notes fade 1.3-2 times as fast as the theory. Very short ones are at the limit of what our filter can show.

Share of the sound in each octave, dB below the whole:

| Hz | 125 | 250 | 500 | 1000 | 2000 | 4000 | 8000 |
|---|---|---|---|---|---|---|---|
| Lapping | -14 | -12 | -9 | -8 | -7 | -6 | -12 |

| Hz | 125-250 | 250-500 | 500-1000 | 1000-2000 | 2000-4000 | 4000-8000 | above 8000 |
|---|---|---|---|---|---|---|---|
| Dipping (bath) | -14 | -12 | -8 | -6 | -8 | -10 | -12 |
| Drops (Water sound 02) | -26 | -18 | -9 | -8 | -3 | -7 | -23 |

### The recipe

- Bubble: frequency = 3 / radius (in m). Fades at d = 0.13/r + 0.0072/r^1.5 per second, x 8.7 for dB/s.
  Pitch rises as f x (1 + 0.1 x d x t). From van den Doel 2005, who had 19 people listen: bubbles of
  **2-7 mm radius, 430-1500 Hz, sound most like a water drop**. Above 3000 Hz they sound like a mere tick.
- A 4 mm drop falling 86 mm: bubble at 7.9-8.7 kHz, in two of five tests 11.7-12.2. The splash itself
  is nearly silent, the bubble makes the plink. Drops under 1 mm or over 5 mm do not reliably
  trap one (Phillips, Agarwal and Jordan 2018).
- Finger down: a soft burst, mostly 500-4000 Hz, 10-20 ms; then, not every time, one bubble 5-33 ms later.
  Finger up: one or two higher bubbles as the drop falls back. **This is put together from the
  bath recording and the drops: no recording of a finger touching water was found.**
- Tilt: lapping. Laps follow the slosh, one per swing against the wall, not a loop.
- Levels are only relative; none of the recordings says how loud it was in the room.

## What is real and what is a guess

- Measured by others: bobbing and its damping, flame size, no steady flicker, drop sounds, the 2.7 mm
  reach of the pull, tension and damping theory checked in cylinders.
- Measured by us: everything in the photographs and recordings.
- Worked out: wave speeds, the ring, sloshing, drift, the candles' pull, reflection sizes.
- Guessed: how dirty the water's skin is, how fast a dish with candles calms, rocking, how
  often a flame shivers, what a finger's touch sounds like.
- Not found: a fingertip's ring measured, candles attracting each other measured, drift speeds,
  sound levels in the room, a tealight's own flame size, a floating candle weighed by itself,
  a photo of plain candles on dark water at a slant (the lanterns stand in for them).

## Suggestions for the builder

- Water: a height grid. A plain wave equation has one speed for all ripples and will
  look wrong; add the surface tension term so short ripples run ahead (table above).
  The fastest that matter, 5 mm long, go 45 cm/s: on a 10 cm dish of 128 cells that is
  0.6 cells per 1/1000 s, so several small steps per frame.
- Slosh: do not get it from the grid. One swinging tilt in x and one in y at 2.7 Hz,
  fading in 2-4 s, added to the grid's height.
- Each candle: a spring up and down at 3 Hz with 2-4 per second damping, pushed by the
  water's height below it; pushed sideways by the slope; pulled to neighbours within 20 mm.
- Tests to write: slowest wave 23 cm/s, ring at 40 mm after 0.2 s, slosh 2.7 Hz, bob 3.1 Hz,
  two candles 10 mm apart touch in 5-10 s.

## What was built

| Touch | What happens |
|---|---|
| Touch the water | a ring, a soft plip and one light tap |
| Draw a finger through it | ring after ring, and near candles come along |
| Hold a candle | it follows the finger, a little deeper; let go and it bobs |
| Push one into another | they knock softly, and may stay together |
| Tilt or shake the phone | the water leans, swings and laps at the wall |
| Leave it | the candles gather slowly, the flames breathe |

- No height grid after all: the ring was added up once from all its waves
  (`tools/make_ripple.py`) and is looked up as a picture. So the short ripples really
  run ahead, at any frame rate. Walls throw rings back by a second ring behind them.
- That ring starts from a dent that keeps the water's volume. Its tallest crest lies
  about 10 mm further out than in the table above; its speed is the same.
- The candles are 38 mm wide and 20 g. The dish is 128 x 212 mm inside, with a glazed rim.
- What the water mirrors is really drawn from below, so ripples break a flame as they should.
- Drawn stronger than real, or it would be lost on a small screen: ripples 2.5 times
  as high, the flames 23 mm tall on wicks of 6 mm, the night sky in the slopes.
- The water leans at most 4 degrees, so it never spills.
- Rings are drawn for 0.95 s; what is left after that is too low to see.
- Guessed: how much a finger pushes, how far a candle is moved by a ring, how fast the
  swinging fades (2.6 s), the loudness of everything.

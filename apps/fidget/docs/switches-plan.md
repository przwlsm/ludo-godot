# Switches: the plan

A small panel of real switches to flip, press and turn. Research notes for whoever builds it.

How each number is marked:

- **Others**: measured or stated by others, source named. "(summary)" means we saw only a
  search engine's summary, not the page: check it before leaning on it.
- **Ours**: measured by us in a drawing, photograph or recording.
- **Worked out**: computed by us from the numbers named.
- **Guess**: nobody's number.

## The five things that matter most

1. The finger only starts it. Past the middle the switch finishes by itself: a rocker in
   1.5 ms, a metal lever in about 7 ms, a rotary in about 16 ms (worked out). At 60 pictures
   a second that is one picture or less. **Never ease a switch across the middle.**
2. Force first, then none. The lever pushes back hardest at the start, not at all in the
   middle, then pulls away. That drop is the feeling.
3. The click is very short: 20 dB weaker after 5-9 ms for toggles and rockers (ours).
   A long click sounds like a toy.
4. One flip is two to four small clicks within 15 ms, and on and off do not sound the same (ours).
5. Each switch has its own pitch: metal toggle 1.4 and 4.3 kHz, rocker 3.5 kHz, key 7.9 kHz
   then a lower knock, rotary 3 kHz with a longer ring (ours).

## The six switches

| Switch | Why it is on the panel |
|---|---|
| 1. Metal bat-handle toggle | The classic. Cold metal, hard snap |
| 2. Toggle under a red flip-up cover | Two steps: lift, then flip. The cover also shuts the switch off when closed |
| 3. Rocker | Fastest and driest snap, press on either end |
| 4. Latching steel push button | Long, heavy travel. Goes in and stays; press again and it comes out |
| 5. Old bakelite rotary light switch | The only one you turn. Winds up, then jumps. The warmest look |
| 6. Clicky keyboard key | Light and quick, good for tapping again and again. Springs back by itself |

Six different movements: flip, lift, rock, push, turn, tap.

Left out:

- **Knife switch**: looks wonderful, but it does not snap. The blade is held by friction, so
  the feel is a slow drag and a clunk. It is also the largest, and bare metal parts suggest
  touching live wires. Data is kept below in case it becomes a toy of its own.
- **DIP switch**: the levers are far smaller than a fingertip. It would have to be drawn many times too large.
- **Porcelain rotary**: same mechanism as 5. A good second skin.

## Sizes

| Switch | Size | From |
|---|---|---|
| Toggle | Lever 17.4 mm out of the bushing. Bushing 11.8 mm long with a 15/32 inch thread (11.9 mm), in a 12.7 mm hole. Case 28.8 x 16.1 x 17 mm | Others: NTE 54-series sheet (farnell.com/datasheets/2364417.pdf) |
| | Swings 26 degrees in all, 13 each side | Others: NKK A/B series (summary). A smaller series says 25 (farnell.com/datasheets/70412.pdf, read) |
| | The tip moves 11 mm from side to side | Worked out, pivot guessed 25 mm below the tip |
| Cover | Plate 40.5 x 17 x 0.8 mm, black steel. Cover 16.2 mm wide, 27.7 mm high shut, 43.1 mm high open. Hinge 5 mm above the plate. Fits 17.5 mm levers | Others: Switch Components SC-R drawing, rev B 2020 |
| | Opens about 65 degrees | Ours, in that drawing, give or take 5 |
| Rocker, narrow | Frame 21 x 9.6 mm, 2 mm thick. Rocker 15.5 mm long, its raised end 6.2 mm above the panel. Case 15.3 mm deep | Others: E-Switch R6 drawing (farnell.com/datasheets/3763554.pdf) |
| Rocker, common | Frame 21 x 15 mm, cutout 19.2 x 12.9 mm | Others: Würth WS-RSTV, Marquardt 1801 (frame: summary; the Marquardt cutout: read) |
| | Rocks about 28 degrees in all | Worked out: 4.2 mm at the end of a 7.75 mm arm gives 31; taken a little less |
| Button | Steel head 22 mm across, 1.7 mm thick. Moving disc 15.5 mm across, drawn 1.8 mm above the head. Thread M19 | Others: Schurter MSM LA 19 drawing (farnell.com/datasheets/1847256.pdf) |
| | Travel 5.2 mm. A shop page for the same type says 4.5 mm, standing 3.7 mm above the panel when off (summary) | Others |
| Rotary | 62 mm across, 53 mm high with its knob, surface-mounted. Other models 70 and 82 mm | Others: THPG through archiexpo and shops (summary) |
| | Knob 0.39 of the width long, 0.17 wide. Raised middle plate 0.44 of the width. At 62 mm: 24, 10.5 and 27 mm | Ours, in "FAE-SA-Prima wyłącznik.jpg", photographed from straight in front |
| | A quarter turn each time, round and round, never back | Usual for this kind; no data sheet confirmed it |
| Key | Switch 15.6 x 15.6 x 18.5 mm. Travel 4.0 mm, switches at 2.2 mm | Others: Cherry MX2A Blue data sheet (copy at SparkFun) |
| | Cap about 18 mm square at the foot, 19 mm from key to key | Common knowledge, no source opened |
| Knife switch | Open lab type 37 x 24 x 30 mm; an old porcelain one is 4 inches | Others: PASCO EM-8815, an eBay listing (summaries) |

## Force

| Switch | Force | From |
|---|---|---|
| Toggle, full size | 1.84 N to flip (types that spring back: 2.73 N) | Others: NKK A/B series (summary) |
| Toggle, small | 3.92 N one pole, 4.41 two, 6.86 three, 7.85 four | Others: NKK M series (farnell.com/datasheets/70412.pdf, read) |
| Rocker | 2-5 N (slim), 3-5 N (lit type) | Others: Marquardt 1921.1101 and 1550.1950 (docs.rs-online.com, read) |
| | One stiffer type: 1200 g, give or take 500, so 7-17 N | Others: Würth (summary) |
| Button, latching | 10 N over 5.2 mm. The momentary one: 4.5 N over 1.0 mm | Others: Schurter MSM (farnell.com/datasheets/3975352.pdf, read) |
| Rotary | 5.6-17 Ncm (8-24 inch-ounces) for a modern 90 degree rotary | Others: Otto R5 (summary). **Not an old light switch** |
| Key | Starts at 25 cN, 60 cN at the bump, 50 cN where it switches | Others: Cherry data sheet, read |
| | One tested: bump 69 gf, switches at 52 gf and 2.1 mm, 64 gf at the bottom, 3.9 mm | Others: RTINGS (summary) |
| | On the way up it lets go 0.5-0.7 mm higher than where it switched | Others: Tom's Hardware (summary) |
| Cover | Not found | |

### Contacts bouncing

| | From |
|---|---|
| 16 of 18 switches: 1.56 ms on average, 6.2 ms at most | Others: Ganssle, "A Guide to Debouncing", read |
| The same toggle bounced three times as long depending on how hard its lever was hit | same |
| Key: 5 ms. Steel button: under 5 ms | Others: their data sheets |

This is the electrical bounce. It is over before the ear can tell it apart. Do not draw it; it only makes the click a little rough.

## A spring model for each switch

Everything in this section is **worked out**, on top of guessed weights. The shapes are the simplest
that fit the forces above. No measured force curve was found for any toggle, rocker, button or rotary.

### Levers that snap over (toggle, rocker, rotary)

With `a` the angle from the middle and `A` the angle at the stop:

```
torque = T0 * a / A          pushes away from the middle, on both sides
inertia * acceleration = torque - damping * speed + finger
at the stop: speed = -0.3 * speed
```

- Force is greatest at the stop and zero in the middle: the finger must bring T0 to start it.
- Once past the middle it grows as exp(rate x time), rate = sqrt(T0 / (A x inertia)).

| | A | T0 | Inertia (kg m2) | Rate | Middle to stop, from 1 degree past | Second landing after |
|---|---|---|---|---|---|---|
| Toggle | 13° | 0.046 Nm (1.84 N x 25 mm) | 8.7e-7 (4.2 g brass, guess) | 480 /s | 6.8 ms, tip at 2.7 m/s | 1.3 ms |
| Toggle, a little friction | 13° | same | same | 480 /s | 8.1 ms, 2.1 m/s | 1.0 ms |
| Toggle, stiff (3.92 N) | 12.5° | 0.098 Nm | same | 720 /s | 4.5 ms | 0.9 ms |
| Rocker | 14° | 0.023 Nm (3.5 N x 6.5 mm) | 2e-8 (0.6 g plastic, guess) | 2200 /s | 1.5 ms (2 N: 2.0, 5 N: 1.3) | 0.3 ms |
| Rotary | 45° | 0.08 Nm (guess within 0.056-0.17) | 1.35e-6 (8 g knob, guess) | 275 /s | 16 ms (range 11-20) | 2.3 ms |

- A check from sound: in one toggle recording a small click comes 5.9 ms before the loud one,
  in another 3-14 ms before. That fits "contact lets go, then the lever lands", but the
  recordings do not say which part made which click.
- Real fingers stay on the lever and slow it. If the finger is still touching, let the lever run
  ahead of the finger, never through it.
- Rotary: the knob winds a spring for the first half of the quarter turn, then jumps the second
  half. Let go before the middle and it turns back.
- The physics must run in small steps: 0.1 ms or less for the rocker, 0.5 ms for the rest.
  Or use the exact exp() formula and no steps at all.

### The cover

- Two resting places, shut and 65 degrees open, with the hinge spring pulling to the nearer one.
- 3.5 g and 1.1e-6 kg m2 (guess). A torque of 0.022 Nm, 0.8 N at the nose (guess), swings it through
  the second half in 7.6 ms, which is the gap between the first two clicks in the recording.
- Shutting it pushes the lever to off. That is how the real one is used; the drawing does not say it.

### The push button

```
force = 3 N + 1.52 N/mm * depth      down to 4.6 mm, where it reaches 10 N and catches
stop at 5.2 mm
```

- Only the 10 N and the 5.2 mm are real. The 3 N start and the catch at 4.6 mm are guesses.
- Latched it rests about 2.5 mm lower than when out (guess; two sources disagree about the height).
- Moving part 5 g (guess): let go and it flies out in 2.3 ms, arriving at 3.5 m/s. Real friction
  makes it slower; 5-10 ms will look right (guess).

### The key

```
spring = 25 cN + 9.5 cN/mm * depth       (40 at 1.6 mm, 46 at 2.2 mm, 63 at the bottom)
bump: + 20 cN more, rising from 1.0 to 1.6 mm, gone by 2.2 mm; the click comes as it goes
bottom at 4.0 mm; on the way up the bump is passed at about 1.6 mm, weaker
```

- The spring line is fitted to 25 cN at the top and 64 gf at the bottom. The bump's height is the
  60 cN of the data sheet; where it starts and peaks is a guess.
- 1.8 g moving (guess): let go at the bottom and it is up after 7 ms, landing at 1.1 m/s.

## Sound

Measured by us. Guides only; none of it goes in the game. All are CC0; the licence was read on each page.
Files were the sites' own compressed OGG copies, so gaps under 2 ms and anything above 15 kHz are not sure.
"Early" is the first 20 dB, "late" the next 20.

| Recording | Weaker by 20 dB after | Fades, early / late (dB/s) | Strongest notes (kHz) |
|---|---|---|---|
| **Metal toggles**, freesound 877181, 32 clicks | 6 ms | 4000 / 400 | 1.39 (in 21 of 32), 1.75, 3.1-3.5, **4.2-4.3** (26 of 32), 5.4, 6.8, 7.6 |
| Metal toggle on a wooden board, 788038, 2 clicks | 5 ms | 4600 / 210 | 2.2, 3.8-4.6, 5.7, 10.6, 11.8 |
| **Covered toggle**, 418329: the cover | 9-10 ms | 1500 / 120 | **0.50**, 3.1, 3.6, 3.95, 6.0 |
| the same: the toggle | 8-9 ms | see below | 3.27, **5.07, 6.12**, 7.28 |
| **Rocker** on a power strip, 879759, 21 loud clicks | 8 ms | 2200 / 440 | 0.7, 2.2, 3.1, **3.4-3.6**, 5.4-6.3 |
| Rocker on a power strip, BigSoundBank 0027, 4 | 6-12 ms | 1600 / 850 | 1.9, 2.2, **2.9**, 6.2 |
| Rocker on a wall socket, 631540, 2 | 18 ms | 780 / 250 | **2.9**, 3.7, 4.3, 5.3 |
| **Latching push switch**, 556632, 1 in, 1 out | 25 / 15 ms | about 400 / 270 | 0.97, 1.3, 2.7, 3.8, **7.4-8.6** |
| **Rotary**, 512502, on and off | 31 / 38 ms | 440 / 210 | **2.8-3.35**, 5.5, 7.0, 8.9, 10.7-13 |
| Rotary lamp switch, 395125, 1 | 12 ms | 1500 / 440 | 1.6, 7.4, 8.3, 11.75 |
| Old light switch, BigSoundBank 0540, about 10 flips (type not stated) | 8 and 12 ms | 1700 / 200 | **1.13, 1.46**; the other way 8-10 |
| **Blue clicky keys**, 638035, 40 presses | 5-8 ms (the click) | not measured apart | click **7.7-8.4**; knock 1.0-1.5 and 2.0-4.0 |
| Old knife switch, among other brass parts, 797930 | 17-37 ms | 500-900 / 160-310 | 2.05, 3.3, 5.0, 6.6-6.8, 9-12 |

Share per octave, dB below the whole:

| Hz | 125-250 | 250-500 | 500-1000 | 1-2k | 2-4k | 4-8k | above 8k |
|---|---|---|---|---|---|---|---|
| Metal toggle (877181) | -27 | -20 | -16 | -7 | -8 | -4 | -8 |
| Cover opening | -21 | -8 | -5 | -17 | -6 | -7 | -17 |
| Cover, 52 ms later | -14 | -11 | -3 | -8 | -6 | -17 | -31 |
| Toggle under the cover | -32 | -22 | -15 | -14 | -9 | -2 | -8 |
| Rocker (879759) | -36 | -31 | -14 | -13 | -5 | -6 | -5 |
| Push switch (556632) | -31 | -23 | -13 | -11 | -10 | -6 | -3 |
| Rotary (512502) | -35 | -23 | -24 | -16 | -5 | -7 | -3 |
| Key: click | -46 | -48 | -43 | -27 | -16 | -2 | -5 |
| Key: knock at the bottom | -26 | -34 | -23 | -8 | -3 | -7 | -17 |
| Key: coming up | -24 | -29 | -17 | -9 | -6 | -4 | -12 |

### The order of the clicks

Time in ms from the loudest one, and how much weaker (dB).

| | Order |
|---|---|
| Metal toggle | In about half the flips one click only. In the others one before it: 3-14 ms earlier, 2-8 dB weaker. A last small one after 4-10 ms, 20-30 dB weaker |
| Cover | -7.6 (-11), -3 (-4), **0**, then +52 (-19) and +54 (-17), duller. We think: hinge snaps over, cover hits its stop, comes to rest |
| Toggle under it | -5.9 (-12), **0** |
| Rocker | **0**, then one after 5-15 ms, 15-30 dB weaker |
| Wall rocker | **0**, +13 (-11), +16 (-14), +27 (-22) |
| Push switch, first event (we take it as in) | -164 (-12), -114 (-18), **0**, +12 (-13), +18 (-14). The first two are the finger and the slide down |
| Push switch, second event (as out) | -30 (-22), **0**, +27 (-19). 2 dB weaker than in |
| Rotary | One way: **0** alone, ringing. The other: **0**, +2.6 (-3), +12 (-10), +19 (-12), +28 (-14) |
| Rotary being wound (513773) | a soft creak up to 0.37 s before the jump, 15-25 dB weaker than it |
| Old light switch | One way: -3.0 (-2), **0**, +6.5 (-18). The other: **0**, +5.2 (-1 to -3), 3-7 dB weaker overall and brighter. Nearly the same every time |
| Key | click **0**; knock at the bottom +14 (10 to 20), 8 dB weaker (3 to 12); up again when released, 15 dB weaker (10 to 21) |

- The key was typed on a whole keyboard, so some "coming up" sounds may belong to the next key.
- Flips of the same switch differ by 2-4 dB when done alike (a compressed or evened-out recording may hide more).
- **How loud one switch is beside another is not known**: each was recorded apart. Guess for the mix,
  toggle = 0: cover open 0, cover shut +2, rocker -2, button -3, rotary +1, key -7.

### Recipe

- `Clank` in `toy_synth.h` can do all of these: up to ten notes with their own fade, plus a burst of noise.
- Metal toggle: burst 2 ms; notes at 1.39, 1.75, 3.2, 4.25, 5.4, 6.8, 7.6 kHz, fading 1500-4000 dB/s; a quiet tail at 400.
- Shift every note by 1-2% and the level by 1-2 dB each time, or it sounds like a machine.
- On and off get their own notes and order. Use the old light switch as the model for how different.
- The panel itself should answer every hit with one low, quiet note, or the switches seem to float.
  Pitch 200-400 Hz, 15 dB weaker, gone in 30 ms (guess).
- A phone speaker gives little under 500 Hz, so vibration has to carry the weight. Suggested, all guesses:
  one strong tap when the lever lands; for the cover one light and one strong; for the button a light one at
  the catch; for the rotary light ticks while winding, then one strong; for the key one light at the click.

## Look

Colours are as the camera saved them, measured by us. "Dark" and "bright" are the ends within the same part.

| Part | Colours | Best photograph (Wikimedia Commons) |
|---|---|---|
| Nickel or chrome lever and nut | Mirror: takes the room's colours, from #1D0101 to #FEFCFA on one lever. A thin bright line down its length, dark on both sides | **Toggle - Flickr - Dave Ruske.jpg**, CC BY 4.0 (row of levers, side on) |
| The same on a worn brass panel | Panel #B68157, patches #AA7344-#CF9874; nut highlights #FCFCF5 | **Vintage electronic device control panel ... close-up detail.jpg**, CC BY 2.0 |
| Red cover, see-through | #C71503 where light passes, #9C190B over dark, edges glow #FB5114. It throws a red patch on the panel under it | **The Critic in Safety Mode (2012-03-03 by Kevin B 3).jpg**, CC BY 2.0 |
| White rocker | #E1DFD4, bright #EAE7DC. Soft and matt, no sharp highlight | Switch 20101109.jpg, public domain |
| Bakelite, brown | #544440, dark #322220, highlights #F8F2EC as thin arcs on each ring. Brass screw | **FAE-SA-Prima wyłącznik.jpg**, CC0, straight from the front |
| Bakelite, black | #15191D, bright #F9FEFE | 2021 Schalter 10.jpg, CC BY-SA 4.0 |
| Porcelain | #B3B3B5 in dim light, highlight #E8EAF2; small, sharp and wet-looking | Light switch02-CJ.jpg, CC BY-SA 3.0 |
| Key cap, old cream plastic | #E0DFD8; yellowed ones are much warmer | ALPS SKCMAP Black keyboard switches on Dell AT101W.jpg, CC0; **Double-shot moulding -- wear resistance.jpg**, public domain (wear) |
| Inside a clicky key | A light blue slider and a loose pale ring that jumps: the ring makes the click | **Cherry MX -- click sliders.jpg** and Cherry MX blue closeup.jpg, public domain |
| Knife switch | Copper #582E19-#CF865C, old blade #55453B, porcelain #B3B3B6 | Open knife switch.jpg, CC BY-SA 3.0; DPDT knife switch in closed position.jpg, CC0 |

How they wear (seen in these photographs):

- Brass panel: darker cloudy patches, lettering partly rubbed away.
- Bakelite: fine scratches running round with the knob, dust in the grooves, edges stay glossy.
- Key cap: the matt top gets shiny and scratched in the middle, where the finger lands.
- Nickel: stays bright. Dirt gathers in the thread and round the nut.

Light:

- Each material needs its own answer to the same lamp: metal mirrors a dark-and-bright room, bakelite and
  porcelain show one small sharp lamp over their own colour, the rocker and the cap only a broad soft shine.
- When a lever flips, its bright line jumps to the other side. That shows the snap better than the movement does.
- The steel button is brushed or satin: a broad fan of light, not a mirror. **No free photograph of one was
  found**; the picture in the data sheet shows it, for looking only.

## The panel

For the test phone: a 6.56 inch screen of 720 x 1612 is 68 x 152 mm (worked out). The panel is 62 x 134 mm,
everything at real size except the rotary. Middle of each part, from the panel's top left corner:

| Switch | Middle (mm) | Space it takes (mm) |
|---|---|---|
| Covered toggle | 13, 24 | 17 x 40.5, hinge at the top |
| Steel button | 44, 15 | 22 across |
| Rocker, lying down | 44, 39 | 21 x 15 |
| Metal toggle | 15, 64 | 19 x 19 with its swing, up and down |
| Key | 44, 64 | 19 x 19 |
| Rotary | 31, 106 | **50 across, not the real 62**, knob 30 long (guess, so a finger can hold it) |

```
+----------------------+
| [cover]     (button) |
| [  |  ]              |
| [  |  ]     [rocker] |
|                      |
|  (toggle)    [ key ] |
|                      |
|       .------.       |
|      ( rotary )      |
|       '------'       |
+----------------------+
```

- The nearest two are 5.5 mm apart (button and rocker), the rest 7.5 mm or more. A fingertip covers more than that, so
  the touch belongs to the nearest switch and stays with it until the finger lifts.
- The rotary is the largest and lowest: that is where the thumb is.
- Look down at a slant of 20-25 degrees (guess). From straight above a toggle is only a dot: its lever's
  tip moves 8 mm across the panel, but its length is hidden.
- Panel: brushed aluminium or old brass, four screws. On a tablet keep the real size and leave room round it.
- A small lamp per switch is optional. A plain "I" and "O" are standard symbols and tell enough.

| Finger | What happens |
|---|---|
| Toggle: push the lever up or down, or tap it | It leans a little, resists, then jumps over. Let go before the middle and it falls back |
| Cover: swipe up from its nose | It flips open and rests. Swipe or tap down: it shuts and knocks the lever to off |
| Rocker: press the raised end | It gives a little, then snaps. Pressing the low end does nothing but a dull tap |
| Button: press and hold down | Sinks slowly under the finger, catches near the bottom, rests half in. Press again: it comes out as you let go |
| Rotary: turn the knob, or tap it | Winds up with a creak, jumps a quarter turn. Can go on turning |
| Key: tap or hold | Click on the way down, knock at the bottom, a softer click when let go |
| Two fingers | Two switches at once |
| Shake the phone | Nothing switches; the open cover may fall shut (guess) |

A glass screen does not push back, so a press has no depth. Use time instead: the button and the key
follow the finger down in 40-80 ms (guess), and a quick tap still does the full travel.

## Names and shapes to stay away from

Not legal advice; have it looked at before release.

- No maker's name, logo or model number, on the switches or in the shop text. Several of the photographs
  show some (on the bakelite plate, the rocker, both knife switches, the porcelain switch).
- Do not call the key by any maker's series name or by its "colour" as a type. A plain cap, no maker's font;
  our own colour for the slider if it is ever seen.
- The bakelite switch: many makers built nearly the same one long ago, but new ones are sold today. Draw our
  own rings and knob; do not copy one photograph.
- The red cover is sold in the same shape by several makers, so it seems common. Avoid the words "missile" and "launch": wrong mood
  for a calm app.
- "I" and "O" are international symbols and free to use. No real warning signs or approval marks.
- The clicks are made by our own synth from measured numbers; no recording is used.

## Tests to write

- Let go at 1 degree before the middle: it falls back. At 1 degree past: it goes over.
- Middle to stop: toggle 5-9 ms, rocker 1-3 ms, rotary 11-20 ms.
- A flip looks the same at 30, 60 and 120 pictures a second.
- The button changes state once per press, however long it is held.
- The key clicks at 2.2 mm going down and not again until it has been above 1.6 mm.
- Shutting the cover always leaves the lever off.
- Each click is 20 dB down within 10 ms (rotary 40 ms).

## What is real and what is a guess

- **From makers' sheets we read**: all sizes of the toggle, cover, narrow rocker, button and key switch; force of the small
  toggle, rockers, button and key; travel of the button and key; bounce of the button and key.
- **From search summaries only**: the 1.84 N and 26 degrees of the full-size toggle, the rotary's
  size and torque, the frame of the common rocker, RTINGS and Tom's Hardware on the key. NKK, Würth and other
  sites refused automatic reading, and RTINGS wants a membership.
- **Measured by us**: every sound, every colour, the cover's opening angle, the shape of the bakelite knob.
- **Worked out**: all snap times and speeds, the rocker's angle, the key's spring.
- **Guessed**: all weights, how springy the stops are, friction, the cover's spring, the button's force curve
  and resting depth, the old rotary's torque, where the key's bump begins, loudness between switches,
  vibration, the view's slant.
- The words for what makes each click (hinge, stop, latch) are our reading. The recordings do not say.

## Not found

- A measured force curve for a toggle, rocker, latching button or rotary. Curves for the key exist
  as pictures, but the page did not open.
- The time a lever takes to snap over, filmed or measured.
- Any torque for an old bakelite or porcelain light switch, or its knob's size in mm.
- The force, spring or weight of a flip-up cover, or its opening angle in words.
- The weight of any moving part.
- A recording of a **steel** latching button (the one used is a "mechanical latching toggle switch" of unknown make),
  of a rotary known to be bakelite, of the cover being shut, or of a single clicky key alone, up and down.
- Useful switch sounds on Wikimedia Commons: only spoken words, and "Clickick switch.ogg", which its own page
  says is two lentils falling on plastic. So the sounds come from Freesound and BigSoundBank.
- How loud any switch is in a room.
- A free photograph of a steel push button.

## Not used, and why

- freesound 131599 ("Kill Switch") and BigSoundBank "Industrial switch" 1-3: made on a computer, not real switches.
- freesound 815493: a wooden door latch. 878281: a guitar's selector switch.
- An engineering shop's pages with snap speeds and forces for toggles: no source given.

## What was built

| Touch | What happens |
|---|---|
| Toggle: tap it, or push the lever | it gives a little, then snaps over; let go too early and it falls back |
| Red cover: tap or swipe | it flips open; shutting it switches the lever under it off |
| Rocker: press the raised end | it snaps; the low end only gives a dull tap |
| Steel button: press | in and it stays, again and it comes out; the ring lights up |
| Knob: turn or tap | winds up with a creak and jumps a quarter turn, only to the right |
| Key: tap or hold | click, knock at the bottom, and a softer click on the way up |

- The snap is worked out in steps of 0.05 ms, so it is the same at any frame rate. The small
  click, the loud one and the bounce come from that motion, each at its own moment.
- The panel is 62 x 116 mm, shorter than planned, so it fits a phone at nearly real size.
  The knob is 41 mm across instead of 62.
- No click is quite like the last: pitch differs by up to 1.2 %, loudness by 1.5 dB.
- Small lamps show what is on. The knob chooses their colour; that is our own idea.
- One light tap in the hand for each switch, none while holding.
- The dents and rings of the knob are our own shape, and there is no maker's name.
- The panel fills the screen, so its shadows are worked out on a net of points and its
  reflections come from a ready-painted picture: 78 frames a second on the test phone.

# Music box: the plan

A bare 18-note wind-up movement: turn the key, let go, and it plays. Research
only so far; nothing is built. "Measured ourselves" means from a photograph or a
recording; those are guides only, and none of them goes in the game.

## Gathered data

| Number | From |
|---|---|
| Whole movement 50.3 x 43.8 x 21.6 mm | turnmusicbox.wordpress.com, for the Sankyo wind-up. Other shops: 50-52 x 44-45 x 19-22 mm |
| Cylinder 13 mm across, 20 mm long, wall 0.6 mm. End cap 15.3 mm across, 1 mm thick | gsyan888/MusicBoxCustomCylinder (GitHub): sizes used to print a cylinder that plays in a real movement. A second project (RandomPrototypes/MusicBoxMaker) also has 13 x 20 mm |
| Pins stand 0.6 mm out, 0.4 mm at the tip, 0.8 mm at the foot, rows 0.9 mm apart | same. These are its printed pins; metal ones look alike |
| Comb 16.3 mm wide, 18 teeth. The low teeth are at the gear end | same, and the photographs |
| One turn of the cylinder is the whole tune: about 14-18 s | shops: 17 s (musicboxattic.com), 14-18 s, 12-20 s, 13-20 s (rockler.com). We measured 13.6-15 s freshly wound, below |
| Fully wound it plays 2.5 to 3 minutes | musicboxattic.com, rockler.com |
| About 4 turns of the key give 8 turns of the cylinder, 3:00 +/- 30 s | sellers' listings, read as a search summary only. The gears below say 8 / 2.75 = 2.9 turns, so 3 to 4 |
| The spring is a steel strip 40 cm long | Bill Hammack, "How a Wind Up Music Box Works" (engineerguy, CC BY 3.0, Wikimedia Commons) |
| Each comb is cut for its own tune; low teeth carry extra weight under the tip | same |

### The gears (Hammack's video, tooth counts shown on screen)

| Step | Teeth | Faster by |
|---|---|---|
| Spring gear to the bevel gear on the cylinder | 33 to 12 | 2.75 |
| Big cylinder gear to the second wheel | 46 to 8 | 5.75 |
| Second wheel to the worm wheel's shaft | 38 to 6 | 6.33 |
| Worm wheel to the worm on the fly's shaft | 24 to 1 | 24 |

- One turn of the spring gear is about 2400 turns of the fly. One turn of the
  cylinder is 5.75 x 6.33 x 24 = 874.
- He gives 1.5 turns a minute for the spring gear and 3600 for the fly: 60 turns
  a second, so it is only a blur. That makes a cylinder turn 14.5 s.
- **Winding click:** the key's shaft has a ratchet wheel with 6 slanted teeth, inside
  4 springy plastic pawls. If the pawls sit evenly (they look it), they click in
  pairs, **12 clicks for each turn of the key**. That 12 is worked out, not counted.
- The key turns the shaft; the cylinder goes on playing off the same spring.

### How it slows down (measured ourselves)

Length of one cylinder turn, found by matching the tune with itself one turn later.

| Recording (Wikimedia Commons) | Start | Then | Last seconds |
|---|---|---|---|
| "Lullaby wound up clock.ogg", 85 s | 15.0 s, steady for 12 s | 15.3 at 21 s, 15.6 at 30 s, 16.2 at 45 s, 16.9 at 64 s, 17.2 at 72 s | about 26 for the last 5-8 s |
| "Caja musical de cuerda.ogg", 127 s, about 8 turns in all | about 13.6 s | 14.4 at 21 s, 14.7 at 30 s, 15.25 from 42 to 54 s, 16.0 at 70 s, 16.9 at 84 s, 17.3 at 100 s, 19 at 110 s | 21 to 27 for the last 6 s |

- So it loses about 15-25 % very slowly, then sags to about 60 % speed in the
  last few seconds. The pitch never changes, only the tempo.
- The last column comes from a rougher method. Neither recording shows for certain
  that it stopped by itself.
- Air drag grows with speed squared, so speed goes as the square root of the
  spring's pull. A pull that falls by a quarter fits the first recording.

## The layout, seen from above

Measured in "MusicmovementSankyo18notes31SXO1A 36AX01A.JPG" (CC BY-SA 3.0), taken
from straight above, 0.056 mm for a pixel. Check: at that scale its cylinder is
13.0 mm and its comb 16.35 mm, as in the table above. Good to about 0.3 mm.

x runs along the cylinder from the spring end, y from the comb's back edge to
the cylinder's side. Origin at the corner nearest the governor.

| Part | Where (mm) |
|---|---|
| Bedplate | 0.5-50 by 0-43, corners rounded about 7 mm by the cylinder, more by the comb |
| Spring case, black plastic | round, middle (12.5, 32.0), radius 12.4; shaft end 3.2 across |
| Governor cap, one piece with the case | runs down from the case, x 5.8-18.6; round end at (12.2, 11.3), radius 6.3 |
| Fly, under the cap | same middle, two blades, tips swing at radius 9, so they show past the cap |
| Cylinder, middle line | y 31.1; metal shows from x 26.8 to 44.1; black end cap 44.1-45.9 |
| Big black gear | x 23.5-25.1, 18.8 across; a black collar about 15.5 across fills 25.1-26.8 |
| Cylinder's bearing, screwed in the bedplate | x 45.9-50.1, y 25-36; threaded part 5.2 across |
| Comb plate | x 27.2-43.5; tooth tips at y 24.6, back edge at y 0.8 |
| Free length of the teeth | 17.8 mm at the gear end (low) to 12.9 mm at the far end (high), roots in a slanting line |
| Comb screws, cross heads 6.2 across | (30.8, 4.3) and (39.9, 7.3) |
| Screws holding the case | (19.7, 41.3) and (2.6, 20.2) |
| Holes in the bedplate, 3.2 across | (30.6, 40.4), (3.2, 13.8), (24.8, 2.0), (47.4, 14.8), (44.5, 10.9) |
| Small round studs | (35.4, 40.4), (43.3, 40.4) |

Heights, from the side view at 3:45 in Hammack's video and from a camera fit to
gsyan888's photograph. Good to about 1.5 mm:

| Part | Above the top of the bedplate |
|---|---|
| Bedplate itself | about 4 mm thick |
| Top of the comb, and the cylinder's middle line | about 5 |
| Top of the cylinder | about 11.5 |
| Top of the spring case | about 16-17 |
| Worm | thread from 0 to 8, about 1.3 across; worm wheel about 6 across |
| Fly | blades from 8 to 14 |

- The key screws on below, under the middle of the spring case: a T-bar with a hollow
  oval grip about 20 mm wide (scaled off the shaft, rough). Shops sell stems of 10
  and 14.5 mm.
- The top of the cylinder moves **away from** the comb, so the pins lift the
  teeth and let them drop (seen in "Meccanismo di carillon Sankyo in funzione.webm").
- Colours: grey cast zinc bedplate; dark steel comb; pale nickel or brass-coloured
  cylinder; black plastic gears and case. The pins have a little dimple round
  each foot.
- Older ones have a bare steel spring case and an open fly in a bent brass-coloured
  bracket. That shows more of the works.

## The sound of one tooth (measured ourselves)

"Music box notes 1, 2, 3, 10, 11, 12, 13, 14.ogg", Wikimedia Commons, CC BY-SA 4.0:
single teeth plucked. Files 4-9 were not fetched. Which movement it is, and how
many teeth it has, is not said.

| Note (Hz) | Fades (dB/s) | 60 dB takes about |
|---|---|---|
| 930 | 18-25 | 2.8 s |
| 994 | 20 | 3 s |
| 1109 | 11-28 | 3 s |
| 1241 | 27-40 | 1.8 s |
| 1326 | 30 | 2 s |
| 1481 | 34-46 | 1.5 s |
| 1660 | 52-58 | 1.1 s |
| 1867 | 68 | 0.9 s |
| 1985 | 25-57 | 1-2.4 s |
| 2239 | about 44 | 1.4 s |
| 2491 | 41-133, disturbed by a neighbour | 0.5-1.5 s |

What else is in one note, against its own lowest tone:

| Part | Times the lowest | How loud at first | Fades |
|---|---|---|---|
| Lowest tone | 1 | 0 dB | table above |
| Second | 2.00 | -14 to -40, middle about -31 dB | about 1.5 to 4 times as fast |
| Third | 3.00 | -23 to -46, middle about -33 dB | about 2 to 5 times as fast |
| High ring, the "tink" | 9.4 (1241 and 1326 Hz), 9.0 (1481 Hz), 9.5 and 10.5 (994 Hz) | -14 to -42, middle about -35 dB | 240-420 dB/s: gone in 0.1 s |
| Neighbouring teeth, ringing along | other notes of the comb | -20 to -40 dB | 20-60 dB/s |

- The high ring was found at 9.5-13.3 kHz. The recording may lose what lies above
  16 kHz, so a higher one could be missing.
- A plain steel bar would ring at 6.3 times its lowest tone. No such tone was found:
  the weights under the tips change it.
- Some teeth have a close pair: two teeth tuned nearly alike, plucked together.

**The pluck itself.** From silence to full in 2-4 ms, then for the first 2-6 ms it
is 2-8 dB louder than the note that follows. In those first 5 ms the part
above 10 kHz is usually 2-14 dB below the whole; 50 ms later it is 21-50 dB
below. Between 3 and 10 kHz: -10 to -20 dB at first, then -25 to -50 dB. So:
a very short bright tick, then almost a pure tone.

**The governor's whirr.** Not heard. In the Sankyo video there is a moment near the end
when the cylinder turns and no tooth rings: above 2.5 kHz it is -67 to -69 dB, the
same as the room with the movement standing still, about 35 dB below the tune. Nor
could we find a tone at the fly's 60 turns a second in either long recording. If
the toy gets a whirr, it must be very soft, and its colour is a guess.

**Winding** ("Winding a music box.ogg", public domain, 9 s; the kind of box is not said):

| | |
|---|---|
| Rhythm | 7 strokes of the hand, one every 1.1 s: about 0.45 s of clicks, then 0.6 s of quiet |
| Clicks in a stroke | about 12 (12 to 17 with the hand noise counted) |
| Clicks a second | about 29; gaps mostly 30-40 ms, 25 at the quickest, wider at the ends of the stroke |
| One click | -8 dB after 1 ms, -17 after 2, -25 after 5, -32 after 8, -39 after 17 |
| Its colour | most at 2-4 kHz (-9 dB of the whole), 1-2 kHz -12, 4-7 kHz -14, above 7 kHz -15 |
| Its tones | 1270, 1490, 1650, 1790 Hz; 2775 and 3030 Hz the strongest; 3330, 3830 Hz |

Low tones at 150 and 270 Hz are in it too: likely the box or the hand. How each tone
fades was not measured. 12 clicks to a stroke is more than 6 teeth and 4 pawls give
for half a turn, so this may be another kind of ratchet.

## How combs are tuned

There is no one tuning: each comb is cut for its tune, often with two or three teeth
for one note, because a tooth still ringing buzzes when the next pin touches it.

| Real comb | Notes |
|---|---|
| The one of the single teeth | B major: A#5 932, B5, C#6, D#6, E6, F#6, G#6, A#6, B6, C#7, D#7, E7 2637 Hz; fainter ones down to B4 494 |
| "Lullaby wound up clock" | F major: F5 698, A5, C6, F6, G6, A6, A#6, C7, D7 2349 Hz |
| gsyan888's list, by tooth | A#3 B3 C4 D4 E4 F4 G4 G#4 A4 A#4 B4 C5 C#5 D5 D#5 E5 E#5 F5. Its octave is most likely only a name; the real ones we measured are higher |

The heard notes are within about 1 % of equal temperament at A = 440, mostly a little sharp.

### Our comb (our own choice), one for all four tunes

Tooth 1 is at the gear end. Tunes are written in C and sound 19 half steps higher, so
all of it lies inside the range we measured.

| Tooth | 1 | 2, 3 | 4, 5 | 6, 7 | 8 | 9, 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Written | G3 | C4 | D4 | E4 | F4 | G4 | G#4 | A4 | B4 | C5 | D5 | D#5 | E5 | F5 |
| Hz | 587 | 784 | 880 | 988 | 1047 | 1175 | 1245 | 1319 | 1480 | 1568 | 1760 | 1865 | 1976 | 2093 |

Where a note has two teeth, use them in turn.

## Four tunes

Each composer died more than 100 years ago, so the tune is free even where
copyright lasts longest (100 years after death, Mexico), and each was
published before 1900, so it is free in the United States too. We use the tune only,
no one's arrangement or recording. This is our reading, not a lawyer's.

Written `note:beats`, `r` is a rest, `|` a bar. A program added up the beats and
checked that every note is on the comb. One round is one turn of the cylinder, and
each runs straight into its own beginning.

**1. Lullaby (Wiegenlied, op. 49 no. 4), Johannes Brahms, died 1897, published 1868.**
First half, 24 beats, 16.5 s a turn (87 beats a minute). Source: score on Wikipedia.

    E4:.5 E4:.5 | G4:1.5 E4:.5 E4:1 | G4:1 r:1 E4:.5 G4:.5 | C5:1 B4:1.5 A4:.5 |
    A4:1 G4:1 D4:.5 E4:.5 | F4:1 D4:1 D4:.5 E4:.5 | F4:1 r:1 D4:.5 F4:.5 |
    B4:.5 A4:.5 G4:1 B4:1 | C5:1 r:1

Second half, if two rounds are wanted (it starts with the last beat of the first):

    C4:.5 C4:.5 | C5:2 A4:.5 F4:.5 | G4:2 E4:.5 C4:.5 | F4:1 G4:1 A4:1 | G4:2 C4:.5 C4:.5 |
    C5:2 A4:.5 F4:.5 | G4:2 E4:.5 C4:.5 | F4:1 E4:1 D4:1 | C4:2

**2. Für Elise (WoO 59), Ludwig van Beethoven, died 1827, published 1867.**
18 beats, 15 s a turn (72 beats a minute, as in the source, Mutopia, after Breitkopf
1888). Right hand only. The last bar is ours: it leads back to the start.

    E5:.25 D#5:.25 | E5:.25 D#5:.25 E5:.25 B4:.25 D5:.25 C5:.25 | A4:.5 r:.25 C4:.25 E4:.25 A4:.25 |
    B4:.5 r:.25 E4:.25 G#4:.25 B4:.25 | C5:.5 r:.25 E4:.25 E5:.25 D#5:.25 |
    E5:.25 D#5:.25 E5:.25 B4:.25 D5:.25 C5:.25 | A4:.5 r:.25 C4:.25 E4:.25 A4:.25 |
    B4:.5 r:.25 E4:.25 C5:.25 B4:.25 | A4:.5 r:.25 B4:.25 C5:.25 D5:.25 |
    E5:.75 G4:.25 F5:.25 E5:.25 | D5:.75 F4:.25 E5:.25 D5:.25 | C5:.75 E4:.25 D5:.25 C5:.25 |
    B4:.5 r:.25 E4:.25

**3. Silent Night, Franz Xaver Gruber, died 1863, written 1818.**
36 beats (6/8, three to a bar), 17 s a turn. That is brisk; 20 s is calmer and still in
the shops' range. Source: Wikipedia, the version sung today.

    G4:.75 A4:.25 G4:.5 E4:1.5 | G4:.75 A4:.25 G4:.5 E4:1.5 | D5:1 D5:.5 B4:1.5 | C5:1 C5:.5 G4:1.5 |
    A4:1 A4:.5 C5:.75 B4:.25 A4:.5 | G4:.75 A4:.25 G4:.5 E4:1.5 |
    A4:1 A4:.5 C5:.75 B4:.25 A4:.5 | G4:.75 A4:.25 G4:.5 E4:1.5 |
    D5:1 D5:.5 F5:.75 D5:.25 B4:.5 | C5:1.5 E5:1.5 | C5:.75 G4:.25 E4:.5 G4:.75 F4:.25 D4:.5 | C4:3

**4. Ode to Joy (Ninth Symphony), Ludwig van Beethoven, died 1827, first played 1824.**
First half, 32 beats, 18 s a turn (107 beats a minute). Source: score on Wikipedia.

    E4:1 E4:1 F4:1 G4:1 | G4:1 F4:1 E4:1 D4:1 | C4:1 C4:1 D4:1 E4:1 | E4:1.5 D4:.5 D4:2 |
    E4:1 E4:1 F4:1 G4:1 | G4:1 F4:1 E4:1 D4:1 | C4:1 C4:1 D4:1 E4:1 | D4:1.5 C4:.5 C4:2

Second half (the 5 and 3 beats are right: that E comes early):

    D4:1 D4:1 E4:1 C4:1 | D4:1 E4:.5 F4:.5 E4:1 C4:1 | D4:1 E4:.5 F4:.5 E4:1 D4:1 | C4:1 D4:1 G3:1 E4:2 |
    E4:1 F4:1 G4:1 | G4:1 F4:1 E4:1 D4:1 | C4:1 C4:1 D4:1 E4:1 | D4:1.5 C4:.5 C4:2

Not used: the Swan Lake theme. Tchaikovsky died in 1893, so it is free, but we found no
score to check the notes against.

## Photographs worth looking at

In the scratch folder `ref_musicbox`, not in the project.

| File | Shows |
|---|---|
| MusicmovementSankyo18notes31SXO1A_36AX01A.JPG | from straight above, sharp: the main one |
| gh/3dp-music-box-custom-cylinder-1.jpg | whole movement at an angle, with real light on it |
| gh/3dp-music-box-custom-cylinder-3.jpg | cylinder taken out: bedplate, worm wheel, comb |
| gh/3dp-music-box-custom-cylinder-4.jpg | the cylinder's pins and its gear, close |
| guy_big.png, guy_480.webm | the ratchet, the key, the worm and fly from the side, all gears |

The `gh` pictures are from gsyan888's GitHub project; its licence was not checked.

## What is real and what is a guess

- Measured: the layout, the cylinder and comb, how the tempo falls, the notes, their
  fades and first levels, the pluck, the clicks and their rhythm.
- From one source only: the gears, the fly's 3600 turns a minute, the 40 cm spring,
  the ratchet's 6 teeth and 4 pawls.
- Guessed or rough: the heights, the key's grip, the turns of the key (3 to 4), 12
  clicks for a turn, whether the slow end is the spring running out.
- Not found: the force on the key, the weight in grams, the key's thread, the
  fly's exact shape, the sound of the whirr, how the last tooth sounds when a
  pin stops halfway.
- No maker's name anywhere: the photographed ones say Sankyo on the case.

## What was built

| Touch | What happens |
|---|---|
| Turn the key in circles | it clicks as it winds, and the tune plays while there is spring left |
| Leave it | the tune slows, very slow at the end, and stops |
| Rest a finger on the cylinder | it stops; let go and it plays on |
| Draw a finger across the comb | each tooth sounds |
| Pick another colour | another cylinder: each colour is its own tune |

- Each note is made in code from the measured partials and fades; no recording is in the game.
- The comb is tuned 19 half steps above the written notes, as measured. It can be changed in the tuning panel.
- The key sits on top of the spring case, our own choice: on the real one it is
  under the board, where no finger on a screen could reach it.
- The fly turns 60 times a second, so it is drawn as a veil.

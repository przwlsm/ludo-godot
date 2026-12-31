# Singing bowl: the plan

## Bowls that were measured in a laboratory

| Number | From |
|---|---|
| Four real bowls. Note 236 / 187 / 347 / 428 Hz, radius 7.5 / 8.9 / 6.0 / 5.9 cm, rim 3.4 / 3.8 / 3.1 / 3.7 mm thick, 690 / 814 / 306 / 312 g | Terwagne and Bush, "Tibetan singing bowls", Nonlinearity 24 (2011), arXiv 1106.6348, table 1 |
| A strike sounds many notes, (2,0) to (6,0); rubbing sounds almost only the lowest | same, figure 3 |
| The lowest note is really two, because no bowl is quite round: that is the slow beating | same, figure 3 |
| Bowl 1 falls from 236 to 188 Hz as it is filled with water | same, table 1 and figure 7 |
| The rim's nodes turn with the mallet, so the sound comes and goes as it circles | Inacio, Henrique and Antunes, read as a summary |

## Recordings we measured ourselves

From Wikimedia Commons. A guide only; none of the sound goes in the game.
"dB/s" is how fast that note fades.

| Struck bowl | Notes (Hz) | Times the lowest | Fades (dB/s) | How loud at first |
|---|---|---|---|---|
| Nepalese Full Moon, CC BY 4.0 | 346, 994, 1839, 2897 | 1, 2.87, 5.31, 8.36 | 2.5, 1.5, 1.6, 1.5 | 0, -3, -34, -44 dB |
| 4.5 inch, CC BY-SA 4.0 | 361, 999, 1868, 2884, 4094 | 1, 2.77, 5.17, 7.99, 11.3 | 1.2, 1.5, 2.5, 3.4, 6.7 | 0, -2, -2, -10, -19 dB |

- So a struck bowl takes 24-49 s to fade by 60 dB.
- The Full Moon's lowest note is a pair, 346.36 and 347.27 Hz: it swells and
  fades about once a second.
- Another 4.5 inch recording, rubbed: one note, 524 Hz, with the next at twice
  that 35 dB weaker. It takes about 4 s to grow to full, then swings by about 7 dB
  every few seconds.

## How it is played

No source says how many seconds one turn takes. Three makers' playing guides
(bodhisattva.com, soundtopia.com, himalayasshop.com) agree on the rest: go slowly
and evenly, let the sound build, and if you rush, the mallet chatters on the rim.

| Touch | What happens |
|---|---|
| Tap the rim or the inside | It is struck: harder is louder and brighter |
| Circle the rim slowly | The lowest note grows, full after about 4 s |
| Circle too fast (about two turns a second on the bronze bowl) | The mallet chatters and the note dies |
| Rest a finger | It goes quiet in about a second |
| Hand over the phone | It is hushed |

## What is real and what is a guess

- Measured: notes, fades and first levels of the bronze bowl and of four of the
  Full Moon's; the Full Moon's beating; the lowest note of the deep bowl; how the
  song grows and swells; the note an octave up; the size of the ripples (waves
  held by surface tension: 1.5 mm at 361 Hz) and that they start at the four
  places where the rim swings most.
- Guessed: the deep bowl's higher notes (same ratios), the Full Moon's fifth note,
  everything about the crystal bowl, the speeds where it starts to sing and to
  chatter, how fast a finger stops it.
- Changed on purpose: the picture shows every bowl the same size. On a phone's
  own speaker the deep bowl also sounds its octave more strongly, because such a
  speaker can hardly play 187 Hz. The water does not lower the notes.

## The sound

The engine got a new part, held notes (Tone in toy_synth.h): the toy's physics
sets how loud each is, every frame, and the engine glides there without a click.
Rendered on the phone and measured against the recordings:

| | Recordings | Ours |
|---|---|---|
| Fades, bronze (dB/s) | 1.2, 1.5, 2.5, 3.4, 6.7 | 1.1, 1.4, 2.4, 3.3, 6.6 |
| Rubbed: time to grow | about 4 s | 3-4 s |
| Rubbed: swing | about 7 dB | 6 dB, up to 9 in earphones |
| Rubbed: an octave up | -35 dB | -33 dB |

## The picture

A hammered bowl on a silk cushion, half filled with water. Baked dents
(tools/make_hammered.py). Ripples run in from the wall; a strong note breaks them
into a net of standing waves, as in Terwagne and Bush's photographs.

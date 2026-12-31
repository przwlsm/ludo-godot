# Flip lighter: the plan

## Gathered data

| Number | From |
|---|---|
| Closed 57 x 38 x 13 mm, about 57 g | shops' data for the common windproof lighter |
| The lid is 21.7 mm tall and opens to 169 degrees | measured in "Zippo Aperto.JPG" (Wikimedia Commons), from straight in front |
| Chimney 17.8 x 17.5 mm; wheel 8.6 mm across; cam lever 12 mm | same photograph |
| The flame stands about 32 mm above the chimney, 7 mm wide, nearly invisible at its foot | measured in "Zippo burning with black background.jpg" |
| A flame flickers about 1.5 / sqrt(width in m) times a second: 16 Hz at this width | Trefethen and Panton 1990, Cetegen and Ahmed 1993, as cited by Xia et al. |

Sound, measured in "Son d'ouverture, d'allumage et de fermeture d'un briquet
Zippo.ogg" (Wikimedia Commons). A guide only; none of it is in the game.

| | What is heard |
|---|---|
| Open | the cam ticks, 44 ms later the lid clangs. Nearly all of it at 5-15 kHz, 20 dB weaker after 36 ms |
| Strike | a hit, another 26 ms later; the scrape of the flint around 9 kHz |
| Shut | the cam snaps about 28 ms before the lid lands; it bounces and lands again after 12 ms |

## How it is played

| Touch | What happens |
|---|---|
| Tap the lid, or flick the wrist | It flips open or shut |
| Turn the lid with a finger | Let go before it snaps over and it falls back |
| Roll the wheel down, or tap it | Sparks; quick enough and it lights |
| Shut the lid | The flame is out, a little smoke |
| Tilt the phone | The flame still stands straight up |

## Decisions

- No microphone to blow it out. A windproof lighter is not blown out, the lid
  puts it out, and the app needs no permission to listen.
- The lid's spring is fitted so that the times above come out (tests check them).
- No maker's name, logo or pattern anywhere: the shape and the click of the best
  known lighter are registered trademarks. The engraving is our own. **Before
  release, have the shape and the sound looked at.**
- Left alone for 150 s, the flame goes out.
- Guessed: where the cam snaps over (35 degrees), how fast the wheel must turn.

## Engine

New part: Clank in toy_synth.h. A piece of metal has ten notes, each with its own
level and fade, and a burst of noise. Four pieces at once; any toy can use it.

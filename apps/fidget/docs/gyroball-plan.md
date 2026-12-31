# Gyro ball

A ball that lies in the hand with a heavy wheel inside. Start the wheel, circle the wrist, and it speeds up, hums higher and lights up. It took the place of the gyroscope on a stand, which players found confusing.

## What the real one does

- **Build.** About 70 mm across, 250-450 g. The wheel's axle (about 2 mm thick) runs with both ends in a groove about 60 mm across.
- **Why it speeds up.** Tilting the ball makes the axle walk round its groove. While it walks faster than it would roll, friction turns the wheel. One circle of the wrist is about 30 turns of the wheel: 2 circles a second make 3600 rpm, 4.5 make 8100. No exact rhythm is needed.
- **Slowing down.** Measured in a film's sound: 104 to 72 turns a second in 8-9 s.
- **Starting.** A cord, a thumb or a spring. A wheel at rest can't be started by the wrist.
- **Lamps.** Fed by the wheel's own motion. One maker lights one more of its seven lamps for each 1000 rpm; another goes from red to purple to bright blue.
- **Sound.** At 135 turns a second: a note at the turning rate, one near 530 Hz, and a broad hump at 600-900 Hz, about 20 dB above everything over 1 kHz. In the film most of the sound is at 500-1000 Hz, and slow to fast is 16 dB.

Sources: Wikipedia "Gyroscopic exercise tool"; University of Warsaw, "Principles of the Powerball" (PDF); photos, a spectrum and a film on Wikimedia Commons (looked at and measured, not used in the game); makers' manuals and shop pages for size, weight and lamps. Claims of 12 000-20 000 rpm are advertising and were not used.

## How it plays

| The player | The ball |
| --- | --- |
| swipes it | the wheel starts, red lamps come on |
| circles the phone with the wrist, or a finger on the ball | speeds up, hums higher, lights one lamp after another, then changes colour |
| holds still | runs down slowly, lamps go out one by one |
| rests a finger in the opening | stops |

Made easier than the real one on purpose:

- The help for the wrist is 1.3: a phone is harder to circle than a ball.
- It speeds up in seconds, not in half a minute.
- The first lamp needs 950 rpm and each further one 810, so all seven are in reach.
- Circling also works on a wheel at rest, just more weakly.

Tilting in circles and swinging in circles both count; shaking to and fro doesn't (`CirclingSense`). Only a new lamp is felt, as one light tap. Nothing buzzes while it runs.

## What was built

- `domain/gyroball`: the wheel, its axle in the groove, the lamps.
- `application/circling_sense.gd`: finds circles in the phone's motion.
- `application/gyroball_toy.gd`: swipe, wrist, finger, hum, chimes, advice.
- `presentation/gyroball`: the shell shader sends the eye's ray on through the glass to the wheel, the groove or the far wall, so nothing transparent is drawn twice. The lamps draw a dot, a comet or a whole ring, depending on how far the wheel turns while an eye looks.
- Balls: blue, amber and clear glass, and red metal.
- The hum is made of 14 notes at multiples of the turning rate, strongest near 730 Hz. Checked against the film by octaves: 500-1000 Hz strongest, 250-500 Hz 13 dB below (film 20), 1-2 kHz 11 below (9-16).

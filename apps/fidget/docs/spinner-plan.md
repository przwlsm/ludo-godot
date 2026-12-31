# Spinner: build plan

Aim: the first version you hold is already the beautiful, complete one. After
that we change **numbers, not code**.

**Purpose: stress relief.** The player should feel calm and happy within
seconds. When realism and calm disagree, calm wins: soft sounds, warm light, no
sudden noise or flash, no score, no timer, nothing to lose. Opening the app
goes straight to the toy. (Store text must not promise medical benefits.)

How we avoid rework:

1. Answer the risky technical questions first, with small throwaway tests (step 1).
2. Decide the design here, before code (sections A-F).
3. Prove the physics with automatic tests against real measurements (step 2).
4. Keep every "feel" number in one data file, with a hidden tuning panel on the
   phone. Heavier, smoother, louder: move a slider, save, done.

Honest limit: feel cannot be calculated completely. Expect a tuning session on
the phone. It should not need code to be rewritten.

## Checked already (2026-12-31)

| Question | Answer |
|---|---|
| Gyroscope, accelerometer, gravity in Godot 4.7? | Built in, but **off by default**; three project settings turn them on |
| Fine vibration without a plugin? | Predefined effects already work through `Haptics` in godot-kit. Custom patterns should work the same way (test T3) |
| Android build tools | Godot 4.7.2 templates, Android SDK and NDK are installed |
| Test phone (Moto G24 Power) | Gyro 400 Hz, screen 60/90 Hz, sound 48 kHz; motor has no strength control; **vibration is switched off in its settings** |

## Step 1 results (test phone, 2026-12-31)

| Test | Result | Decision |
|---|---|---|
| T1 Turning | The engine updates the gyroscope only every second frame. Our plugin reads it 202 times a second, none missed, 0.14 ms a frame | Own plugin, "Feel" (Kotlin) |
| T2 Tap to sound | The engine takes about 83 ms, our C++ engine 21-24 ms with no gaps | Sound in C++ (Oboe) |
| T3 Vibration | Plays. Whether 6, 12 and 20 ticks a second feel separate is for the player to say | Bumps, at most 12 a second |
| T4 Blur | 16 live samples run at 89 fps but look grainy; 64 drop to 37, and the phone then stays at 45 even when the load is gone | Blur baked beforehand; never overload the phone |
| T5 Sensors | Gyroscope, push, gravity, magnet, light, near: all there | Use them as in the table below |

## A. Physics (our own code, `domain/`)

State: angle, spin speed, small wobble in two directions.

- **Slowing:** `I * dw/dt = -(T0 * load + b*w + c*w^2)`: constant bearing
  friction, bearing grease, air drag. Constant friction gives the real dead stop.
- **Weight:** `I` comes from each material's density and the real shape.
- **Finger:** a contact, not a "set speed" command. The finger grips an arm and
  can slip, so a slow drag, a flick, a brake and a grab all work by one rule.
  Pinching the centre cap brakes gently.
- **Phone turning:** the gyroscope turns the frame around the spinner, so it
  keeps its own motion. Only bearing friction passes the turn on.
- **Phone tilting while spinning:** a spinning weight answers at right angles
  (gyroscopic precession). Shown as a small, damped wobble.
- **Shaking:** raises the bearing load and makes it rattle inside its real gap.
- Fixed small time steps, independent of the screen's frame rate.

## B. Look (`presentation/`)

- Drawn by one shader from exact formulas and real sizes (75 mm class, 22 mm
  bearing), so it is razor sharp on any screen and weight and picture agree.
  Seen from above, this looks better and costs less than a 3D model.
- Dark studio with soft light panels; reflections move as the phone tilts.
- **Motion blur is the key effect.** Slow: the sharp model. Fast: a disc smeared
  by the exact angle covered in one frame (baked by `tools/bake_spinner.gd`, lit live), highlights staying
  still as on real metal. The two blend, with no visible switch.
- Lights in the arms draw rings with the same method; brighter in a dark room if
  the light sensor test passes.
- Materials: steel, brass, matte plastic, ceramic. Each has its own weight,
  friction, sound and shine.

## C. Sound

- Layers made in code, mixed live from the physics: air whoosh, bearing hiss,
  slow ball ticks, finger tap, rattle, grab.
- The hiss (4-12 kHz) carries the speed: about 30 dB quieter by the end, as
  measured on a real one. No deep hum that follows speed.
- Tilt and grip change the hiss slightly, so it never sounds like a loop.

## Earphones and other outputs

- Stereo. In earphones each ear hears the arms pass at its own moment, the wind
  is wide, the highs are gentler, and taps ring a little in front of you.
- Plugged in or out: the sound moves over and always fades in softly.
- The player's own music keeps playing underneath.
- Bluetooth adds its own delay (often 0.1-0.2 s) that no app can remove. The
  steady sound doesn't show it; taps do.

## Sensors: use each one where a real toy would react

| Sensor | Spinner | Later toys |
|---|---|---|
| Gyroscope | Spinner keeps its own motion as the phone turns; wobble | Dial, coin |
| Gravity (tilt) | Reflections, bearing load | Steel balls, cradle |
| Push / shake | Rattle | Steel balls, switches |
| Light | Glows softly in a dark room | All |
| Near (hand over the screen) | Hand over the toy: it slows gently and hushes | All |
| Magnetic field | Not used | A real magnet near the phone moves the slider or balls |
| Touch size, where the phone reports it | Finger pressure on the brake | Squishy ball |
| Microphone (asks first) | Later: blow to spin | Bubble popper |

Every toy works fully without the sensors a phone lacks.

## D. Vibration

| Moment | Good motor | Basic motor (test phone) |
|---|---|---|
| Flick | Kick sized by the push | Click or heavy click |
| Fast spin | Very light texture | None: a constant buzz feels cheap |
| Slowing | Ticks that spread apart | Ticks, at most about 12 a second |
| Grab | Thud | Heavy click |
| Shake | Rattle | Short ticks |

If the phone's vibration is off, the game says so once, gently.

## E. Code layout

Same layers as every game here (see `AGENTS.md`).

- `domain/spinner/`: physics only, no nodes.
- `application/`: runs the toy, turns events into sound and vibration requests.
- Ports: `MotionSensor`, `ToySound`, `ToyHaptics`. Later toys reuse them, and a
  C++ or Kotlin version could replace one without touching the toy.
- `data/toys/spinner.json`: every feel number, range-checked when read.
- Shared parts move to `packages/godot-kit` when toy 2 needs them, not before.

## F. Screen

- One layout unit is the same real size on every device (`DeviceScreen`), and
  `ToyLayout` places toy and buttons on any shape. A tablet shows the toy at up
  to 1.25 times its real size.
- Phones stay upright, so turning one spins the toy, not the picture. Tablets and
  open foldables work at any angle.
- At rest it draws 30 pictures a second, and after a minute lets the phone sleep.

The spinner and nothing else. A small material picker and settings hide while
you play. No ads, no pop-ups, no score.

## Steps

### Step 1. Risk tests (small, thrown away afterwards)

| Test | Pass when | If it fails |
|---|---|---|
| T1 Gyro through Godot | Smooth, no visible lag when the phone turns | Kotlin sensor plugin |
| T2 Tap to sound | Feels instant; estimated delay under 60 ms | C++ sound with Oboe |
| T3 Vibration patterns | Clean separate ticks at 12 a second | Predefined effects only |
| T4 Blur shader | Steady 60 fps or more on the phone, no banding | Fewer blur samples |
| T5 Light sensor (optional) | Readable without a plugin | Leave it out |

### Step 2. Physics and automatic tests

- Plastic: last 7 s slows at 2.1 rad/s every second (within 10%), then stops dead.
- Premium steel: 140 rad/s to stop in about 104 s (within 10%).
- Same result at 30, 60 and 90 frames a second.
- Turning the phone does not change the spin, apart from bearing friction.
- A finger can never add more speed than it is moving.

### Step 3. The complete spinner

Model, light, blur, sound, vibration, four materials, screen, tuning panel.
Checked with off-screen pictures and sound graphs before it reaches the phone.

### Step 4. On the phone, with you

You play; we move sliders. Checks: steady frame rate, phone not getting hot,
good with sound off, good with vibration off.

### Step 5. Done

All seven checks in `toys.md` pass. Then toy 2.

## Not in this toy

Blow-to-spin (needs microphone permission), shop, accounts, online features.

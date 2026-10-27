class_name SoundBank
## Original sound effects synthesised from sine waves and filtered noise when the
## app starts: no recordings or third-party samples. Each sound is a function of
## time, rendered once into a 16-bit PCM AudioStreamWAV.

const RATE := 22050

## name -> length in seconds.
const LENGTHS := {
	"tap": 0.06, "dice_hit": 0.16, "dice_rattle": 0.48, "step": 0.13, "enter": 0.3,
	"capture": 0.62, "home": 1.0, "six": 0.42, "win": 1.9, "lose": 0.9,
	"reward": 0.75, "turn": 0.42, "whoosh": 0.3,
	"wind": 6.0, "bird_tweet": 0.5, "bird_warble": 0.9, "bird_trill": 0.7,
}
## Sounds that play on a loop; their ends are blended into their starts so the
## loop has no seam.
const LOOPS := ["dice_rattle", "wind"]
const SEAM_SECONDS := 0.4


static func build_all() -> Dictionary:
	var out := {}
	for sound_name: String in LENGTHS:
		out[sound_name] = build(sound_name)
	return out


static func build(sound_name: String) -> AudioStreamWAV:
	var count := int(LENGTHS[sound_name] * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var state := {"lp": 0.0, "lp2": 0.0, "seed": 17}
	var looped := LOOPS.has(sound_name) and sound_name != "dice_rattle"
	var seam := int(SEAM_SECONDS * RATE) if looped else 0
	var samples := PackedFloat32Array()
	samples.resize(count + seam)
	for i in count + seam:
		samples[i] = _sample(sound_name, float(i) / RATE, i, state)
	for i in count:
		var v := samples[i]
		if i < seam:
			# Crossfade the extra tail into the head: the loop joins seamlessly.
			var w := float(i) / seam
			v = v * w + samples[count + i] * (1.0 - w)
		var fade := 1.0 if looped else minf(1.0, float(count - i) / (RATE * 0.02))
		data.encode_s16(i * 2, int(clampf(tanh(v) * fade, -1.0, 1.0) * 26000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	if LOOPS.has(sound_name):
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream


static func _tone(t: float, freq: float, decay: float) -> float:
	if t < 0.0:
		return 0.0
	return sin(TAU * freq * t) * exp(-decay * t) * minf(1.0, t / 0.003)


## A struck bell: the fundamental plus the inharmonic partials of real metal.
static func _bell(t: float, freq: float, decay: float) -> float:
	return _tone(t, freq, decay) + 0.35 * _tone(t, freq * 2.76, decay * 1.7) + 0.18 * _tone(t, freq * 5.4, decay * 2.6)


static func _noise(i: int) -> float:
	var n := sin(i * 78.233 + 13.73) * 43758.5453
	return (n - floorf(n)) * 2.0 - 1.0


## One-pole low-pass on a running state, `k` between 0 (closed) and 1 (open).
static func _lowpass(state: Dictionary, key: String, x: float, k: float) -> float:
	state[key] += k * (x - state[key])
	return state[key]


static func _sample(sound_name: String, t: float, i: int, state: Dictionary) -> float:
	match sound_name:
		"tap":
			return 0.32 * _tone(t, 1250.0, 95.0) + 0.12 * _noise(i) * exp(-t * 320.0)
		"dice_hit":
			# Hard plastic on wood: a bright click, the dice ringing, a soft knock.
			var click := _lowpass(state, "lp", _noise(i), 0.55) * exp(-t * 110.0)
			return 0.9 * click + 0.28 * _tone(t, 2150.0, 70.0) + 0.16 * _tone(t, 3430.0, 95.0) + 0.45 * _tone(t, 190.0, 42.0)
		"dice_rattle":
			# Dice knocking together in a cupped hand: short clicks at uneven gaps.
			var v := 0.0
			for start in [0.0, 0.05, 0.11, 0.155, 0.22, 0.27, 0.33, 0.39, 0.43]:
				var dt: float = t - start
				if dt >= 0.0 and dt < 0.05:
					v += (0.5 * _noise(i + int(start * 1000.0)) * exp(-dt * 180.0) + 0.22 * _tone(dt, 2600.0 + start * 2400.0, 120.0))
			return _lowpass(state, "lp", v, 0.7)
		"step":
			# A wooden coin set down on a wooden board.
			return 0.62 * _tone(t, 610.0, 52.0) + 0.2 * _tone(t, 1230.0, 85.0) + 0.3 * _tone(t, 150.0, 40.0) + 0.14 * _noise(i) * exp(-t * 420.0)
		"enter":
			var sweep := sin(TAU * (300.0 * t + 1500.0 * t * t)) * exp(-t * 11.0) * minf(1.0, t / 0.01)
			return 0.5 * sweep + 0.3 * _bell(t - 0.09, 1320.0, 14.0)
		"capture":
			# A whoosh as the coin is knocked away, then it lands back in its yard.
			var env := sin(clampf(t / 0.32, 0.0, 1.0) * PI)
			var air := _lowpass(state, "lp", _noise(i), 0.08 + 0.3 * env) * env * 1.4
			return air + 0.75 * _tone(t - 0.03, 105.0, 16.0) + 0.4 * _tone(t - 0.03, 210.0, 22.0) + 0.3 * _tone(t - 0.36, 520.0, 30.0)
		"home":
			var notes := [659.25, 783.99, 1046.5, 1318.5]
			var v := 0.0
			for n in notes.size():
				v += 0.3 * _bell(t - n * 0.085, notes[n], 6.5)
			return v
		"six":
			return 0.35 * _bell(t, 783.99, 12.0) + 0.35 * _bell(t - 0.07, 987.77, 12.0) + 0.4 * _bell(t - 0.14, 1174.7, 9.0)
		"win":
			var arpeggio := [523.25, 659.25, 783.99, 1046.5]
			var v := 0.0
			for n in arpeggio.size():
				v += 0.26 * _bell(t - n * 0.12, arpeggio[n], 5.0)
			var held := t - 0.5
			if held > 0.0:
				var vibrato := 1.0 + 0.004 * sin(TAU * 5.5 * held)
				for f in [523.25, 659.25, 783.99, 1046.5]:
					v += 0.11 * sin(TAU * f * vibrato * held) * exp(-1.6 * held) * minf(1.0, held / 0.05)
			return v
		"lose":
			return 0.4 * _bell(t, 523.25, 6.0) + 0.4 * _bell(t - 0.22, 415.3, 5.0)
		"reward":
			var v := 0.0
			var notes := [1567.98, 2093.0, 2637.0, 3136.0]
			for n in notes.size():
				v += 0.2 * _bell(t - n * 0.055, notes[n], 9.0)
			return v + 0.06 * _noise(i) * exp(-t * 14.0) * sin(TAU * 9.0 * t)
		"turn":
			return 0.32 * _bell(t, 880.0, 9.0) + 0.3 * _bell(t - 0.12, 1174.66, 8.0)
		"whoosh":
			var env := sin(clampf(t / 0.3, 0.0, 1.0) * PI)
			return _lowpass(state, "lp", _noise(i), 0.05 + 0.25 * env) * env * 1.1
		"wind":
			# Air through leaves: soft filtered noise that swells in slow gusts.
			var gust := 0.55 + 0.3 * sin(TAU * t / 6.0) + 0.15 * sin(TAU * t / 2.0 + 1.3)
			var low := _lowpass(state, "lp", _noise(i), 0.02 + 0.03 * gust)
			var rustle := _lowpass(state, "lp2", _noise(i + 7919), 0.25) * 0.12 * gust * gust
			return (low * 2.2 + rustle) * gust * 0.8
		"bird_tweet":
			var v := 0.0
			for start in [0.0, 0.13, 0.26]:
				var dt: float = t - start
				if dt >= 0.0 and dt < 0.09:
					var f := 3200.0 + 2600.0 * dt / 0.09
					v += sin(TAU * f * dt) * sin(PI * dt / 0.09) * 0.32
			return v
		"bird_warble":
			var env := sin(clampf(t / 0.85, 0.0, 1.0) * PI)
			var f := 2700.0 + 600.0 * sin(TAU * 22.0 * t) + 400.0 * sin(TAU * 1.5 * t)
			state.lp2 += TAU * f / RATE
			return sin(state.lp2) * env * 0.22
		"bird_trill":
			var pulse := maxf(0.0, sin(TAU * 18.0 * t))
			var env := sin(clampf(t / 0.65, 0.0, 1.0) * PI)
			var f := 4200.0 - 1200.0 * t
			state.lp2 += TAU * f / RATE
			return sin(state.lp2) * pulse * env * 0.28
	return 0.0

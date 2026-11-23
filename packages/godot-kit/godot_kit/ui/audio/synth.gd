class_name Synth
## Building blocks for original sounds made from sine waves and filtered noise:
## no recordings and no third-party samples, so nothing to license. A sound is a
## function of time rendered once into a 16-bit PCM AudioStreamWAV.

const RATE := 22050
## The loudest a rendered sample gets, out of 32767: headroom against clipping.
const PEAK := 26000.0


## A sine that starts with a 3 ms ramp (no click) and dies away at `decay`/s.
static func tone(t: float, freq: float, decay: float) -> float:
	if t < 0.0:
		return 0.0
	return sin(TAU * freq * t) * exp(-decay * t) * minf(1.0, t / 0.003)


## A struck bell: the fundamental plus the inharmonic partials of real metal.
static func bell(t: float, freq: float, decay: float) -> float:
	return tone(t, freq, decay) + 0.35 * tone(t, freq * 2.76, decay * 1.7) + 0.18 * tone(t, freq * 5.4, decay * 2.6)


## A wooden bar (marimba): a warm fundamental and its 4th harmonic, which dies fast.
static func marimba(t: float, freq: float, decay: float) -> float:
	return tone(t, freq, decay) + 0.25 * tone(t, freq * 4.0, decay * 3.0) + 0.08 * tone(t, freq * 10.0, decay * 6.0)


## Repeatable white noise in -1..1 for sample index `i`.
static func noise(i: int) -> float:
	var n := sin(i * 78.233 + 13.73) * 43758.5453
	return (n - floorf(n)) * 2.0 - 1.0


## One-pole low-pass on a running `state[key]`; `k` from 0 (closed) to 1 (open).
static func lowpass(state: Dictionary, key: String, x: float, k: float) -> float:
	state[key] = state.get(key, 0.0) + k * (x - state.get(key, 0.0))
	return state[key]


## Equal-tempered pitch: MIDI note 69 is A4 (440 Hz).
static func pitch(midi_note: float) -> float:
	return 440.0 * pow(2.0, (midi_note - 69.0) / 12.0)


## Renders `sample(t, i, state) -> float` for `seconds`. A non-looping sound
## fades out over its last 20 ms so it never ends on a click.
static func render(sample: Callable, seconds: float) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var state := {}
	for i in count:
		samples[i] = sample.call(float(i) / RATE, i, state)
	return to_wav(samples, false)


## Soft-clips (tanh) the samples into a mono 16-bit stream. A looping stream
## loops over all of them; a one-shot one fades out over its last 20 ms.
static func to_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var count := samples.size()
	var data := PackedByteArray()
	data.resize(count * 2)
	var fade_samples := RATE * 0.02
	for i in count:
		var fade := 1.0 if loop else minf(1.0, float(count - i) / fade_samples)
		data.encode_s16(i * 2, int(clampf(tanh(samples[i]) * fade, -1.0, 1.0) * PEAK))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream


## Folds everything past `length` samples back onto the start, so notes that
## ring over the end of a loop carry on into its beginning: a seamless loop.
static func wrap_tail(samples: PackedFloat32Array, length: int) -> PackedFloat32Array:
	var out := samples.slice(0, length)
	for i in range(length, samples.size()):
		out[(i - length) % length] += samples[i]
	return out

class_name MossSounds
## Mosswick's sound effects, synthesised from scratch (godot-kit Synth): soft
## wood, leaves and a marimba, to match the calm storybook look. No samples,
## so nothing to license. Built once at start-up on a worker thread.

## name -> length in seconds.
const LENGTHS := {
	"tap": 0.08, "leaf": 0.16, "leaf_off": 0.12, "panda": 0.5, "panda_off": 0.3,
	"oops": 0.55, "hint": 0.8, "solve": 2.0, "reward": 0.8, "sheet": 0.3,
}


static func build_all() -> Dictionary:
	var out := {}
	for sound_name: String in LENGTHS:
		out[sound_name] = Synth.render(_sample.bind(sound_name), LENGTHS[sound_name])
	return out


static func _sample(t: float, i: int, state: Dictionary, sound_name: String) -> float:
	match sound_name:
		"tap":
			# A fingertip on a wooden button.
			return 0.28 * Synth.tone(t, 880.0, 85.0) + 0.1 * Synth.tone(t, 1760.0, 150.0) + 0.08 * Synth.noise(i) * exp(-t * 500.0)
		"leaf":
			# A leaf laid down: a short, soft rustle with a little bright edge.
			var env := minf(1.0, t / 0.012) * exp(-t * 30.0)
			var rustle := Synth.lowpass(state, "lp", Synth.noise(i), 0.35)
			return 0.75 * rustle * env + 0.06 * Synth.tone(t, 2600.0, 60.0)
		"leaf_off":
			var env := minf(1.0, t / 0.01) * exp(-t * 40.0)
			return 0.5 * Synth.lowpass(state, "lp", Synth.noise(i), 0.2) * env
		"panda":
			# A happy wooden pop: a quick upward blip, then a marimba note.
			var blip := sin(TAU * (420.0 * t + 4200.0 * t * t)) * exp(-t * 60.0) * minf(1.0, t / 0.004)
			return 0.22 * blip + 0.5 * Synth.marimba(t - 0.02, Synth.pitch(72), 9.0) + 0.18 * Synth.marimba(t - 0.02, Synth.pitch(79), 12.0)
		"panda_off":
			return 0.4 * Synth.marimba(t, Synth.pitch(67), 14.0) + 0.2 * Synth.tone(t, 160.0, 30.0)
		"oops":
			# A gentle "uh-oh": two soft, muted notes going down. Never harsh.
			return 0.4 * Synth.marimba(t, Synth.pitch(64), 10.0) + 0.42 * Synth.marimba(t - 0.16, Synth.pitch(60), 9.0)
		"hint":
			# Barnaby's lantern lights: two warm bell notes.
			return 0.26 * Synth.bell(t, Synth.pitch(81), 7.0) + 0.24 * Synth.bell(t - 0.13, Synth.pitch(88), 6.0)
		"solve":
			# A marimba run up the chord, then a soft held chord with a little shimmer.
			var v := 0.0
			var run := [72, 76, 79, 84, 88]
			for n in run.size():
				v += 0.3 * Synth.marimba(t - n * 0.09, Synth.pitch(run[n]), 6.0)
			var held := t - 0.5
			if held > 0.0:
				for note: int in [72, 76, 79]:
					v += 0.09 * sin(TAU * Synth.pitch(note) * held) * exp(-1.5 * held) * minf(1.0, held / 0.08)
				v += 0.12 * Synth.bell(held, Synth.pitch(96), 5.0)
			return v
		"reward":
			var v := 0.0
			var notes := [84, 88, 91, 96]
			for n in notes.size():
				v += 0.18 * Synth.bell(t - n * 0.06, Synth.pitch(notes[n]), 9.0)
			return v
		"sheet":
			# A page turning: filtered air that swells and settles.
			var env := sin(clampf(t / 0.28, 0.0, 1.0) * PI)
			return Synth.lowpass(state, "lp", Synth.noise(i), 0.04 + 0.2 * env) * env * 0.9
	return 0.0

extends SceneTree
## Renders Mosswick's background music, an original calm loop made with the
## godot-kit Synth (no samples, so nothing to license):
##   npm run music --workspace mosswick
## writes assets/audio/music/village_loop.wav. A soft pad plays the chords, a
## low marimba the roots, and a music-box marimba a slow pentatonic tune.
## Notes that ring past the end are folded onto the start, so it loops cleanly.

const OUT := "res://assets/audio/music/village_loop.wav"
const BPM := 76.0
const BEATS_PER_BAR := 4
## Extra seconds rendered past the loop for ringing notes, folded back in.
const TAIL := 4.0

## One chord per bar, as MIDI notes (C, Am, F, G, C, Am, F, G).
const CHORDS := [
	[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62],
	[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62],
]
## The tune: [bar, beat, MIDI note]. Pentatonic (C D E G A), so it never clashes.
const TUNE := [
	[0, 0.0, 76], [0, 1.0, 79], [0, 2.0, 81], [0, 3.0, 79],
	[1, 0.0, 76], [1, 1.5, 72], [1, 2.0, 74], [1, 3.0, 76],
	[2, 0.0, 81], [2, 1.0, 84], [2, 2.0, 81], [2, 3.0, 79],
	[3, 0.0, 79], [3, 1.0, 76], [3, 2.5, 74],
	[4, 0.0, 76], [4, 0.5, 79], [4, 1.0, 84], [4, 2.0, 79], [4, 3.0, 76],
	[5, 0.0, 81], [5, 1.0, 79], [5, 2.0, 76], [5, 3.0, 74],
	[6, 0.0, 72], [6, 1.0, 74], [6, 2.0, 76], [6, 3.0, 79],
	[7, 0.0, 74], [7, 1.5, 76], [7, 2.0, 74],
]


func _initialize() -> void:
	var beat := 60.0 / BPM
	var bar := beat * BEATS_PER_BAR
	var length := int(CHORDS.size() * bar * Synth.RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length + int(TAIL * Synth.RATE))
	for b in CHORDS.size():
		var start := b * bar
		for note: int in CHORDS[b]:
			_pad(buffer, start, bar, Synth.pitch(note), 0.07)
		_note(buffer, start, Synth.pitch(CHORDS[b][0] - 12), 0.22, 3.5)
		_note(buffer, start + 2.0 * beat, Synth.pitch(CHORDS[b][0] - 12), 0.12, 4.0)
	for entry: Array in TUNE:
		_note(buffer, entry[0] * bar + entry[1] * beat, Synth.pitch(entry[2]), 0.2, 4.5)
	var wav := Synth.to_wav(Synth.wrap_tail(buffer, length), true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var error := wav.save_to_wav(ProjectSettings.globalize_path(OUT))
	print("render_music: %s, %.1f s, %s" % [OUT, float(length) / Synth.RATE, error_string(error)])
	quit(0 if error == OK else 1)


## A marimba note added into the buffer from `start` seconds.
func _note(buffer: PackedFloat32Array, start: float, freq: float, volume: float, decay: float) -> void:
	var first := int(start * Synth.RATE)
	var count := mini(int(2.5 * Synth.RATE), buffer.size() - first)
	for i in count:
		buffer[first + i] += volume * Synth.marimba(float(i) / Synth.RATE, freq, decay)


## A soft pad note: slow swell, gentle hold, slow release, two detuned sines.
func _pad(buffer: PackedFloat32Array, start: float, hold: float, freq: float, volume: float) -> void:
	var first := int(start * Synth.RATE)
	var release := 1.6
	var count := mini(int((hold + release) * Synth.RATE), buffer.size() - first)
	for i in count:
		var t := float(i) / Synth.RATE
		var env := minf(1.0, t / 0.6)
		if t > hold:
			env *= maxf(0.0, 1.0 - (t - hold) / release)
		var wave := sin(TAU * freq * t) + 0.6 * sin(TAU * freq * 1.003 * t) + 0.15 * sin(TAU * freq * 2.0 * t)
		buffer[first + i] += volume * env * wave

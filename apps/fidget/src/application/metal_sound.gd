class_name MetalSound
extends RefCounted
## Turns a struck metal from a toy's data file into the numbers ToySound's
## set_metal() wants.

const NOTES := 10


## "notes" is a list of [hertz, level in dB, fade in dB/s], "noise" one [level,
## hertz, fade]. Bad ones are left silent. `pitch` moves every note.
static func from_dict(data: Dictionary, pitch: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var notes: Variant = data.get("notes")
	for i in NOTES:
		var note: Variant = notes[i] if notes is Array and i < notes.size() else null
		if note is Array and note.size() == 3:
			var read := {"hertz": note[0], "level": note[1], "fade": note[2]}
			out.append(SafeRead.float_in(read, "hertz", 0.0, 40.0, 17000.0) * pitch)
			out.append(db_to_linear(SafeRead.float_in(read, "level", -80.0, -80.0, 0.0)))
			out.append(SafeRead.float_in(read, "fade", 400.0, 20.0, 10000.0))
		else:
			out.append_array([0.0, 0.0, 400.0])
	var noise: Variant = data.get("noise")
	var burst := {"level": noise[0], "hertz": noise[1], "fade": noise[2]} if noise is Array and noise.size() == 3 else {}
	out.append(SafeRead.float_in(burst, "level", 0.0, 0.0, 2.0))
	out.append(SafeRead.float_in(burst, "hertz", 8000.0, 100.0, 16000.0))
	out.append(SafeRead.float_in(burst, "fade", 1500.0, 20.0, 10000.0))
	return out

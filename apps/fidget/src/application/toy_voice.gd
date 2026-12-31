class_name ToyVoice
extends RefCounted
## How one material sounds. Read from the toy's data file, range-checked.

const NOTES := 4

## The body's own notes when struck (Hz), low to high.
var notes := PackedFloat32Array([2350.0, 4180.0, 6900.0, 9800.0])
## Seconds the lowest note rings.
var ring := 0.16
var bright := 0.7
var hiss := 0.5
var air := 0.5
var ticks := 0.5
## The low bump under a knock.
var thud := 1.0


static func from_dict(data: Dictionary) -> ToyVoice:
	var voice := ToyVoice.new()
	var listed: Variant = data.get("notes")
	if listed is Array and listed.size() == NOTES:
		for i in NOTES:
			voice.notes[i] = SafeRead.float_in({"note": listed[i]}, "note", voice.notes[i], 40.0, 18000.0)
	voice.ring = SafeRead.float_in(data, "ring", voice.ring, 0.005, 3.0)
	voice.bright = SafeRead.float_in(data, "bright", voice.bright, 0.0, 2.0)
	voice.hiss = SafeRead.float_in(data, "hiss", voice.hiss, 0.0, 2.0)
	voice.air = SafeRead.float_in(data, "air", voice.air, 0.0, 2.0)
	voice.ticks = SafeRead.float_in(data, "ticks", voice.ticks, 0.0, 2.0)
	voice.thud = SafeRead.float_in(data, "thud", voice.thud, 0.0, 2.0)
	return voice

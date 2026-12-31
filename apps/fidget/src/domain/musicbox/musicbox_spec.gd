class_name MusicboxSpec
extends RefCounted
## One music box: its comb, the tune its pins make, and its clockwork. Read from
## data/toys/musicbox.json, every value checked.

const MATERIALS := ["lullaby", "elise", "silent", "joy"]
const TEETH := 18
const MOST_NOTES := 160
const MOST_LETTERS := 4000
const NAMES := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

var title := ""
## Of each tooth (Hz), and how fast it fades (dB a second).
var hertz := PackedFloat32Array()
var fades := PackedFloat32Array()
## The pins: where round the cylinder (0..1), in order, and under which tooth.
var pin_at := PackedFloat32Array()
var pin_tooth := PackedInt32Array()
## Seconds for one turn of the cylinder, freshly wound.
var turn := 16.0
## Turns of the cylinder a full spring gives, and one turn of the key adds.
var holds := 8.0
var per_key_turn := 2.75
## Share of its pull the spring loses while it runs down; turns before the end
## where it sags; clicks for one turn of the key.
var weakens := 0.28
var sags := 0.45
var clicks := 12.0


static func from_dict(data: Dictionary, material: String) -> MusicboxSpec:
	var spec := MusicboxSpec.new()
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	var drive := _part(data, "drive")
	spec.holds = SafeRead.float_in(drive, "holds", spec.holds, 1.0, 40.0)
	spec.per_key_turn = SafeRead.float_in(drive, "perKeyTurn", spec.per_key_turn, 0.2, 20.0)
	spec.weakens = SafeRead.float_in(drive, "weakens", spec.weakens, 0.0, 0.9)
	spec.sags = SafeRead.float_in(drive, "sags", spec.sags, 0.01, 2.0)
	spec.clicks = SafeRead.float_in(drive, "clicks", spec.clicks, 1.0, 60.0)
	spec.turn = SafeRead.float_in(made_of, "turn", spec.turn, 3.0, 120.0)
	var heading: Variant = made_of.get("title")
	spec.title = heading.left(80) if heading is String else ""
	spec._cut_comb(data.get("comb"), SafeRead.float_in(drive, "raise", 19.0, -24.0, 36.0))
	spec._set_pins(made_of.get("tune"))
	return spec


## How many half steps above C0, -1 for no such note.
static func steps_of(name: String) -> int:
	var letters := name.length()
	if letters < 2 or letters > 3 or not NAMES.has(name[0]) or not name[letters - 1].is_valid_int():
		return -1
	if letters == 3 and name[1] != "#":
		return -1
	return NAMES[name[0]] + (1 if letters == 3 else 0) + 12 * int(name[letters - 1])


var _steps := PackedInt32Array()


func _cut_comb(comb: Variant, raise: float) -> void:
	for tooth in TEETH:
		var name: Variant = comb[tooth] if comb is Array and tooth < comb.size() else ""
		var steps := steps_of(name) if name is String else -1
		_steps.append(steps)
		var note := 440.0 * pow(2.0, (maxi(steps, 0) + raise - 57.0) / 12.0)
		note = clampf(note, 60.0, 5000.0)
		hertz.append(note)
		# High teeth are light and fall silent sooner, as measured.
		fades.append(clampf(20.0 * pow(note / 930.0, 1.3), 12.0, 90.0))


## Where a note has two teeth they take turns, so neither is touched while it
## still rings.
func _set_pins(tune: Variant) -> void:
	if not tune is String:
		return
	var at := 0.0
	var used := {}
	for word: String in tune.left(MOST_LETTERS).split(" ", false):
		var halves := word.split(":")
		var beats := clampf(halves[1].to_float(), 0.0, 16.0) if halves.size() == 2 else 0.0
		if beats <= 0.0:
			continue
		var steps := steps_of(halves[0])
		if steps >= 0 and _steps.has(steps) and pin_at.size() < MOST_NOTES:
			var teeth := []
			for tooth in TEETH:
				if _steps[tooth] == steps:
					teeth.append(tooth)
			var times: int = used.get(steps, 0)
			used[steps] = times + 1
			pin_at.append(at)
			pin_tooth.append(teeth[times % teeth.size()])
		at += beats
	for i in pin_at.size():
		pin_at[i] /= maxf(at, 0.001)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}

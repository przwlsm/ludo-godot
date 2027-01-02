class_name ToySettings
extends RefCounted
## What the player chose, and the feel numbers changed in the tuning panel.
## Saved on every change; anything odd in the saved file becomes the default.

const KEY := "settings"
const MOST_TUNED := 60
## Saves from before there was more than one toy.
const FIRST_TOY := "spinner"

signal changed

var volume := 0.8
var vibration := true
## Told once that the phone's own vibration is off / that earphones sound best.
var told_vibration := false
var told_earphones := false

var _store: KeyValueStore
var _allowed: Dictionary  # toy -> its materials, the first is the default
var _materials := {}  # toy -> chosen material
var _tuned := {}  # toy -> {"part/key": number}, laid over the toy's data file


func _init(store: KeyValueStore, materials: Dictionary) -> void:
	_store = store
	_allowed = materials
	var data := store.load_dict(KEY)
	volume = SafeRead.float_in(data, "volume", volume, 0.0, 1.0)
	vibration = SafeRead.bool_of(data, "vibration", vibration)
	told_vibration = SafeRead.bool_of(data, "toldVibration", false)
	told_earphones = SafeRead.bool_of(data, "toldEarphones", false)
	var chosen := _dict(data, "materials")
	if data.has("material") and not chosen.has(FIRST_TOY):
		chosen[FIRST_TOY] = data["material"]
	var tuned := _dict(data, "tuned")
	for toy: String in _allowed:
		_materials[toy] = SafeRead.one_of(chosen, toy, _allowed[toy], _allowed[toy][0])
		_tuned[toy] = _numbers(_dict(tuned, toy))
	if _allowed.has(FIRST_TOY):
		_tuned[FIRST_TOY].merge(_numbers(tuned))


func save() -> void:
	_store.save_dict(KEY, {
		"materials": _materials,
		"volume": volume,
		"vibration": vibration,
		"toldVibration": told_vibration,
		"toldEarphones": told_earphones,
		"tuned": _tuned,
	})
	changed.emit()


func material_of(toy: String) -> String:
	return _materials.get(toy, "")


func choose(toy: String, material: String) -> void:
	if _allowed.has(toy) and _allowed[toy].has(material):
		_materials[toy] = material
		save()


## A gift: one more material to choose from.
func allow(toy: String, material: String) -> void:
	if _allowed.has(toy) and not _allowed[toy].has(material):
		_allowed[toy].append(material)


func tuned(toy: String) -> Dictionary:
	return _tuned.get(toy, {})


func tune(toy: String, path: String, value: float) -> void:
	_tuned[toy][path] = value
	save()


func forget_tuning(toy: String) -> void:
	_tuned[toy] = {}
	save()


## A toy's data with its tuned numbers laid over it.
func over(toy: String, data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	var numbers := tuned(toy)
	for path: String in numbers:
		var keys := path.split("/")
		var part := out
		for i in keys.size() - 1:
			if not part.get(keys[i]) is Dictionary:
				part[keys[i]] = {}
			part = part[keys[i]]
		part[keys[-1]] = numbers[path]
	return out


static func _dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value.duplicate() if value is Dictionary else {}


static func _numbers(from: Dictionary) -> Dictionary:
	var out := {}
	for path: Variant in from:
		if out.size() < MOST_TUNED and path is String and path.length() < 64 and from[path] is float and is_finite(from[path]):
			out[path] = from[path]
	return out

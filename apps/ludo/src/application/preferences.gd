class_name Preferences
extends RefCounted
## Player settings, saved through the KeyValueStore port. Switches are bools;
## `appearance` is "system", "day" or "night".

signal changed

const KEY := "preferences"
const APPEARANCES := ["system", "day", "night"]
const DEFAULTS := {
	"sound": true, "music": true, "haptics": true, "shake_to_roll": true, "fast_moves": false,
	"appearance": "day", "onboarded": false, "reduced_motion": false, "high_contrast": false,
	"room_public": true,
}

var _values := DEFAULTS.duplicate()
var _store: KeyValueStore


func _init(store: KeyValueStore) -> void:
	_store = store
	var saved := store.load_dict(KEY)
	for key: String in DEFAULTS:
		if typeof(saved.get(key)) == typeof(DEFAULTS[key]):
			_values[key] = saved[key]
	if not APPEARANCES.has(_values.appearance):
		_values.appearance = DEFAULTS.appearance


func get_flag(key: String) -> bool:
	return _values.get(key, false)


func set_flag(key: String, value: bool) -> void:
	assert(DEFAULTS.has(key) and DEFAULTS[key] is bool, "Unknown switch: %s" % key)
	_store_value(key, value)


func appearance() -> String:
	return _values.appearance


func set_appearance(value: String) -> void:
	assert(APPEARANCES.has(value), "Unknown appearance: %s" % value)
	_store_value("appearance", value)


func _store_value(key: String, value: Variant) -> void:
	if _values[key] == value:
		return
	_values[key] = value
	_store.save_dict(KEY, _values)
	changed.emit()

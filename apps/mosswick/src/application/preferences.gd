class_name Preferences
extends RefCounted
## Player settings (spec §11), saved on the device. Only the known keys are
## read, each with its type checked, so an edited save can't inject anything.

signal changed(key: String)

const KEY := "preferences"

## key -> default. The default's type is the only type accepted.
const DEFAULTS := {
	"board_theme": "Storybook Paper",
	"piece_set": "mosscap",
	"tap_places": false,
	"auto_mark": true,
	"show_conflicts": true,
	"region_patterns": false,
	"reduced_motion": false,
	"haptics": true,
	"sound": true,
	"music": true,
	"reminders": true,
	"onboarded": false,
	"guide_seen": false,
	"tutorial_done": false,
	"guide_k2_seen": false,
	## The panda outfit worn everywhere, or "" to dress for each district.
	"outfit": "",
	"stones_seen": false,
	"tutorial_gift": false,
	"zen_size": 7,
	"zen_band": 1,
}
## Whole-number settings stay in this range.
const MAX_NUMBER := 1000
const MAX_TEXT := 64

var _store: KeyValueStore
var _values := {}


func _init(store: KeyValueStore) -> void:
	_store = store
	var saved := store.load_dict(KEY)
	for key: String in DEFAULTS:
		var fallback: Variant = DEFAULTS[key]
		if fallback is bool:
			_values[key] = SafeRead.bool_of(saved, key, fallback)
		elif fallback is int:
			_values[key] = SafeRead.int_in(saved, key, fallback, 0, MAX_NUMBER)
		else:
			_values[key] = SafeRead.text(saved, key, fallback, MAX_TEXT)


func flag(key: String) -> bool:
	return bool(_values.get(key, false))


func text(key: String) -> String:
	return str(_values.get(key, ""))


func number(key: String) -> int:
	var value: Variant = _values.get(key, 0)
	return value if value is int else 0


## Changes a known setting; unknown keys and wrong types are ignored.
func set_value(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key) or typeof(value) != typeof(DEFAULTS[key]):
		push_warning("Ignored setting %s" % key)
		return
	if value is String and value.length() > MAX_TEXT:
		return
	if value is int and (value < 0 or value > MAX_NUMBER):
		return
	if _values[key] == value:
		return
	_values[key] = value
	_store.save_dict(KEY, _chosen())
	changed.emit(key)


## Only the settings that differ from their defaults are saved, so a better
## default (a new board theme) still reaches players who never chose.
func _chosen() -> Dictionary:
	var out := {}
	for name: String in _values:
		if _values[name] != DEFAULTS[name]:
			out[name] = _values[name]
	return out

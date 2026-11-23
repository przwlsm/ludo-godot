class_name FileStore
extends KeyValueStore
## Saves each key as a JSON file in the app's private storage (user://).
## Writes go to a temporary file first, so a crash mid-save never leaves a
## half-written profile behind.

## Keys become file names, so only short lowercase names are allowed: a key
## like "../x" must never reach outside the save folder.
const KEY_PATTERN := "^[a-z0-9_]{1,48}$"

static var _key_check: RegEx

var _folder: String


func _init(folder := "user://save") -> void:
	_folder = folder
	DirAccess.make_dir_recursive_absolute(_folder)


func load_dict(key: String) -> Dictionary:
	if not is_valid_key(key):
		push_error("Refused save key: %s" % key)
		return {}
	var path := _path(key)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func save_dict(key: String, value: Dictionary) -> void:
	if not is_valid_key(key):
		push_error("Refused save key: %s" % key)
		return
	var temp := _path(key) + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Could not save %s: %s" % [key, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(value))
	file.close()
	DirAccess.rename_absolute(temp, _path(key))


static func is_valid_key(key: String) -> bool:
	if _key_check == null:
		_key_check = RegEx.create_from_string(KEY_PATTERN)
	return _key_check.search(key) != null


func _path(key: String) -> String:
	return "%s/%s.json" % [_folder, key]

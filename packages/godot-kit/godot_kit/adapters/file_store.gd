class_name FileStore
extends KeyValueStore
## Saves each key as a JSON file in the app's private storage (user://).
## Writes go to a temporary file first, and the previous file is kept as a
## backup, so a crash or a power cut mid-save never loses a profile: a file
## that can't be read falls back to the finished temporary file, then the backup.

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
	for candidate in [path, path + ".tmp", path + ".bak"]:
		var parsed := _read(candidate)
		if parsed != null:
			if candidate != path:
				push_warning("Save %s was unreadable; recovered it from %s" % [key, candidate.get_extension()])
			return parsed
	return {}


## The dictionary in a file, or null when it is missing or not valid JSON.
static func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else null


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
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_error("Could not save %s: %s" % [key, error_string(write_error)])
		return
	var path := _path(key)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	var moved := DirAccess.rename_absolute(temp, path)
	if moved != OK:
		push_error("Could not save %s: %s" % [key, error_string(moved)])


static func is_valid_key(key: String) -> bool:
	if _key_check == null:
		_key_check = RegEx.create_from_string(KEY_PATTERN)
	return _key_check.search(key) != null


func _path(key: String) -> String:
	return "%s/%s.json" % [_folder, key]

class_name FileStore
extends KeyValueStore
## Saves each key as a JSON file in the app's private storage (user://).
## Writes go to a temporary file first, so a crash mid-save never leaves a
## half-written profile behind.

var _folder: String


func _init(folder := "user://save") -> void:
	_folder = folder
	DirAccess.make_dir_recursive_absolute(_folder)


func load_dict(key: String) -> Dictionary:
	var path := _path(key)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func save_dict(key: String, value: Dictionary) -> void:
	var temp := _path(key) + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Could not save %s: %s" % [key, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(value))
	file.close()
	DirAccess.rename_absolute(temp, _path(key))


func _path(key: String) -> String:
	return "%s/%s.json" % [_folder, key]

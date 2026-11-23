class_name Catalog
## Reads every *.json in a data folder and keeps the entries a parser accepts.
## Files are size-capped and parsed as plain JSON (no objects are ever built
## from them), so a bad or oversized file is skipped, not trusted.

const MAX_BYTES := 64 * 1024


## `parse` turns a Dictionary into an entry or null.
static func load_folder(dir: String, parse: Callable) -> Array:
	var entries := []
	if not DirAccess.dir_exists_absolute(dir):
		return entries
	var files := Array(DirAccess.get_files_at(dir))
	files.sort()
	for file: String in files:
		if not file.ends_with(".json"):
			continue
		var path := "%s/%s" % [dir, file]
		var handle := FileAccess.open(path, FileAccess.READ)
		if handle == null or handle.get_length() > MAX_BYTES:
			push_warning("Skipped %s" % path)
			continue
		var parsed: Variant = JSON.parse_string(handle.get_as_text())
		var entry: Variant = parse.call(parsed) if parsed is Dictionary else null
		if entry == null:
			push_warning("Skipped %s: not valid" % path)
		else:
			entries.append(entry)
	return entries


## One JSON object file, or {} when it is missing, too big or not an object.
static func read_json(path: String) -> Dictionary:
	var handle := FileAccess.open(path, FileAccess.READ)
	if handle == null or handle.get_length() > MAX_BYTES:
		return {}
	var parsed: Variant = JSON.parse_string(handle.get_as_text())
	return parsed if parsed is Dictionary else {}

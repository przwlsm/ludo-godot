extends TestSuite
## The layer rules from AGENTS.md, checked on the source itself so a shortcut
## fails the build instead of slipping in. Class names are read from each
## layer's files, so new classes are covered without touching this test.
## Comments and string literals are ignored.

const SRC := "res://src"
## Shared widgets that any game could use: no App, no game rules.
const KIT_FOLDERS := ["presentation/kit", "presentation/widgets", "presentation/theme", "presentation/draw"]
## Concrete adapters from the shared kit; only the composition root picks them.
const KIT_ADAPTERS := ["FileStore", "MemoryStore", "SecureRandom", "SequenceRandom", "SystemClock", "FixedClock", "SeededRandom", "SupabaseClient", "SupabaseSession"]


func test_domain_is_pure() -> void:
	for path in _scripts("domain"):
		var code := _code(path)
		_forbid(path, code, ["extends (Node|Control|Resource)", "FileAccess", "DirAccess", "\\brandi\\(", "\\brandf", "RandomNumberGenerator", "\\bTime\\.", "\\bOS\\.", "\\bApp\\."])
		_forbid_names(path, code, _class_names("application") + _class_names("infrastructure") + _class_names("presentation"))


func test_application_uses_only_ports() -> void:
	for path in _scripts("application"):
		var code := _code(path)
		_forbid(path, code, ["FileAccess", "\\bApp\\."])
		_forbid_names(path, code, _class_names("infrastructure") + _class_names("presentation") + KIT_ADAPTERS)


func test_presentation_never_picks_adapters() -> void:
	for path in _scripts("presentation"):
		_forbid_names(path, _code(path), _class_names("infrastructure") + KIT_ADAPTERS)


func test_kit_knows_no_app_and_no_rules() -> void:
	var names := _class_names("domain") + _class_names("application") + _class_names("presentation/components")
	for folder in KIT_FOLDERS:
		for path in _scripts(folder):
			var code := _code(path)
			_forbid(path, code, ["\\bApp\\."])
			_forbid_names(path, code, names)


## The router's back() calls the screen's go_back(); a screen calling it back
## from there recurses until the app crashes. Screens name where Back goes.
func test_screens_never_call_router_back() -> void:
	for path in _scripts("presentation/screens") + _scripts("presentation/components"):
		_forbid(path, _code(path), ["router\\.back\\(\\)"])


# ---------- helpers ----------

func _forbid(path: String, code: String, patterns: Array) -> void:
	for pattern: String in patterns:
		var regex := RegEx.create_from_string(pattern)
		var hit := regex.search(code)
		if hit != null:
			failures.append("%s uses %s" % [path.trim_prefix(SRC + "/"), hit.get_string()])


func _forbid_names(path: String, code: String, names: Array) -> void:
	_forbid(path, code, names.map(func(n: String) -> String: return "\\b%s\\b" % n))


## class_name of every script under a folder of src/.
func _class_names(folder: String) -> Array:
	var names := []
	var regex := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	for path in _scripts(folder):
		var hit := regex.search(FileAccess.get_file_as_string(path))
		if hit != null:
			names.append(hit.get_string(1))
	return names


## Source without comments and string contents.
func _code(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	text = RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"").sub(text, "\"\"", true)
	return RegEx.create_from_string("#[^\\n]*").sub(text, "", true)


func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	_walk("%s/%s" % [SRC, folder], found)
	return found


func _walk(dir: String, found: Array[String]) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append("%s/%s" % [dir, file])
	for sub in DirAccess.get_directories_at(dir):
		_walk("%s/%s" % [dir, sub], found)

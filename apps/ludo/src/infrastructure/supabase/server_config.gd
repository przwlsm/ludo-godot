class_name ServerConfig
## Reads which server the game talks to from res://supabase.cfg (gitignored;
## see supabase.example.cfg): [app] environment names a section ("testing",
## "sandbox", ...) holding that project's url and anon key. No file, an empty
## url or environment="offline" means no server: the game plays offline.

const PATH := "res://supabase.cfg"
const OFFLINE := "offline"


## {environment, url, anon_key} for the active server, or {} for none.
static func load_active(path := PATH) -> Dictionary:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return {}
	return pick(file)


## The active section of an already loaded config (split out for tests).
static func pick(file: ConfigFile) -> Dictionary:
	var environment: String = str(file.get_value("app", "environment", OFFLINE))
	if environment == OFFLINE or not file.has_section(environment):
		return {}
	var url: String = str(file.get_value(environment, "url", "")).strip_edges().trim_suffix("/")
	var key: String = str(file.get_value(environment, "anon_key", "")).strip_edges()
	if not url.begins_with("https://") or key == "":
		return {}
	return {"environment": environment, "url": url, "anon_key": key}

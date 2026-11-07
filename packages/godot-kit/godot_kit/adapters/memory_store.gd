class_name MemoryStore
extends KeyValueStore
## Keeps saved dictionaries in memory. For tests.

var saved := {}


func load_dict(key: String) -> Dictionary:
	return saved.get(key, {}).duplicate(true)


func save_dict(key: String, value: Dictionary) -> void:
	saved[key] = value.duplicate(true)

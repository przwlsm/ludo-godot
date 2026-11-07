class_name KeyValueStore
extends RefCounted
## Port: saves and loads small dictionaries by key. Production writes files on
## the phone; tests keep them in memory.


## The saved dictionary for `key`, or {} when nothing was saved.
func load_dict(_key: String) -> Dictionary:
	assert(false, "KeyValueStore.load_dict must be overridden")
	return {}


func save_dict(_key: String, _value: Dictionary) -> void:
	assert(false, "KeyValueStore.save_dict must be overridden")

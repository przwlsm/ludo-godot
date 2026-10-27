class_name LocalFriendDirectory
extends FriendDirectory
## Friends kept on this phone through the KeyValueStore, until online play
## arrives. A new install starts with a few sample friends and requests so the
## screens show what they will look like; requests the player sends wait in
## "Sent".

const KEY := "friends"
const SAMPLE_FRIENDS := [
	{"id": "neha", "name": "Neha K.", "status": ONLINE},
	{"id": "jade", "name": "Jade D.", "status": IN_GAME},
	{"id": "sam", "name": "Sam Lee", "status": AWAY},
	{"id": "riya", "name": "Riya M.", "status": OFFLINE},
	{"id": "aman", "name": "Aman K.", "status": ONLINE},
	{"id": "kabir", "name": "Kabir S.", "status": OFFLINE},
	{"id": "tara", "name": "Tara P.", "status": AWAY},
	{"id": "dev", "name": "Dev R.", "status": ONLINE},
]
const SAMPLE_REQUESTS := [
	{"id": "ishaan", "name": "Ishaan V.", "status": ONLINE},
	{"id": "mira", "name": "Mira J.", "status": OFFLINE},
]

var _store: KeyValueStore
var _data := {}


func _init(store: KeyValueStore) -> void:
	_store = store
	_data = store.load_dict(KEY)
	if _data.is_empty():
		_data = {"friends": SAMPLE_FRIENDS.duplicate(true), "requests": SAMPLE_REQUESTS.duplicate(true), "sent": []}
		_save()


func friends() -> Array:
	return _list("friends")


func requests() -> Array:
	return _list("requests")


func sent() -> Array:
	return _list("sent")


func send_request(name_or_id: String) -> bool:
	var name := name_or_id.strip_edges()
	if name == "":
		return false
	var id := name.to_lower().replace(" ", "-")
	for key in ["friends", "requests", "sent"]:
		for friend: Dictionary in _list(key):
			if friend.id == id:
				return false
	_data.sent.append({"id": id, "name": name, "status": OFFLINE})
	_save()
	return true


func accept(id: String) -> void:
	var friend := _take("requests", id)
	if not friend.is_empty():
		_data.friends.push_front(friend)
		_save()


func decline(id: String) -> void:
	if not _take("requests", id).is_empty():
		_save()


func live_challenge() -> Dictionary:
	for friend: Dictionary in friends():
		if friend.status == ONLINE:
			return {"from": friend, "mode": "Classic", "players": 4}
	return {}


func _list(key: String) -> Array:
	var list: Variant = _data.get(key, [])
	return list if list is Array else []


func _take(key: String, id: String) -> Dictionary:
	var list := _list(key)
	for i in list.size():
		if list[i].id == id:
			var friend: Dictionary = list[i]
			list.remove_at(i)
			return friend
	return {}


func _save() -> void:
	_store.save_dict(KEY, _data)
	changed.emit()

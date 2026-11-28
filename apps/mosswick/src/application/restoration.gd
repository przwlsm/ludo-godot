class_name Restoration
extends RefCounted
## The village meta (spec §5.1): buildings are restored in order with acorns,
## then each can wear one of its style variants, bought once with acorns.
## Saved on the device; the save is read against the building list, so an
## edited save can't restore or own anything that doesn't exist.

signal changed

const KEY := "restoration"

var buildings: Array[Building] = []
var _store: KeyValueStore
var _wallet: Wallet
var _restored := {}  # id -> true
var _owned := {}  # id -> {style id: true}
var _chosen := {}  # id -> style id


func _init(store: KeyValueStore, wallet: Wallet, p_buildings: Array[Building]) -> void:
	_store = store
	_wallet = wallet
	buildings = p_buildings
	var saved := store.load_dict(KEY)
	var restored: Variant = saved.get("restored")
	var owned: Variant = saved.get("owned")
	var chosen: Variant = saved.get("chosen")
	for building in buildings:
		if restored is Array and restored.has(building.id):
			_restored[building.id] = true
		var styles := {building.default_style(): true}
		if owned is Dictionary and owned.get(building.id) is Array:
			for style_id: Variant in owned[building.id]:
				if style_id is String and building.style_index(style_id) >= 0:
					styles[style_id] = true
		_owned[building.id] = styles
		var pick: Variant = chosen.get(building.id) if chosen is Dictionary else null
		_chosen[building.id] = pick if pick is String and styles.has(pick) else building.default_style()


func find(id: String) -> Building:
	for building in buildings:
		if building.id == id:
			return building
	return null


func is_restored(id: String) -> bool:
	return _restored.has(id)


func restored_count() -> int:
	return _restored.size()


## The first building not yet restored (they open in order), or null when all are.
func next_building() -> Building:
	for building in buildings:
		if not is_restored(building.id):
			return building
	return null


## The next building to save up for: {"name", "cost", "have"} (acorns), or
## {} when every building is restored.
func goal() -> Dictionary:
	var next := next_building()
	if next == null:
		return {}
	return {"name": next.name, "cost": next.cost, "have": _wallet.acorns}


func can_restore(id: String) -> bool:
	var next := next_building()
	return next != null and next.id == id and _wallet.acorns >= next.cost


## Restores the next building if `id` is it and the acorns are there.
func restore(id: String) -> bool:
	if not can_restore(id):
		return false
	var building := find(id)
	if not _wallet.spend_acorns(building.cost):
		return false
	_restored[id] = true
	_save()
	return true


## True when a restored building opens this district.
func opens_district(district_id: String) -> bool:
	for building in buildings:
		if building.opens == district_id and is_restored(building.id):
			return true
	return false


## The building whose restoration opens this district, or null.
func opener_of(district_id: String) -> Building:
	for building in buildings:
		if building.opens == district_id:
			return building
	return null


func owns_style(id: String, style_id: String) -> bool:
	return _owned.get(id, {}).has(style_id)


func chosen_style(id: String) -> String:
	return _chosen.get(id, "")


## Wears a style; buys it first if needed. Only on restored buildings.
func choose_style(id: String, style_id: String) -> bool:
	var building := find(id)
	if building == null or not is_restored(id):
		return false
	var index := building.style_index(style_id)
	if index < 0:
		return false
	if not owns_style(id, style_id):
		if not _wallet.spend_acorns(building.styles[index][2]):
			return false
		_owned[id][style_id] = true
	_chosen[id] = style_id
	_save()
	return true


func _save() -> void:
	var owned := {}
	for id: String in _owned:
		owned[id] = _owned[id].keys()
	_store.save_dict(KEY, {"restored": _restored.keys(), "owned": owned, "chosen": _chosen.duplicate()})
	changed.emit()

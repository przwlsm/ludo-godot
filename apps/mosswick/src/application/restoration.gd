class_name Restoration
extends RefCounted
## The village meta (spec §5.1): "every puzzle clears the moss". Each
## building is one chapter of Village puzzles (PUZZLES_EACH, in order: the
## first building is levels 1-10). Every puzzle solved in its chapter clears
## some of its moss; the last one restores it, with its gift and perk. Then
## each restored building can wear a style, bought once with acorns. Saved on
## the device; the save is read against the building list, so an edited save
## can't restore or own anything that doesn't exist.

signal changed
## A building was restored by finishing its chapter (for the celebration).
signal restored_now(building: Building)

const KEY := "restoration"
## Puzzles in each building's chapter.
const PUZZLES_EACH := 10

var buildings: Array[Building] = []
## Paid once when every building is restored: {"acorns", "lamps", "title"}.
var complete_gift := {"acorns": 0, "lamps": 0, "title": ""}
## How many puzzles of a building's chapter are solved: Callable(index) -> int
## (set by the composition root from the Village progress).
var solved_in := Callable()

var _store: KeyValueStore
var _wallet: Wallet
var _restored := {}  # id -> true
var _gifted := {}  # id -> true: its restore gift is paid
var _complete_paid := false
var _owned := {}  # id -> {style id: true}
var _chosen := {}  # id -> style id


func _init(store: KeyValueStore, wallet: Wallet, p_buildings: Array[Building], complete := {}) -> void:
	_store = store
	_wallet = wallet
	buildings = p_buildings
	complete_gift = {"acorns": SafeRead.int_in(complete, "acorns", 0, 0, Building.MAX_GIFT * 10), "lamps": SafeRead.int_in(complete, "lamps", 0, 0, Building.MAX_GIFT), "title": SafeRead.text(complete, "title", "", 32)}
	var saved := store.load_dict(KEY)
	var restored: Variant = saved.get("restored")
	var owned: Variant = saved.get("owned")
	var chosen: Variant = saved.get("chosen")
	var gifted: Variant = saved.get("gifted")
	_complete_paid = SafeRead.bool_of(saved, "complete_paid", false)
	for building in buildings:
		if restored is Array and restored.has(building.id):
			_restored[building.id] = true
			if gifted is Array and gifted.has(building.id):
				_gifted[building.id] = true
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


func index_of(id: String) -> int:
	for i in buildings.size():
		if buildings[i].id == id:
			return i
	return -1


func is_restored(id: String) -> bool:
	return _restored.has(id)


func restored_count() -> int:
	return _restored.size()


func is_complete() -> bool:
	return not buildings.is_empty() and restored_count() == buildings.size()


## The first building not yet restored (they open in order), or null when all are.
func next_building() -> Building:
	for building in buildings:
		if not is_restored(building.id):
			return building
	return null


## The building being restored now: {"id", "name", "solved", "needed",
## "first_level"} (its chapter's first level, 0-based), or {} when all are.
func goal() -> Dictionary:
	var next := next_building()
	if next == null:
		return {}
	return {"id": next.id, "name": next.name, "solved": solved_of(next.id), "needed": PUZZLES_EACH, "first_level": first_level(next.id)}


## Puzzles solved in this building's chapter (0..PUZZLES_EACH).
func solved_of(id: String) -> int:
	var index := index_of(id)
	if index < 0:
		return 0
	if is_restored(id):
		return PUZZLES_EACH
	return clampi(int(solved_in.call(index)) if solved_in.is_valid() else 0, 0, PUZZLES_EACH)


## How much moss is left on a building: 1 (all) .. 0 (restored).
func moss_of(id: String) -> float:
	return 1.0 - float(solved_of(id)) / PUZZLES_EACH


## The first Village level (0-based) of this building's chapter, or -1.
func first_level(id: String) -> int:
	var index := index_of(id)
	return index * PUZZLES_EACH if index >= 0 else -1


## Restores, in order, every building whose chapter is all solved, paying its
## gift (and the whole village's, at the end). Returns the ones restored now.
## Safe to call after every solve: a building is restored once.
func sync() -> Array[Building]:
	var fresh: Array[Building] = []
	for i in buildings.size():
		var building := buildings[i]
		if is_restored(building.id):
			continue
		if not solved_in.is_valid() or int(solved_in.call(i)) < PUZZLES_EACH:
			break  # in order: the next one waits for this one
		_restored[building.id] = true
		fresh.append(building)
	if fresh.is_empty():
		return fresh
	pay_gifts()
	_save()
	for building in fresh:
		restored_now.emit(building)
	return fresh


## Pays each restored building's one-time gift not paid yet (also for
## buildings restored before gifts existed), and the gift for restoring them
## all, once. Returns {"lamps": n, "acorns": n} paid now.
func pay_gifts() -> Dictionary:
	var paid := {"lamps": 0, "acorns": 0}
	for building in buildings:
		if is_restored(building.id) and not _gifted.has(building.id):
			_gifted[building.id] = true
			paid.lamps += building.gift_lamps
			paid.acorns += building.gift_acorns
	if is_complete() and not _complete_paid:
		_complete_paid = true
		paid.lamps += complete_gift.lamps
		paid.acorns += complete_gift.acorns
	if paid.lamps > 0:
		_wallet.earn_lamps(paid.lamps)
	if paid.acorns > 0:
		_wallet.earn_acorns(paid.acorns)
	if paid.lamps > 0 or paid.acorns > 0:
		_save()
	return paid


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
	_store.save_dict(KEY, {"restored": _restored.keys(), "owned": owned, "chosen": _chosen.duplicate(), "gifted": _gifted.keys(), "complete_paid": _complete_paid})
	changed.emit()

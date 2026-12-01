class_name VillagePerks
extends RefCounted
## What the restored village does for the player: each restored building's
## perk (Building.PERKS), added up. Restoring is the only way in, so the
## perks follow the restoration save. No perk gives hint lamps: those come
## from ads, purchases, finishing an area and the Weekend Garden.

var _restoration: Restoration


func _init(restoration: Restoration, _store: KeyValueStore = null) -> void:
	_restoration = restoration


## The size of a perk: the sum over restored buildings (0 when none).
func amount(kind: String) -> int:
	var total := 0
	for building in _restoration.buildings:
		if building.perk == kind and _restoration.is_restored(building.id):
			total += building.perk_amount
	return total


func has(kind: String) -> bool:
	return amount(kind) > 0


## The restored buildings with a perk, in village order.
func earned() -> Array[Building]:
	var out: Array[Building] = []
	for building in _restoration.buildings:
		if building.perk != "" and _restoration.is_restored(building.id):
			out.append(building)
	return out


## The village's title once every building is restored ("" before).
func title() -> String:
	return _restoration.complete_gift.title if _restoration.is_complete() else ""

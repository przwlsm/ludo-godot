class_name Outfits
extends RefCounted
## The panda outfits, named for players. An outfit is a piece set accessory,
## keyed like the districts that wear them by default.

const NAMES := {
	"village": "Cosy Scarf",
	"observatory": "Starry Nightcap",
	"lantern_garden": "Festival Lantern",
	"woods": "Leaf Crown",
	"dragon_roost": "Eggshell Hat",
}
const ORDER := ["village", "observatory", "lantern_garden", "woods", "dragon_roost"]


static func name_of(outfit: String) -> String:
	return NAMES.get(outfit, outfit.capitalize())

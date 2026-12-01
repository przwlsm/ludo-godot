class_name Building
extends RefCounted
## One village building (spec §5.1): restored by solving its chapter of
## Village puzzles (Restoration), its three style variants for the
## decoration slot (the first is free, the others cost acorns), its gift and
## perk, and the district its restoration opens, if any. Read from data, so
## every value is checked and capped.

const MAX_COST := 100_000
const MAX_STYLES := 3

var id := ""
var name := ""
var plot := ""
var story := ""
var opens := ""
## [[style id, style name, acorn cost], ...]; the first costs nothing.
var styles: Array = []
## Paid once, the day it is restored.
var gift_lamps := 0
var gift_acorns := 0
## What it does for the player for good once restored: an id from PERKS, its
## size (a count, or a percent for "acorn_bonus"), a name and a line about it.
var perk := ""
var perk_amount := 0
var perk_title := ""
var perk_text := ""

## Perks the game knows. An unknown id in the data does nothing.
const PERKS := ["daily_acorns", "acorn_bonus", "weekly_freeze", "daily_double", "star_bonus", "perfect_bonus"]
const MAX_GIFT := 1000
const MAX_PERK := 100


## Null when the entry is unusable.
static func from_dict(data: Dictionary) -> Building:
	var building := Building.new()
	building.id = SafeRead.text(data, "id", "", 32)
	building.name = SafeRead.text(data, "name", "", 40)
	building.plot = SafeRead.text(data, "plot", "", 40)
	building.story = SafeRead.text(data, "story", "", 200)
	building.opens = SafeRead.text(data, "opens", "", 32)
	if not building.id.is_valid_identifier() or building.name == "":
		return null
	if building.opens != "" and not building.opens.is_valid_identifier():
		building.opens = ""
	var raw: Variant = data.get("styles")
	if raw is Array:
		for entry: Variant in raw:
			if building.styles.size() >= MAX_STYLES or not entry is Dictionary:
				continue
			var style_id := SafeRead.text(entry, "id", "", 32)
			var style_name := SafeRead.text(entry, "name", "", 32)
			var style_cost := 0 if building.styles.is_empty() else SafeRead.int_in(entry, "cost", -1, 0, MAX_COST)
			if style_id.is_valid_identifier() and style_name != "" and style_cost >= 0 and building.style_index(style_id) < 0:
				building.styles.append([style_id, style_name, style_cost])
	if building.styles.is_empty():
		building.styles.append(["plain", "Plain", 0])
	var gift: Variant = data.get("gift")
	if gift is Dictionary:
		building.gift_lamps = SafeRead.int_in(gift, "lamps", 0, 0, MAX_GIFT)
		building.gift_acorns = SafeRead.int_in(gift, "acorns", 0, 0, MAX_GIFT * 10)
	var perk: Variant = data.get("perk")
	if perk is Dictionary:
		building.perk = SafeRead.one_of(perk, "id", PERKS, "")
		building.perk_amount = SafeRead.int_in(perk, "amount", 0, 0, MAX_PERK) if building.perk != "" else 0
		building.perk_title = SafeRead.text(perk, "title", "", 32)
		building.perk_text = SafeRead.text(perk, "text", "", 80)
		if building.perk_amount == 0:
			building.perk = ""
	return building


static func list_from(data: Dictionary, max_count := 32) -> Array[Building]:
	var out: Array[Building] = []
	var seen := {}
	var entries: Variant = data.get("buildings")
	if not entries is Array:
		return out
	for entry: Variant in entries:
		if out.size() >= max_count:
			break
		var building := from_dict(entry) if entry is Dictionary else null
		if building != null and not seen.has(building.id):
			seen[building.id] = true
			out.append(building)
	return out


func style_index(style_id: String) -> int:
	for i in styles.size():
		if styles[i][0] == style_id:
			return i
	return -1


func default_style() -> String:
	return styles[0][0]

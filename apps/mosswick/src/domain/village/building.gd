class_name Building
extends RefCounted
## One village building that acorns restore (spec §5.1): its cost, the three
## style variants for its decoration slot (the first is free), and the
## district its restoration opens, if any. Read from data, so every value is
## checked and capped.

const MAX_COST := 100_000
const MAX_STYLES := 3

var id := ""
var name := ""
var plot := ""
var story := ""
var cost := 0
var opens := ""
## [[style id, style name, acorn cost], ...]; the first costs nothing.
var styles: Array = []


## Null when the entry is unusable.
static func from_dict(data: Dictionary) -> Building:
	var building := Building.new()
	building.id = SafeRead.text(data, "id", "", 32)
	building.name = SafeRead.text(data, "name", "", 40)
	building.plot = SafeRead.text(data, "plot", "", 40)
	building.story = SafeRead.text(data, "story", "", 200)
	building.cost = SafeRead.int_in(data, "cost", -1, 0, MAX_COST)
	building.opens = SafeRead.text(data, "opens", "", 32)
	if not building.id.is_valid_identifier() or building.name == "" or building.cost < 0:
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

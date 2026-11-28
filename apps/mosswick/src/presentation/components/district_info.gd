class_name DistrictInfo
extends RefCounted
## How a district looks on the Village screen: its name, a line about it and
## its painting, read from data/districts.json. `pool` names the puzzle pool
## it plays; an empty pool means the district isn't open yet. `twist` is its
## special rule ("stones": stepping stones no piece can sit on), or "".

const TWISTS := ["stones"]

const ART_FOLDER := "res://assets/"
const MAX_DISTRICTS := 16

var id := ""
var name := ""
var tagline := ""
var art := ""
var pool := ""
var twist := ""


## Null when the entry is unusable. Art must be a .png inside assets/.
static func from_dict(data: Dictionary) -> DistrictInfo:
	var info := DistrictInfo.new()
	info.id = SafeRead.text(data, "id", "", 32)
	info.name = SafeRead.text(data, "name", "", 40)
	info.tagline = SafeRead.text(data, "tagline", "", 80)
	info.pool = SafeRead.text(data, "pool", "", 32)
	info.twist = SafeRead.one_of(data, "twist", TWISTS, "")
	var path := SafeRead.text(data, "art", "", 128)
	if path.begins_with(ART_FOLDER) and path.ends_with(".png") and not path.contains(".."):
		info.art = path
	if not info.id.is_valid_identifier() or info.name == "":
		return null
	if info.pool != "" and not info.pool.is_valid_identifier():
		info.pool = ""
	return info


## Every usable district in a {"districts": [...]} file, in file order.
static func list_from(data: Dictionary) -> Array[DistrictInfo]:
	var out: Array[DistrictInfo] = []
	var entries: Variant = data.get("districts")
	if not entries is Array:
		return out
	for entry: Variant in entries:
		if out.size() >= MAX_DISTRICTS:
			break
		var info := from_dict(entry) if entry is Dictionary else null
		if info != null:
			out.append(info)
	return out

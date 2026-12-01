class_name DistrictInfo
extends RefCounted
## How a district looks on the Village screen: its name, a line about it and
## its painting, read from data/districts.json. `pool` names the puzzle pool
## it plays; an empty pool means the district isn't open yet. `twist` is its
## special rule ("stones": stepping stones no piece can sit on), or "".
## Its level map uses `sky_top`/`sky_bottom` behind the trail, `focus` (where
## the painting's subject sits, 0 top to 1 bottom), the `summit` name of each
## chapter's last level, and per-chapter names and story lines.

const TWISTS := ["stones"]
## How its level map looks: "sky" (painting melting into a night sky, Figma
## Observatory Hill) or "road" (a road over the painting, Figma Lantern Garden).
const MAP_STYLES := ["sky", "road"]

const ART_FOLDER := "res://assets/"
const MAX_DISTRICTS := 16
const MAX_CHAPTERS := 40

var id := ""
var name := ""
var tagline := ""
var art := ""
var pool := ""
var twist := ""
var summit := ""
var map_style := "sky"
var sky_top := Color("#2E2B5C")
var sky_bottom := Color("#EED6CC")
var focus := 0.5
var chapter_names: Array[String] = []
var chapter_lines: Array[String] = []


## Null when the entry is unusable. Art must be a .png inside assets/.
static func from_dict(data: Dictionary) -> DistrictInfo:
	var info := DistrictInfo.new()
	info.id = SafeRead.text(data, "id", "", 32)
	info.name = SafeRead.text(data, "name", "", 40)
	info.tagline = SafeRead.text(data, "tagline", "", 80)
	info.pool = SafeRead.text(data, "pool", "", 32)
	info.twist = SafeRead.one_of(data, "twist", TWISTS, "")
	info.summit = SafeRead.text(data, "summit", "", 32)
	info.map_style = SafeRead.one_of(data, "map", MAP_STYLES, "sky")
	info.sky_top = SafeRead.color(data, "sky_top", info.sky_top)
	info.sky_bottom = SafeRead.color(data, "sky_bottom", info.sky_bottom)
	info.focus = SafeRead.float_in(data, "focus", 0.5, 0.0, 1.0)
	info.chapter_names = _texts(data.get("chapters"), 32)
	info.chapter_lines = _texts(data.get("lines"), 160)
	var path := SafeRead.text(data, "art", "", 128)
	if path.begins_with(ART_FOLDER) and path.ends_with(".png") and not path.contains(".."):
		info.art = path
	if not info.id.is_valid_identifier() or info.name == "":
		return null
	if info.pool != "" and not info.pool.is_valid_identifier():
		info.pool = ""
	return info


## A chapter's name ("The Little Bear"), or "" when it has none.
func chapter_name(chapter: int) -> String:
	return chapter_names[chapter] if chapter >= 0 and chapter < chapter_names.size() else ""


## A line from the chapter's story; the lines repeat for later chapters.
func chapter_line(chapter: int) -> String:
	if chapter_lines.is_empty() or chapter < 0:
		return tagline
	var line := chapter_lines[chapter % chapter_lines.size()]
	return line if line != "" else tagline


## Short texts from an untrusted list, at most MAX_CHAPTERS of them; anything
## not a string of at most `max_length` reads as "".
static func _texts(value: Variant, max_length: int) -> Array[String]:
	var out: Array[String] = []
	if not value is Array:
		return out
	for entry: Variant in value:
		if out.size() >= MAX_CHAPTERS:
			break
		# A bad entry becomes "" so later chapters keep their places.
		out.append(entry if entry is String and entry.length() <= max_length else "")
	return out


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

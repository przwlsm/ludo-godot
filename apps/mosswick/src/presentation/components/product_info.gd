class_name ProductInfo
extends RefCounted
## One Market product from data/store.json: what the shelf shows. Prices here
## are only labels for the shelf; the real price always comes from the store.

const SECTIONS := ["featured", "themes", "lamps", "decor"]
const MAX_PRODUCTS := 24

var id := ""
var section := ""
var title := ""
var detail := ""
var price := ""
var badge := ""
## Not built yet (what it grants doesn't exist in the game): shown only in
## debug builds, so a release never sells something that does nothing.
var soon := false


static func from_dict(data: Dictionary) -> ProductInfo:
	var info := ProductInfo.new()
	info.id = SafeRead.text(data, "id", "", 40)
	info.section = SafeRead.one_of(data, "section", SECTIONS, "")
	info.title = SafeRead.text(data, "title", "", 40)
	info.detail = SafeRead.text(data, "detail", "", 120)
	info.price = SafeRead.text(data, "price", "", 12)
	info.badge = SafeRead.text(data, "badge", "", 16)
	info.soon = SafeRead.bool_of(data, "soon", false)
	if not info.id.is_valid_identifier() or info.section == "" or info.title == "":
		return null
	return info


static func list_from(data: Dictionary) -> Array[ProductInfo]:
	var out: Array[ProductInfo] = []
	var entries: Variant = data.get("products")
	if not entries is Array:
		return out
	for entry: Variant in entries:
		if out.size() >= MAX_PRODUCTS:
			break
		var info := from_dict(entry) if entry is Dictionary else null
		if info != null:
			out.append(info)
	return out

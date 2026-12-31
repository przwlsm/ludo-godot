class_name GameContent
extends RefCounted
## The content the game ships, read from res://data: board themes, piece
## families, districts, Market products and tutorial lessons. Read only, and
## empty until load_all(). What the player owns or chose is App's to say.

var board_themes: Array = []
var piece_sets: Array = []
var districts: Array[DistrictInfo] = []
var products: Array[ProductInfo] = []
var lessons: Array[Lesson] = []


func load_all() -> void:
	board_themes = Catalog.load_folder("res://data/board_themes", BoardTheme.from_dict)
	# The default theme leads the Settings picker; the rest stay alphabetical.
	board_themes.sort_custom(func(a: BoardTheme, b: BoardTheme) -> bool:
		return a.name == Preferences.DEFAULTS["board_theme"] and b.name != a.name)
	piece_sets = Catalog.load_folder("res://data/piece_sets", PieceSet.from_dict)
	districts = DistrictInfo.list_from(Catalog.read_json("res://data/districts.json"))
	products = ProductInfo.list_from(Catalog.read_json("res://data/store.json"))
	lessons = Lesson.list_from(Catalog.read_json("res://data/tutorial.json"))


## The theme called `wanted` if `can_use(theme)` allows it, else the default,
## else the first that loaded, else the built-in one.
func board_theme(wanted: String, can_use: Callable) -> BoardTheme:
	for theme: BoardTheme in board_themes:
		if theme.name == wanted and can_use.call(theme):
			return theme
	for theme: BoardTheme in board_themes:
		if theme.name == Preferences.DEFAULTS["board_theme"]:
			return theme
	return board_themes[0] if not board_themes.is_empty() else BoardTheme.fallback()


## The themes on the shelf, in order: [{"theme": BoardTheme, "product":
## ProductInfo or null}]. A free theme has no product; a theme naming a
## purchase the store doesn't list can't be bought, so it isn't on the shelf.
func theme_shelf() -> Array:
	var items := {}
	for info in products:
		if info.section == "themes":
			items[info.id] = info
	var shelf := []
	for theme: BoardTheme in board_themes:
		var product: ProductInfo = items.get(theme.product)
		if theme.product == "" or product != null:
			shelf.append({"theme": theme, "product": product})
	return shelf


## The piece family with this id, else the first. Null only if none loaded.
func piece_set(wanted: String) -> PieceSet:
	for pieces: PieceSet in piece_sets:
		if pieces.id == wanted:
			return pieces
	return piece_sets[0] if not piece_sets.is_empty() else null


## The shelf price of a product ("" when the catalogue doesn't list it).
func price_of(product_id: String) -> String:
	for info in products:
		if info.id == product_id:
			return info.price
	return ""


## The district that plays a pool, or null.
func district_of_pool(pool: String) -> DistrictInfo:
	for info in districts:
		if info.pool == pool:
			return info
	return null


func find_district(id: String) -> DistrictInfo:
	for info in districts:
		if info.id == id:
			return info
	return null

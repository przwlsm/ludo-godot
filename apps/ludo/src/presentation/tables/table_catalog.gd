class_name TableCatalog
## Every table theme in one list, whatever draws it: painted tables
## (PaintedThemes, a picture with the track laid over it) and 3D dioramas
## (Themes3D). The store, its preview and the match ask here, so a new kind of
## table never changes them.


## The table themes in store order: painted first, then the 3D worlds.
static func order() -> Array:
	return PaintedThemes.ORDER + Themes3D.ORDER


## A table's store name and story.
static func info(id: String) -> Dictionary:
	var t: Dictionary = PaintedThemes.get_theme(id) if PaintedThemes.has_theme(id) else Themes3D.get_theme(id)
	return {"name": t.name, "blurb": t.blurb}


## The board that fills the screen for `id` (a painted picture or a 3D
## diorama), or null when the table plays on the flat board. Big tables (more
## than four seats) always use the flat round board.
static func create_board(id: String, players := 4) -> BoardSurface:
	if players > 4:
		return null
	if PaintedThemes.has_theme(id):
		var painted := PaintedBoardView.new()
		painted.theme_id = id
		return painted
	if Themes3D.has_theme(id):
		var diorama := Board3DView.new()
		diorama.theme_id = id
		return diorama
	return null


## What the store preview says the table has.
static func features(id: String) -> String:
	if PaintedThemes.has_theme(id):
		return PaintedThemes.get_theme(id).get("features", "Hand-painted board · glossy pawns · glowing turns")
	return "3D board · themed world · seat landmarks · animated effects"

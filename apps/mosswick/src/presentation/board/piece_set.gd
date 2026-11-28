class_name PieceSet
extends RefCounted
## A family of puzzle pieces drawn from layered pictures (data/piece_sets/*.json):
## an optional tail that wags, a body, one face per mood and one accessory per
## district. Red pandas today; another family (Mosslings, ...) is a new JSON
## file and a picture folder, with no code change.
##
## The JSON is data, so every path is checked: pictures must sit directly in a
## folder under res://assets/pieces/ and have a plain picture file name.

const ROOT := "res://assets/pieces/"
const MOODS := ["calm", "hi", "yay", "hmm", "shy", "sleepy"]
const DISTRICTS := ["village", "observatory", "lantern_garden", "woods", "dragon_roost"]

static var _folder_check := RegEx.create_from_string("^res://assets/pieces/[a-z0-9_]{1,32}$")
static var _file_check := RegEx.create_from_string("^[a-z0-9_-]{1,48}\\.(svg|png|webp)$")

var id: String
var display_name: String
## What hints call one piece and several ("panda", "pandas").
var noun := "piece"
var plural := "pieces"
## One line about the family for the Journal.
var blurb := ""
var tail: Texture2D
var body: Texture2D
## Where the tail joins the body, as a fraction of the picture.
var tail_pivot := Vector2(0.5, 0.9)
var faces := {}  # mood -> Texture2D
var accessories := {}  # district -> Texture2D


## The set described by `data`, or null when it is unusable (no body or no calm face).
static func from_dict(data: Dictionary) -> PieceSet:
	var folder := SafeRead.text(data, "folder", "", 96)
	if _folder_check.search(folder) == null:
		push_warning("Piece set folder refused: %s" % folder)
		return null
	var pieces := PieceSet.new()
	pieces.id = SafeRead.text(data, "id", "", 32)
	pieces.display_name = SafeRead.text(data, "name", pieces.id, 48)
	pieces.noun = SafeRead.text(data, "noun", pieces.noun, 24)
	pieces.plural = SafeRead.text(data, "plural", pieces.plural, 24)
	pieces.blurb = SafeRead.text(data, "blurb", "", 160)
	pieces.body = _texture(folder, data.get("body"))
	pieces.tail = _texture(folder, data.get("tail"))
	var pivot: Variant = data.get("tail_pivot")
	if pivot is Array and pivot.size() == 2 and (pivot[0] is float or pivot[0] is int) and (pivot[1] is float or pivot[1] is int):
		pieces.tail_pivot = Vector2(clampf(pivot[0], 0.0, 1.0), clampf(pivot[1], 0.0, 1.0))
	var face_files: Dictionary = data.get("faces") if data.get("faces") is Dictionary else {}
	for mood: String in MOODS:
		var texture := _texture(folder, face_files.get(mood))
		if texture != null:
			pieces.faces[mood] = texture
	var accessory_files: Dictionary = data.get("accessories") if data.get("accessories") is Dictionary else {}
	for district: String in DISTRICTS:
		var texture := _texture(folder, accessory_files.get(district))
		if texture != null:
			pieces.accessories[district] = texture
	if pieces.id == "" or pieces.body == null or not pieces.faces.has("calm"):
		push_warning("Piece set %s is missing its id, body or calm face" % pieces.id)
		return null
	return pieces


func face(mood: String) -> Texture2D:
	return faces.get(mood, faces["calm"])


func accessory(district: String) -> Texture2D:
	return accessories.get(district)


static func _texture(folder: String, file: Variant) -> Texture2D:
	if not file is String or _file_check.search(file) == null:
		return null
	var path := "%s/%s" % [folder, file]
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	return load(path) as Texture2D

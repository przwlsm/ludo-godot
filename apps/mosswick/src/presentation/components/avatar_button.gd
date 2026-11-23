class_name AvatarButton
extends Button
## A profile avatar: the player's red panda in a round frame, dressed for a
## district (scarf, nightcap, lantern...). Rings green when chosen.

var avatar_id: String
var chosen := false:
	set(value):
		chosen = value
		queue_redraw()

var _piece: PieceView
var _diameter: float


func _init(p_avatar_id: String, diameter := 128.0, spoken := "") -> void:
	avatar_id = p_avatar_id
	_diameter = diameter
	flat = true
	focus_mode = Control.FOCUS_ACCESSIBILITY
	accessibility_name = spoken if spoken != "" else "Avatar"
	custom_minimum_size = Vector2(diameter, diameter)
	pressed.connect(UiFeedback.tap)
	var pieces := App.piece_set()
	if pieces != null:
		_piece = PieceView.new(pieces, avatar_id)
		add_child(_piece)
	resized.connect(_place)


func _place() -> void:
	if _piece == null:
		return
	var s := size.x * 0.78
	_piece.size = Vector2(s, s)
	_piece.position = size / 2.0 - Vector2(s / 2.0, s * 0.54)


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	draw_circle(center + Vector2(0, 4), radius - 2.0, Palette.CREAM.darkened(0.08), true, -1.0, true)
	draw_circle(center, radius - 2.0, Palette.CARD, true, -1.0, true)
	draw_arc(center, radius - 4.0, 0.0, TAU, 64, Palette.FOREST if chosen else Palette.CARD_LINE, 6.0 if chosen else 3.0, true)

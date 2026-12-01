class_name WoodTab
extends Button
## A wooden tab hanging under the chapter plate (Figma "Lantern Garden":
## Star Chest, Rewards): an icon in a warm disc, a name, and a dark pill with
## a count. It sinks a little when pressed.

const PLANK := Color("#8A4E2B")
const PLANK_LIGHT := Color("#A8653A")
const PLANK_DARK := Color("#5A2F17")
const TEXT := Color("#FFF1E0")

var icon_name: String
var title: String
var value: String:
	set(v):
		value = v
		queue_redraw()
var disc_color := Palette.HONEY
var _press := 0.0


func _init(p_icon: String, p_title: String, p_value: String, p_disc := Palette.HONEY) -> void:
	icon_name = p_icon
	title = p_title
	value = p_value
	disc_color = p_disc
	accessibility_name = "%s: %s" % [p_title, p_value]
	flat = true
	focus_mode = Control.FOCUS_ACCESSIBILITY
	custom_minimum_size = Vector2(150, 192)
	button_down.connect(func() -> void: _set_press(1.0))
	button_up.connect(func() -> void: _set_press(0.0))
	pressed.connect(UiFeedback.tap)


func _set_press(v: float) -> void:
	_press = v
	queue_redraw()


func _draw() -> void:
	var lip := 10.0
	var drop := lip * 0.6 * _press
	var face := Rect2(Vector2(0, drop), Vector2(size.x, size.y - lip))
	Smooth.rounded_rect(self, Rect2(Vector2(4, lip + 8), Vector2(size.x - 8, size.y - lip)), 30.0, Color(0.15, 0.06, 0.02, 0.3))
	Smooth.rounded_rect(self, Rect2(Vector2(0, lip), Vector2(size.x, size.y - lip)), 30.0, PLANK_DARK)
	Smooth.rounded_rect(self, face, 30.0, PLANK)
	Smooth.rounded_rect(self, Rect2(face.position + Vector2(10, 8), Vector2(face.size.x - 20, face.size.y * 0.3)), 22.0, Color(PLANK_LIGHT, 0.55))
	var c := face.position + Vector2(face.size.x / 2.0, 52.0)
	Smooth.circle(self, c + Vector2(0, 3), 34.0, Color(0, 0, 0, 0.25))
	Smooth.circle(self, c, 34.0, disc_color)
	Smooth.ring(self, c, 33.0, 2.5, Color(1, 1, 1, 0.45))
	Glyph.draw(self, icon_name, Rect2(c - Vector2(20, 20), Vector2(40, 40)), Color.WHITE)
	var font := Fonts.body(800)
	var fs := Fonts.TINY - 1
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(face.get_center().x - tw / 2.0, face.position.y + 118.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TEXT)
	var vs := Fonts.TINY - 2
	var vw := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, vs).x
	var pill := Rect2(Vector2(face.get_center().x - vw / 2.0 - 16.0, face.position.y + 132.0), Vector2(vw + 32.0, 34.0))
	Smooth.rounded_rect(self, pill, 17.0, Color("#3A1F10"))
	draw_string(font, Vector2(pill.position.x + 16.0, pill.get_center().y + vs * 0.36), value, HORIZONTAL_ALIGNMENT_LEFT, -1, vs, Color("#F6E3C8"))

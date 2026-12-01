class_name ChapterBanner
extends MarginContainer
## The chapter plate on a district map (Figma "Chapter 2 · The Little Bear"):
## a soft cream plate with star studs on its top corners, the chapter's name
## with a map mark between small previous/next arrows, and a star meter with
## a bright knob and "4/30 STARS" on it. Taps go out as signals.

signal previous
signal next

const PLATE := Color("#FDEEE6")
const STUD := 22.0


func _init(title: String, stars: int, max_stars: int, can_previous: bool, can_next: bool) -> void:
	add_theme_constant_override("margin_top", int(STUD * 0.6))
	var plate := Card.panel(_plate_style())
	add_child(plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	plate.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	row.add_child(_arrow("back", "Previous chapter", can_previous, previous))
	var name_row := HBoxContainer.new()
	name_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 10)
	var mark := IconView.new("map", Palette.ACCENT, 34)
	name_row.add_child(mark)
	var heading := UiTheme.label(title, Fonts.BODY + 2 if title.length() > 22 else Fonts.BODY + 4, Palette.INK, true, 700)
	name_row.add_child(heading)
	row.add_child(name_row)
	row.add_child(_arrow("arrow", "Next chapter", can_next, next))
	column.add_child(StarMeter.new(stars, max_stars))
	var studs := Control.new()
	studs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	studs.draw.connect(_draw_studs.bind(studs))
	add_child(studs)


func _plate_style() -> StyleBoxFlat:
	var box := Card.cream(20)
	box.bg_color = Color(PLATE, 0.96)
	box.border_color = Color("#F1CDB8")
	box.content_margin_left = 26
	box.content_margin_right = 26
	box.set_corner_radius_all(40)
	return box


## A small round arrow; hidden (but holding its place) when it can't be used.
func _arrow(icon: String, spoken: String, usable: bool, tapped: Signal) -> RoundButton:
	var button := RoundButton.new(icon, Tones.WHITE, 54, "", spoken)
	button.icon_scale = 0.75
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.disabled = not usable
	button.modulate.a = 1.0 if usable else 0.0
	button.pressed.connect(func() -> void: tapped.emit())
	return button


func _draw_studs(on: Control) -> void:
	for x: float in [STUD * 0.6, on.size.x - STUD * 0.6]:
		var c := Vector2(x, STUD * 0.2)
		Smooth.circle(on, c + Vector2(0, 2), STUD, Color(0.3, 0.15, 0.05, 0.15))
		Smooth.circle(on, c, STUD, PLATE)
		Smooth.ring(on, c, STUD - 1.5, 2.0, Color("#D9A77E"))
		var star := Smooth.star(c, STUD * 0.55)
		star.append(star[0])
		Smooth.line(on, star, Palette.WOOD, 2.2)


## The chapter's star meter: a warm brown-to-honey fill with a bright knob at
## its end, and the count on the bar.
class StarMeter:
	extends Control

	var _ratio := 0.0
	var _text := ""

	func _init(stars: int, max_stars: int) -> void:
		_ratio = clampf(float(stars) / maxf(1.0, max_stars), 0.0, 1.0)
		_text = "%d/%d STARS" % [stars, max_stars]
		custom_minimum_size = Vector2(0, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		accessibility_name = "%d of %d stars" % [stars, max_stars]

	func _draw() -> void:
		var r := size.y / 2.0
		Smooth.rounded_rect(self, Rect2(Vector2(0, 2), size), r, Color(0.35, 0.18, 0.08, 0.12))
		Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), r, Color("#EBCDB9"))
		var w := lerpf(size.y, size.x, _ratio)
		if _ratio > 0.0:
			Smooth.rounded_rect(self, Rect2(Vector2.ZERO, Vector2(w, size.y)), r, Palette.WOOD_LIGHT)
			Smooth.rounded_rect(self, Rect2(Vector2(w * 0.35, 0), Vector2(w * 0.65, size.y)), r, Palette.HONEY)
			Smooth.rounded_rect(self, Rect2(Vector2(r * 0.6, size.y * 0.16), Vector2(maxf(0.0, w - r * 1.2), size.y * 0.22)), size.y * 0.11, Color(1, 1, 1, 0.3))
			Smooth.circle(self, Vector2(w - r, r), r * 0.62, Color.WHITE)
		var font := Fonts.caps(800, 2)
		var fs := Fonts.TINY - 3
		var tw := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := clampf(size.x / 2.0 - tw / 2.0, w + 8.0, size.x - tw - r) if _ratio < 0.55 else size.x / 2.0 - tw / 2.0
		var ink := Palette.INK_SOFT if x > w else Color.WHITE
		draw_string(font, Vector2(x, r + fs * 0.36), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)

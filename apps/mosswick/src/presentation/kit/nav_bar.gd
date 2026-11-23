class_name NavBar
extends PanelContainer
## The bottom navigation from the Figma screens: a white rounded bar of tabs,
## the active one a forest-green pill. Tabs come in as data; taps go out as
## `tab_pressed(id)`. A tab that isn't ready yet is dimmed and wiggles.

signal tab_pressed(id: String)

var _tabs := {}  # id -> Tab


## `items`: [[id, icon, label], ...]
func _init(items: Array, active := "") -> void:
	var style := Card.cream(10)
	style.set_corner_radius_all(56)
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	for item: Array in items:
		var tab := Tab.new(item[0], item[1], item[2])
		tab.active = item[0] == active
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_on_tab.bind(tab))
		row.add_child(tab)
		_tabs[item[0]] = tab


func set_ready(id: String, is_ready: bool) -> void:
	if _tabs.has(id):
		_tabs[id].ready_to_use = is_ready


func _on_tab(tab: Tab) -> void:
	if not tab.ready_to_use:
		tab.wiggle()
		return
	tab_pressed.emit(tab.id)


## One tab: icon over label; an active pill behind both.
class Tab:
	extends Button

	var id: String
	var icon_name: String
	var label: String
	var active := false:
		set(value):
			active = value
			queue_redraw()
	var ready_to_use := true:
		set(value):
			ready_to_use = value
			accessibility_description = "" if value else "Coming soon"
			queue_redraw()

	func _init(p_id: String, p_icon: String, p_label: String) -> void:
		id = p_id
		icon_name = p_icon
		label = p_label
		accessibility_name = p_label
		flat = true
		focus_mode = Control.FOCUS_ACCESSIBILITY
		custom_minimum_size = Vector2(120, 112)
		pressed.connect(UiFeedback.tap)
		resized.connect(func() -> void: pivot_offset = size / 2.0)

	func wiggle() -> void:
		if UiFeedback.reduced_motion():
			return
		var tween := create_tween()
		for angle: float in [-6.0, 5.0, -3.0, 0.0]:
			tween.tween_property(self, "rotation_degrees", angle, 0.06)

	func _draw() -> void:
		var color := Palette.INK
		if active:
			var pill := Rect2(Vector2(6, 4), size - Vector2(12, 8))
			Smooth.rounded_rect(self, Rect2(pill.position + Vector2(0, 5), pill.size), 40.0, Palette.FOREST_DARK)
			Smooth.rounded_rect(self, pill, 40.0, Palette.FOREST)
			color = Palette.INK_ON_DARK
		elif not ready_to_use:
			color = Palette.INK_FAINT
		var icon := 44.0
		Glyph.draw(self, icon_name, Rect2(Vector2((size.x - icon) / 2.0, size.y * 0.16), Vector2(icon, icon)), color)
		var font := Fonts.body(800)
		var fs := Fonts.TINY
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - w) / 2.0, size.y * 0.82), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

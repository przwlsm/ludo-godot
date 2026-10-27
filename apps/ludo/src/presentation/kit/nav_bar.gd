class_name NavBar
extends PanelContainer
## The bottom tab bar: Home, Cups, Friends, Store and Profile. Each tab is an
## icon over its name; the current one sits on a brand-green tile that springs
## up when you arrive. Tapping another tab opens its screen.

const TABS := [
	["home", "home", "Home"],
	["cups", "trophy", "Cups"],
	["friends", "people", "Friends"],
	["store", "bag", "Store"],
	["profile", "person", "Profile"],
]


func _init(current: String) -> void:
	var box := UiTheme.card(Palette.SURFACE, 0, 12, Color.TRANSPARENT, 0)
	box.border_width_top = 1
	box.border_color = Palette.BORDER
	box.content_margin_top = 10
	box.content_margin_bottom = 12
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.shadow_offset = Vector2(0, -2)
	add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	for t in TABS:
		row.add_child(_tab(t[0], t[1], t[2], t[0] == current))


func _tab(screen: String, icon_kind: String, title: String, active: bool) -> Control:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 98)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := Control.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(face)
	var lift := {"v": 1.0 if active else 0.0}
	face.draw.connect(func() -> void:
		var c := Vector2(face.size.x / 2.0, 34)
		if active:
			var s: float = 58.0 * (0.7 + 0.3 * lift.v)
			var rect := Rect2(c - Vector2(s, s) / 2.0 - Vector2(0, 4.0 * lift.v), Vector2(s, s))
			Smooth.rounded_rect(face, Rect2(rect.position + Vector2(0, 4), rect.size), 18, Palette.BRAND_DEEP)
			Smooth.rounded_rect(face, rect, 18, Palette.BRAND)
			Icon.paint(face, icon_kind, Rect2(rect.get_center() - Vector2(15, 15), Vector2(30, 30)), Color.WHITE)
		else:
			Icon.paint(face, icon_kind, Rect2(c - Vector2(15, 15), Vector2(30, 30)), Palette.SUBTLE)
		ScreenKit.centered_text(face, title, Vector2(face.size.x / 2.0, 82), 18, Palette.BRAND if active and not Palette.is_night() else (Palette.GOLD if active else Palette.SUBTLE), UiTheme.font(700 if active else 600))
	)
	if active and not App.preferences.get_flag("reduced_motion"):
		lift.v = 0.0
		var tween := button.create_tween()
		tween.tween_method(func(v: float) -> void:
			lift.v = v
			face.queue_redraw()
		, 0.0, 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not active:
		button.pressed.connect(func() -> void:
			App.feedback.tap()
			App.router.go(screen)
		)
	return button

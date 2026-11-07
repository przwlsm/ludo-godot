class_name NavBar
extends PanelContainer
## The bottom tab bar, as in the design: Play, Cups, Pass, Store and Social on
## a near-black bar with a deep shadow above it. The current tab is gold with
## a soft gold glow, bold and a little larger; the others are muted. Social
## shows a red count of friend requests. Tapping another tab opens its screen.

const TABS := [
	["home", "casino", "Play"],
	["cups", "emoji_events", "Cups"],
	["pass", "military_tech", "Pass"],
	["store", "storefront", "Store"],
	["friends", "forum", "Social"],
]


func _init(current: String) -> void:
	var box := UiTheme.card(Color(Palette.LOWEST, 0.9), 0, 0)
	box.shadow_color = Color(0, 0, 0, 0.7)
	box.shadow_size = 30
	box.shadow_offset = Vector2(0, -8)
	box.set_content_margin_all(0)
	box.content_margin_left = 7
	box.content_margin_right = 7
	add_theme_stylebox_override("panel", box)
	var row := Kit.hbox(0)
	row.custom_minimum_size = Vector2(0, 148)
	add_child(row)
	var requests := App.friends.requests().size()
	for t in TABS:
		row.add_child(_tab(t[0], t[1], t[2], t[0] == current, requests if t[0] == "friends" else 0))


func _tab(screen: String, icon: String, title: String, active: bool, badge: int) -> Control:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := Control.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(face)
	face.draw.connect(func() -> void:
		var c := Vector2(face.size.x / 2.0, face.size.y / 2.0)
		var grow := 1.05 if active else 1.0
		var tint := Palette.GOLD_DIM if active else Palette.ON_VARIANT
		var icon_at := c + Vector2(0, -16)
		if active:
			Textures.draw_at(face, Textures.soft(), icon_at, 48.0, Color(Palette.GOLD_DIM, 0.4))
		Symbol.paint(face, icon, icon_at, 44 * grow, tint)
		ScreenKit.centered_text(face, title, c + Vector2(0, 30), int(19 * grow), tint, UiTheme.display_font(800))
		if badge > 0:
			var tag := icon_at + Vector2(22, -16)
			Smooth.rounded_rect(face, Rect2(tag - Vector2(14, 11), Vector2(28, 22)), 11, Palette.TERTIARY_C)
			ScreenKit.centered_text(face, str(mini(badge, 9)), tag, 16, Palette.ON_TERTIARY_C, UiTheme.display_font(800))
	)
	if not active:
		button.pressed.connect(func() -> void:
			App.feedback.tap()
			App.router.go(screen)
		)
	return button

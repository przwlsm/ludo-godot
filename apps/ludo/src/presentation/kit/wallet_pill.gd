class_name WalletPill
extends PanelContainer
## The wallet as one pill: a coin and its count, a gem and its count. It
## follows the profile itself (counting up when coins arrive) and opens the
## Royal Pass rewards when tapped. `plus` adds the green "+" button beside it.

var _coins: Label
var _gems: Label
var _shown := Vector2.ZERO


func _init(dark := false) -> void:
	var box := UiTheme.card(Color(1, 1, 1, 0.06) if dark else Palette.SURFACE, UiTheme.PILL, 0, Palette.EMERALD_LINE if dark else Palette.BORDER)
	box.content_margin_left = 10
	box.content_margin_right = 18
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	add_theme_stylebox_override("panel", box)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var ink := Palette.EMERALD_TEXT if dark else Palette.TEXT
	row.add_child(Icon.new("coin", 30))
	_coins = UiTheme.label("", 20, ink, 800)
	row.add_child(_coins)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(4, 0)
	row.add_child(gap)
	row.add_child(Icon.new("gem", 22))
	_gems = UiTheme.label("", 20, ink, 800)
	row.add_child(_gems)
	var profile := App.profiles.profile
	_shown = Vector2(profile.coins, profile.gems)
	_paint()
	App.profiles.changed.connect(_on_changed)
	gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
			App.feedback.tap()
			App.router.go(App.PASS)
	)


func _on_changed(profile: Profile) -> void:
	var target := Vector2(profile.coins, profile.gems)
	if target == _shown:
		return
	create_tween().tween_method(func(v: Vector2) -> void:
		_shown = v
		_paint()
	, _shown, target, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Motion.pop(self, 1.08)


func _paint() -> void:
	_coins.text = short(int(_shown.x))
	_gems.text = short(int(_shown.y))


## 950 -> "950", 12480 -> "12.4K", 2500000 -> "2.5M".
static func short(value: int) -> String:
	if value >= 1000000:
		return ("%.1f" % (value / 1000000.0)).trim_suffix(".0") + "M"
	if value >= 10000:
		return ("%.1f" % (floorf(value / 100.0) / 10.0)).trim_suffix(".0") + "K"
	return CurrencyChip.format(value)

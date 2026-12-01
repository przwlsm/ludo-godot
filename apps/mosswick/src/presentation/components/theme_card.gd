class_name ThemeCard
extends PanelContainer
## A board theme on the Market shelf, as a compact tile (two to a row): a
## live window onto the theme (its moving scene behind a small board) with an
## Owned tag once it is yours (free themes always are) and the shelf badge
## ("New"), an eye button to see it full screen before buying, the theme's
## name, and one short button: In use, Use, or the price to buy it. Taps go
## out as signals; App decides what is owned.

signal buy
signal use
signal preview

const WINDOW_HEIGHT := 210.0
const SWATCH := 150.0

## The theme this tile shows.
var board_theme: BoardTheme:
	get:
		return _theme

var _button: CandyButton
var _owned: Chip
var _theme: BoardTheme
var _price: String


## `info` is the theme's shelf item, or null for a free theme.
func _init(p_theme: BoardTheme, info: ProductInfo) -> void:
	_theme = p_theme
	_price = info.price if info != null else ""
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", Card.cream(12))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.add_child(_window(info.badge if info != null else ""))
	var title := UiTheme.label(info.title if info != null else _theme.name, Fonts.BODY - 2, Palette.INK, true, 700)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = info.detail if info != null else _theme.detail
	column.add_child(title)
	_button = CandyButton.new("", Tones.HONEY, "", 66)
	_button.font_size = Fonts.SMALL
	_button.custom_minimum_size.x = 0
	_button.pressed.connect(_on_pressed)
	column.add_child(_button)
	refresh()


## Shows the price, Use or In use, from what App says now.
func refresh() -> void:
	var owned := App.can_use_theme(_theme)
	var in_use := owned and App.board_theme() == _theme
	_owned.visible = owned
	if in_use:
		_button.set_label("In use")
		_button.tone = Tones.PEACH
		_button.disabled = true
	elif owned:
		_button.set_label("Use")
		_button.tone = Tones.FOREST
		_button.disabled = false
	else:
		_button.set_label(_price)
		_button.tone = Tones.HONEY
		_button.disabled = false
	_button.accessibility_name = "%s: %s" % [_theme.name, "in use" if in_use else ("owned, use it" if owned else "buy for %s" % _price)]


func _on_pressed() -> void:
	if App.can_use_theme(_theme):
		use.emit()
	else:
		buy.emit()


## A rounded window: the theme's living scene with a small board in front,
## the Owned tag in one corner and the shelf badge in the other.
func _window(badge: String) -> Control:
	var window := PanelContainer.new()
	var frame := StyleBoxFlat.new()
	frame.bg_color = _theme.tray_dark
	frame.set_corner_radius_all(18)
	frame.set_border_width_all(3)
	frame.border_color = _theme.trim
	frame.anti_aliasing = true
	frame.set_content_margin_all(4)  # the gold border stays visible around the scene
	window.add_theme_stylebox_override("panel", frame)
	window.clip_contents = true
	window.custom_minimum_size = Vector2(0, WINDOW_HEIGHT)
	var stage := Control.new()
	stage.clip_contents = true
	window.add_child(stage)
	var scene := Scenes.for_theme(_theme, false)
	if scene != null:
		stage.add_child(scene)
	var swatch := ThemeSwatch.new(_theme, false)
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.show_name = false
	swatch.custom_minimum_size = Vector2(SWATCH, SWATCH)
	stage.add_child(swatch)
	_owned = Chip.new("Owned", "check", Palette.FOREST, Palette.INK_ON_DARK, Fonts.TINY - 4, true)
	_owned.position = Vector2(10, 10)
	stage.add_child(_owned)
	var tag: Chip = null
	if badge != "":
		tag = Chip.new(badge, "star", Palette.BERRY, Palette.INK_ON_DARK, Fonts.TINY - 4, true)
		stage.add_child(tag)
	var eye := CandyButton.new("View", Tones.GLASS, "eye", 54)
	eye.font_size = Fonts.TINY
	eye.custom_minimum_size = Vector2(118, 54)
	eye.accessibility_name = "Preview %s" % _theme.name
	eye.pressed.connect(func() -> void: preview.emit())
	stage.add_child(eye)
	stage.resized.connect(func() -> void:
		swatch.position = (stage.size - swatch.custom_minimum_size) / 2.0
		eye.position = stage.size - eye.size - Vector2(8, 8)
		if tag != null:
			tag.position = Vector2(stage.size.x - tag.size.x - 10, 10))
	return window

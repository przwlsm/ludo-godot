class_name TopBar
extends HBoxContainer
## The Puzzle screen header from the Figma hint screen: a round back button,
## the title and a subtitle, settings, and the hint-lamp counter that follows
## the wallet.

signal back_pressed
signal lamps_pressed
signal settings_pressed

var _lamps: CounterPill
var _subtitle: Label
var _heading: Label
var _back: RoundButton
var _gear: RoundButton


func _init(title: String, subtitle: String) -> void:
	add_theme_constant_override("separation", 18)
	_back = RoundButton.new("back", Tones.CREAM, 84, "", "Back")
	_back.pressed.connect(func() -> void: back_pressed.emit())
	add_child(_back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_theme_constant_override("separation", -4)
	var heading := UiTheme.label(title, Fonts.TITLE - 4, Palette.INK, true, 700)
	_heading = heading
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(heading)
	_subtitle = UiTheme.label(subtitle, Fonts.SMALL, Palette.ACCENT, false, 700)
	_subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(_subtitle)
	add_child(titles)
	_gear = RoundButton.new("gear", Tones.WHITE, 76, "", "Settings")
	_gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gear.pressed.connect(func() -> void: settings_pressed.emit())
	add_child(_gear)
	_lamps = CounterPill.new("lamp", Palette.HONEY_DARK, App.wallet.lamps)
	_lamps.custom_minimum_size.x = 160
	_lamps.spoken = "Hint lamps: %d"
	_lamps.accessibility_name = _lamps.spoken % App.wallet.lamps
	_lamps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lamps.pressed.connect(func() -> void: lamps_pressed.emit())
	add_child(_lamps)


func _ready() -> void:
	App.wallet.changed.connect(_on_wallet)


func _exit_tree() -> void:
	if App.wallet.changed.is_connected(_on_wallet):
		App.wallet.changed.disconnect(_on_wallet)


## The night look over a dark living backdrop: cream and gold words, dark
## glass buttons in gold rings.
func use_night(button_skin: Texture2D = null) -> void:
	_heading.add_theme_color_override("font_color", Palette.NIGHT_INK)
	_subtitle.add_theme_color_override("font_color", Palette.GOLD_TRIM)
	for button: RoundButton in [_back, _gear]:
		button.tone = Tones.GLASS
		button.skin = button_skin
		button.queue_redraw()
	_lamps.night = true


func set_subtitle(text: String) -> void:
	_subtitle.text = text


func _on_wallet() -> void:
	_lamps.set_value(App.wallet.lamps)

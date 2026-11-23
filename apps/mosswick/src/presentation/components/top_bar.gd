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


func _init(title: String, subtitle: String) -> void:
	add_theme_constant_override("separation", 18)
	var back := RoundButton.new("back", Tones.CREAM, 84, "", "Back")
	back.pressed.connect(func() -> void: back_pressed.emit())
	add_child(back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_theme_constant_override("separation", -4)
	var heading := UiTheme.label(title, Fonts.TITLE - 4, Palette.INK, true, 700)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(heading)
	_subtitle = UiTheme.label(subtitle, Fonts.SMALL, Palette.ACCENT, false, 700)
	_subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(_subtitle)
	add_child(titles)
	var gear := RoundButton.new("gear", Tones.WHITE, 76, "", "Settings")
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.pressed.connect(func() -> void: settings_pressed.emit())
	add_child(gear)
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


func set_subtitle(text: String) -> void:
	_subtitle.text = text


func _on_wallet() -> void:
	_lamps.set_value(App.wallet.lamps)

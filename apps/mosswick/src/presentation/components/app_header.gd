class_name AppHeader
extends HBoxContainer
## The screen header from the Figma screens: an optional round back button,
## the screen title, the acorn and lamp capsules that follow the wallet, and
## the settings gear.

signal back_pressed
signal acorns_pressed
signal lamps_pressed
signal settings_pressed

var _acorns: CounterPill
var _lamps: CounterPill


func _init(title: String, with_back := false) -> void:
	add_theme_constant_override("separation", 14)
	if with_back:
		var back := RoundButton.new("back", Tones.CREAM, 80, "", "Back")
		back.pressed.connect(func() -> void: back_pressed.emit())
		add_child(back)
	var heading := UiTheme.label(title, Fonts.TITLE, Palette.INK, true, 700)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(heading)
	_acorns = CounterPill.new("acorn", Palette.WOOD, App.wallet.acorns, false)
	_acorns.custom_minimum_size.x = 140
	_acorns.spoken = "Acorns: %d"
	_acorns.accessibility_name = _acorns.spoken % App.wallet.acorns
	_acorns.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_acorns.pressed.connect(func() -> void: acorns_pressed.emit())
	add_child(_acorns)
	_lamps = CounterPill.new("lamp", Palette.HONEY_DARK, App.wallet.lamps, true)
	_lamps.custom_minimum_size.x = 150
	_lamps.spoken = "Hint lamps: %d"
	_lamps.accessibility_name = _lamps.spoken % App.wallet.lamps
	_lamps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lamps.pressed.connect(func() -> void: lamps_pressed.emit())
	add_child(_lamps)
	var gear := RoundButton.new("gear", Tones.WHITE, 72, "", "Settings")
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.pressed.connect(func() -> void: settings_pressed.emit())
	add_child(gear)


func _ready() -> void:
	App.wallet.changed.connect(_on_wallet)


func _exit_tree() -> void:
	if App.wallet.changed.is_connected(_on_wallet):
		App.wallet.changed.disconnect(_on_wallet)


func _on_wallet() -> void:
	_acorns.set_value(App.wallet.acorns)
	_lamps.set_value(App.wallet.lamps)

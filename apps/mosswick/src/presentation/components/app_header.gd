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


## With a `kicker` ("DISTRICT"), the title sits under it in a peach pill and
## the back button is wood (the Figma district map).
func _init(title: String, with_back := false, kicker := "") -> void:
	add_theme_constant_override("separation", 14)
	if with_back:
		var back := RoundButton.new("back", Tones.WOOD if kicker != "" else Tones.CREAM, 80, "", "Back")
		back.pressed.connect(func() -> void: back_pressed.emit())
		add_child(back)
	if kicker != "":
		add_child(_title_pill(title, kicker))
	else:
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


## Shows only the lamps (the currency with a +), for a header with a pill.
func hide_acorns() -> void:
	_acorns.visible = false


func _title_pill(title: String, kicker: String) -> Control:
	var holder := HBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pill := Card.panel(Card.pill(Palette.CARD_PEACH, 28, 6))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -4)
	pill.add_child(column)
	var small := UiTheme.label(kicker.to_upper(), Fonts.TINY - 4, Palette.ACCENT, false, 800)
	small.add_theme_font_override("font", Fonts.caps(800, 2))
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(small)
	var heading := UiTheme.label(title, Fonts.BODY + 4, Palette.INK, true, 700)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	holder.add_child(pill)
	return holder


func _ready() -> void:
	App.wallet.changed.connect(_on_wallet)


func _exit_tree() -> void:
	if App.wallet.changed.is_connected(_on_wallet):
		App.wallet.changed.disconnect(_on_wallet)


func _on_wallet() -> void:
	_acorns.set_value(App.wallet.acorns)
	_lamps.set_value(App.wallet.lamps)

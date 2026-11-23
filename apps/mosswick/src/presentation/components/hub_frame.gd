class_name HubFrame
extends MarginContainer
## The frame every hub screen shares (Figma Village, Daily, Market, Journal):
## the header with the wallet, a scrolling body, and the bottom navigation
## with this screen's tab lit. Screens fill `body`.

var header: AppHeader
var body: VBoxContainer
var scroll: ScrollContainer
var nav: MainNav
var _sheet: Sheet


## `tab` is the lit tab, or "" for a screen without the nav bar.
func _init(title: String, tab: String, with_back := false) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	add_theme_constant_override("margin_top", 28)
	add_theme_constant_override("margin_bottom", 28)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	add_child(column)
	header = AppHeader.new(title, with_back)
	header.settings_pressed.connect(_open_settings)
	column.add_child(header)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	TouchScroll.enable(scroll)  # a swipe on a card scrolls too, not just the margins
	column.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 26)
	scroll.add_child(body)
	if tab != "":
		nav = MainNav.new(tab)
		column.add_child(nav)


## Rises the header, each body part and the nav in, one after another.
func rise_in() -> void:
	var parts: Array = [header]
	parts.append_array(body.get_children())
	if nav != null:
		parts.append(nav)
	Motion.rise_in(parts, 0.05)


## Closes the settings sheet if it is open. Screens call this first on back.
func close_sheet() -> bool:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
		return true
	return false


func _open_settings() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		return
	var panel := SettingsPanel.new()
	panel.done.connect(close_sheet)
	_sheet = Sheet.new(panel)
	_sheet.closed.connect(func() -> void: _sheet = null)
	get_parent().add_child(_sheet)

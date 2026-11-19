class_name HubFrame
## The frame of a hub screen (Play, Cups, Pass, Store, Social): the app header
## with the player and wallet on top, the bottom tab bar, and the space between.


## A hub screen: the top bar, the page and the bottom tab bar. Returns the
## column to build in; `current` is the tab to highlight.
static func page(screen: Control, current: String) -> VBoxContainer:
	return ScreenKit.page(body(screen, current), 30, 16, 8)


## The space between the top bar and the bottom tab bar, without margins, for
## a screen that lays out its own scrolling page.
static func body(screen: Control, current: String) -> Control:
	var outer := VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 0)
	screen.add_child(outer)
	var header := AppHeader.new(screen)
	# The bars cast their shadows over the page; overlays sit above them
	# (Kit.OVERLAY_Z).
	header.z_index = 1
	outer.add_child(header)
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(body)
	var nav := NavBar.new(current)
	nav.z_index = 1
	outer.add_child(nav)
	return body

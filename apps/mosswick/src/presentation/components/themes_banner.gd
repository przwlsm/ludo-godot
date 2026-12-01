class_name ThemesBanner
extends PanelContainer
## The Market's door to the Board Themes screen: a few theme thumbnails, how
## many themes there are and how many are yours, a "New" tag while any theme
## is for sale, and See all.

const THUMBS := 3

signal open


func _init() -> void:
	add_theme_stylebox_override("panel", Card.cream(20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	var thumbs := HBoxContainer.new()
	thumbs.add_theme_constant_override("separation", -34)  # a fanned little stack
	row.add_child(thumbs)
	var shelf := App.theme_shelf()
	var owned := 0
	var for_sale := 0
	for entry: Dictionary in shelf:
		if App.can_use_theme(entry.theme):
			owned += 1
		else:
			for_sale += 1
	for entry: Dictionary in shelf.slice(0, THUMBS):
		var swatch := ThemeSwatch.new(entry.theme, false)
		swatch.show_name = false
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.custom_minimum_size = Vector2(104, 104)
		thumbs.add_child(swatch)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	if for_sale > 0:
		texts.add_child(Chip.new("%d new" % for_sale, "star", Palette.BERRY, Palette.INK_ON_DARK, Fonts.TINY - 4, true))
	texts.add_child(UiTheme.label("%d themes" % shelf.size(), Fonts.BODY, Palette.INK, true, 700))
	texts.add_child(UiTheme.label("%d owned" % owned, Fonts.TINY, Palette.INK_SOFT, false, 700))
	var see := CandyButton.new("See all", Tones.FOREST, "arrow", 72)
	see.font_size = Fonts.SMALL
	see.custom_minimum_size.x = 170
	see.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	see.accessibility_name = "See all board themes"
	see.pressed.connect(func() -> void: open.emit())
	row.add_child(see)

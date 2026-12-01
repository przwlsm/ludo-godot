class_name NextLevelCard
extends PanelContainer
## The card under a district map (Figma "Next milestone"): what's next and
## what it pays, two facts about the puzzle (par time, board), and a line
## from the chapter's story. Data in, nothing out.

const STORY_TILE := Color("#D7EBCF")


## `facts`: [[icon, caption, value], [icon, caption, value]].
func _init(kicker: String, title: String, reward: int, facts: Array, line: String) -> void:
	var style := Card.cream(26)
	style.set_corner_radius_all(48)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	column.add_child(top)
	top.add_child(_badge())
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	var small := UiTheme.label(kicker.to_upper(), Fonts.TINY - 2, Palette.ACCENT, false, 800)
	small.add_theme_font_override("font", Fonts.caps(800, 2))
	texts.add_child(small)
	var heading := UiTheme.label(title, Fonts.HEADING, Palette.INK, true, 700)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(heading)
	top.add_child(texts)
	if reward > 0:
		var chip := Chip.new("+%d acorns" % reward, "acorn", Palette.CARD_PEACH, Palette.WOOD_DARK, Fonts.TINY, false)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(chip)
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 16)
	column.add_child(tiles)
	for fact: Array in facts:
		tiles.add_child(_fact(fact[0], fact[1], fact[2]))
	if line != "":
		column.add_child(_story(line))


## A warm disc with a star, like a seal.
func _badge() -> Control:
	var disc := Control.new()
	disc.custom_minimum_size = Vector2(76, 76)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.draw.connect(func() -> void:
		var c := disc.size / 2.0
		Smooth.circle(disc, c, 38, Palette.CARD_PEACH)
		Smooth.ring(disc, c, 37, 2.0, Palette.CREAM_DARK)
		Glyph.draw(disc, "star", Rect2(c - Vector2(20, 20), Vector2(40, 40)), Palette.TERRACOTTA))
	return disc


func _fact(icon: String, caption: String, value: String) -> PanelContainer:
	var tile := Card.panel(_soft(18))
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	tile.add_child(row)
	row.add_child(IconView.new(icon, Palette.WOOD, 38))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.add_child(UiTheme.label(caption, Fonts.TINY - 1, Palette.INK_SOFT, false, 700))
	texts.add_child(UiTheme.label(value, Fonts.BODY, Palette.INK, false, 800))
	row.add_child(texts)
	return tile


func _story(line: String) -> PanelContainer:
	var box := Card.panel(_soft(20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var mark := Card.panel(Card.pill(STORY_TILE, 12, 12))
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style := mark.get_theme_stylebox("panel") as StyleBoxFlat
	style.set_corner_radius_all(18)
	mark.add_child(IconView.new("book", Palette.FOREST, 36))
	row.add_child(mark)
	var text := UiTheme.label("“%s”" % line, Fonts.SMALL, Palette.INK, false, 600)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	return box


func _soft(padding: float) -> StyleBoxFlat:
	var box := Card.warm(padding)
	box.bg_color = Color("#FCEAE0")
	box.set_corner_radius_all(32)
	return box

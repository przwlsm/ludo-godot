class_name TechniqueBook
extends VBoxContainer
## Barnaby's book in the Journal: one page per technique, in the order they
## get harder. A page fills in the first time a hint teaches it; tapping it
## opens the board it was learned on (`page_pressed`).

signal page_pressed(id: String)

## id -> [title, what it teaches]. %s is the piece's plural ("pandas").
const PAGES := {
	"neighbours": ["Give them room", "%s never touch, not even corner to corner. Every tile around one gets a leaf."],
	"full_unit": ["All full!", "Once a row, column or patch has all its %s, every other tile in it gets a leaf."],
	"last_space": ["Only one place!", "When a line or patch has exactly as many free tiles as %s still to place, they all hold one."],
	"confined": ["Squeezed in", "If a patch fits only inside one row or column, that line's %s must sit in the patch: leaf the rest of the line."],
	"would_empty": ["Think ahead", "A tile can't hold one of your %s if that would leave some line or patch with no room at all."],
	"pigeonhole": ["Clever counting", "When several patches fit only inside the same number of rows, those rows are theirs. Other %s stay out."],
	"chain": ["Try it and see", "Imagine one of your %s here and follow what it forces. If it ends in a dead end, this tile gets a leaf."],
}


func _init() -> void:
	add_theme_constant_override("separation", 12)
	var plural := App.piece_set().plural if App.piece_set() != null else "pieces"
	var number := 0
	for id: String in Techniques.IDS:
		number += 1
		add_child(_page(id, number, plural))


static func text_of(id: String, plural: String) -> String:
	var lesson: String = PAGES.get(id, ["", "%s"])[1] % plural
	return lesson.left(1).to_upper() + lesson.substr(1)


static func title_of(id: String) -> String:
	return PAGES.get(id, [id.capitalize(), ""])[0]


func _page(id: String, number: int, plural: String) -> Button:
	var learned := App.techniques.is_learned(id)
	var page := Button.new()
	page.focus_mode = Control.FOCUS_ACCESSIBILITY
	page.disabled = not learned
	var style := Card.cream(18) if learned else Card.warm(18)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		page.add_theme_stylebox_override(state, style)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18
	row.offset_right = -18
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	page.add_child(row)
	var badge := RoundButton.new("book" if learned else "lock", Tones.HONEY if learned else Tones.CREAM, 72, "", "")
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.focus_mode = Control.FOCUS_NONE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	texts.add_child(UiTheme.label("%d. %s" % [number, title_of(id) if learned else "A page still blank"], Fonts.BODY, Palette.INK if learned else Palette.INK_SOFT, true, 700))
	var detail := UiTheme.label(text_of(id, plural) if learned else "A hint that uses this technique writes it here.", Fonts.TINY, Palette.INK_SOFT, false, 600)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(detail)
	page.custom_minimum_size = Vector2(0, 150)
	page.accessibility_name = title_of(id) if learned else "Blank page %d" % number
	if learned:
		page.pressed.connect(func() -> void:
			UiFeedback.tap()
			page_pressed.emit(id))
	return page

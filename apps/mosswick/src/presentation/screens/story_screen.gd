extends Control
## The story intro (Figma "Interactive Storybook", spec §1, §10): three short
## pages on a storybook leaf, leaf page dots, Next and Skip. Shown on the
## first launch and from Settings > Replay story; then the Village opens.

const PAGES := [
	["home", "A letter and a brass key", "Grandma's cottage in Mosswick is yours. The whole village has gone quiet under the moss."],
	["acorn", "Gardens full of puzzles", "Place one mosscap in every row, column and patch, never touching. Each solved garden earns acorns."],
	["owl", "Barnaby lights the way", "Spend acorns to restore the village, one building at a time. Stuck? Barnaby the owl explains the next step."],
]

var _page := 0
var _holder: MarginContainer
var _dots: HBoxContainer
var _next: CandyButton


func _ready() -> void:
	add_child(Backdrop.new(RoundedPicture.load_texture(App.TITLE_ART), [
		[0.0, Color(Palette.PAGE, 0.85)],
		[0.5, Color(Palette.PAGE, 0.35)],
		[1.0, Color(Palette.PAGE, 0.9)],
	]))
	var page := MarginContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		page.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	page.add_theme_constant_override("margin_top", 40)
	page.add_theme_constant_override("margin_bottom", 48)
	add_child(page)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 26)
	page.add_child(column)
	var top := HBoxContainer.new()
	top.add_child(Chip.new("Grandma's Cottage", "book", Palette.CARD, Palette.ACCENT, Fonts.TINY, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var skip := CandyButton.new("Skip", Tones.WHITE, "", 76)
	skip.font_size = Fonts.SMALL
	skip.custom_minimum_size.x = 150
	skip.pressed.connect(_finish)
	top.add_child(skip)
	column.add_child(top)
	_holder = MarginContainer.new()
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_holder)
	_dots = HBoxContainer.new()
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 14)
	column.add_child(_dots)
	_next = CandyButton.new("Next", Tones.LEAF, "arrow", 112)
	_next.font_size = Fonts.HEADING + 2
	_next.pressed.connect(_advance)
	column.add_child(_next)
	_show_page()


func go_back() -> void:
	if _page > 0:
		_page -= 1
		_show_page()
	else:
		App.router.go(App.TITLE)


func _show_page() -> void:
	for child in _holder.get_children():
		child.queue_free()
	var entry: Array = PAGES[_page]
	var leaf := _leaf(entry)
	_holder.add_child(leaf)
	Motion.rise_in([leaf], 0.0, 0.0)
	for child in _dots.get_children():
		child.queue_free()
	for i in PAGES.size():
		_dots.add_child(IconView.new("leaf", Palette.FOREST if i == _page else Color(Palette.INK_FAINT, 0.6), 72 if i == _page else 52))
	_next.set_label("Begin" if _page == PAGES.size() - 1 else "Next")


func _leaf(entry: Array) -> PanelContainer:
	var card := PanelContainer.new()
	var style := Card.cream(40)
	style.bg_color = Color(Palette.CARD, 0.94)
	style.set_corner_radius_all(64)
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 22)
	card.add_child(column)
	var art: Control
	if entry[0] == "owl":
		var owl := Barnaby.new(240)
		owl.ready.connect(owl.talk, CONNECT_ONE_SHOT)
		art = owl
	else:
		var disc := RoundButton.new(entry[0], Tones.PEACH, 220, "", "")
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		disc.focus_mode = Control.FOCUS_NONE
		art = disc
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(art)
	var title := UiTheme.label(entry[1], Fonts.TITLE, Palette.INK, true, 700)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)
	var text := UiTheme.label(entry[2], Fonts.BODY, Palette.INK_SOFT, false, 600)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.accessibility_live = AccessibilityServer.LIVE_POLITE
	column.add_child(text)
	return card


func _advance() -> void:
	if _page < PAGES.size() - 1:
		_page += 1
		_show_page()
	else:
		_finish()


func _finish() -> void:
	App.preferences.set_value("onboarded", true)
	App.router.go(App.VILLAGE)

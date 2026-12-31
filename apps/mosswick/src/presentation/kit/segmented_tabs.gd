class_name SegmentedTabs
extends HBoxContainer
## A row of pill tabs, one chosen ("All · Owned · For sale"). Each tab can
## show a count. Data in, the chosen index out through `changed`.

signal changed(index: int)

var selected := 0
var _tabs: Array[CandyButton] = []
var _names: PackedStringArray


func _init(names: PackedStringArray, height := 64.0) -> void:
	_names = names
	add_theme_constant_override("separation", 10)
	for i in names.size():
		var tab := CandyButton.new(names[i], Tones.WHITE, "", height)
		tab.font_size = Fonts.SMALL
		tab.custom_minimum_size.x = 0
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_choose.bind(i))
		add_child(tab)
		_tabs.append(tab)
	sort_children.connect(_match_sizes)
	_paint()


## Every tab in the row uses the text size of the tightest one.
func _match_sizes() -> void:
	var fitted := Fonts.SMALL
	for tab in _tabs:
		fitted = mini(fitted, tab.fitted_size(Fonts.SMALL))
	for tab in _tabs:
		tab.font_size = fitted
		tab.queue_redraw()


## Shows `counts[i]` after each tab's name ("Owned 7"); -1 hides it.
func set_counts(counts: PackedInt32Array) -> void:
	for i in mini(counts.size(), _tabs.size()):
		var label := _names[i] if counts[i] < 0 else "%s  %d" % [_names[i], counts[i]]
		_tabs[i].set_label(label)
	_match_sizes()


func _choose(index: int) -> void:
	if index == selected:
		return
	selected = index
	_paint()
	changed.emit(index)


func _paint() -> void:
	for i in _tabs.size():
		_tabs[i].tone = Tones.FOREST if i == selected else Tones.WHITE
		_tabs[i].accessibility_name = "%s%s" % [_names[i], ", selected" if i == selected else ""]
		_tabs[i].queue_redraw()

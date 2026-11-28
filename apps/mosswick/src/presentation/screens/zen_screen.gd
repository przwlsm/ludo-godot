extends Control
## Zen Garden: pick a size and how tricky, and a fresh puzzle grows on the
## spot (on a worker thread, with a gentle "growing" card meanwhile). No
## acorns, no stars, no streaks: just puzzles. Layout and taps only.

var _frame: HubFrame
var _size := 7
var _band := 1
var _size_buttons: Array[CandyButton] = []
var _band_buttons: Array[CandyButton] = []
var _grow: CandyButton
var _status: Label
var _growing := false
var _auto := false


func setup(params: Dictionary) -> void:
	_size = clampi(int(params.get("size", App.preferences.number("zen_size"))), ZenGarden.SIZES[0], ZenGarden.SIZES[-1])
	_band = clampi(int(params.get("band", App.preferences.number("zen_band"))), 1, 3)
	_auto = params.get("auto") == true


func _ready() -> void:
	_frame = HubFrame.new("Zen Garden", "", true)
	_frame.header.back_pressed.connect(go_back)
	_frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(_frame)
	var body := _frame.body
	var intro := Card.panel(Card.cream(28))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	intro.add_child(row)
	var owl := Barnaby.new(130)
	owl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(owl)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 6)
	row.add_child(texts)
	texts.add_child(UiTheme.label("Endless calm puzzles", Fonts.HEADING - 2, Palette.INK, true, 700))
	texts.add_child(_text("Every puzzle grows fresh, just for you. No acorns, no stars, no streaks: only the quiet of a good puzzle."))
	body.add_child(intro)
	body.add_child(SectionTitle.new("map", "Board size", ""))
	body.add_child(_choices(ZenGarden.SIZES.map(func(n: int) -> String: return "%d×%d" % [n, n]), _size_buttons, _pick_size))
	body.add_child(SectionTitle.new("star", "How tricky", ""))
	body.add_child(_choices(["Easy", "Medium", "Hard"], _band_buttons, _pick_band))
	_grow = CandyButton.new("Grow a puzzle", Tones.LEAF, "sprout", 112)
	_grow.font_size = Fonts.BODY + 4
	_grow.pressed.connect(_grow_puzzle)
	body.add_child(_grow)
	_status = UiTheme.label("", Fonts.SMALL, Palette.INK_SOFT, false, 700)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.accessibility_live = AccessibilityServer.LIVE_POLITE
	body.add_child(_status)
	_light()
	_frame.rise_in()
	ready.connect(owl.talk, CONNECT_ONE_SHOT)
	if _auto:
		_grow_puzzle.call_deferred()


func go_back() -> void:
	if _frame != null and _frame.close_sheet():
		return
	App.router.go(App.VILLAGE)


func _choices(labels: Array, into: Array[CandyButton], on_pick: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	for i in labels.size():
		var button := CandyButton.new(labels[i], Tones.PEACH, "", 88)
		button.font_size = Fonts.BODY
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.x = 0
		button.pressed.connect(on_pick.bind(i))
		into.append(button)
		row.add_child(button)
	return row


func _pick_size(index: int) -> void:
	_size = ZenGarden.SIZES[index]
	App.preferences.set_value("zen_size", _size)
	_light()


func _pick_band(index: int) -> void:
	_band = index + 1
	App.preferences.set_value("zen_band", _band)
	_light()


## The chosen size and difficulty in green, the rest in peach.
func _light() -> void:
	for i in _size_buttons.size():
		_size_buttons[i].tone = Tones.FOREST if ZenGarden.SIZES[i] == _size else Tones.PEACH
		_size_buttons[i].queue_redraw()
	for i in _band_buttons.size():
		_band_buttons[i].tone = Tones.FOREST if i + 1 == _band else Tones.PEACH
		_band_buttons[i].queue_redraw()


func _grow_puzzle() -> void:
	if _growing:
		return
	_growing = true
	_grow.disabled = true
	_grow.set_label("Growing...")
	_status.text = "Barnaby is planting a %d×%d %s puzzle..." % [_size, _size, ZenGarden.BAND_NAMES[_band].to_lower()]
	var found := []
	var garden: ZenGarden = App.zen
	var size := _size
	var band := _band
	var task := WorkerThreadPool.add_task(func() -> void: found.append(garden.grow(size, band)))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_growing = false
	if not is_inside_tree():
		return
	var puzzle: Puzzle = found[0] if not found.is_empty() else null
	if puzzle == null:
		_grow.disabled = false
		_grow.set_label("Grow a puzzle")
		_status.text = "That one didn't take root. Try again?"
		return
	UiFeedback.haptic("hello")
	App.play({"zen": puzzle, "band": band})


func _text(text: String) -> Label:
	var label := UiTheme.label(text, Fonts.SMALL + 1, Palette.INK_SOFT, false, 600)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

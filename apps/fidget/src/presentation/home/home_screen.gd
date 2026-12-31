class_name HomeScreen
extends Control
## The collector's case: every toy lies in its well, alive; toys to come have
## their hollow waiting. As many columns as the screen has room for.

const GAP := 14.0
const SIDE := 16.0
const HEAD := 104.0
const CARD_WIDE := 190.0  # about this wide; more room means more columns
const CARD_MOST := 320.0
## The rest of the case fades this long before a toy leaves its well.
const CLEAR := 0.14

static var _scrolled := 0

var cards: Array[ToyCard] = []

var _table := ColorRect.new()
var _paint := ShaderMaterial.new()
var _scroll := ScrollContainer.new()
var _case := Control.new()
var _title := Label.new()
var _line := Label.new()
var _gear := IconButton.new(IconButton.Icon.SETTINGS, "Settings")
var _settings: BottomCard
var _from := ""
var _before: Toy  # how that toy was moving
var _opening := false
var _safe := Rect2()


## `from`: the toy just put back, whose well is already where the eye is.
func setup(params: Dictionary) -> void:
	_from = params.get("from", "")
	_before = params.get("before")


func _ready() -> void:
	theme = ToyTheme.build()
	_paint.shader = preload("res://src/presentation/draw/table.gdshader")
	_table.material = _paint
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_table)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.add_child(_case)
	add_child(_scroll)
	_title.text = App.NAME
	_title.add_theme_font_size_override("font_size", 34)
	_line.text = _greeting(App.local_hour())
	_line.add_theme_color_override("font_color", ToyTheme.FAINT)
	for label: Label in [_title, _line]:
		_case.add_child(label)
	for kind: ToyKind in App.toys:
		var card := ToyCard.new(kind)
		card.chosen.connect(_open)
		cards.append(card)
		_case.add_child(card)
	_gear.pressed.connect(_show_settings)
	add_child(_gear)
	TouchScroll.enable(_scroll)
	resized.connect(_arrange)
	_arrange()
	_scroll.set_deferred("scroll_vertical", _scrolled)
	if _from != "":
		if _before != null:
			card_of(_from).toy.take_over(_before)
			_before = null
		come_up_round(_from, 0.22)


func card_of(toy: String) -> ToyCard:
	for card in cards:
		if card.kind.id == toy:
			return card
	return null


## Everything but one toy, which is already where the eye is, comes up softly.
func come_up_round(toy: String, seconds: float) -> void:
	for control: Control in cards + [_title, _line, _gear]:
		if control is ToyCard and control.kind.id == toy:
			continue
		control.modulate.a = 0.0
		control.create_tween().tween_property(control, "modulate:a", 1.0, seconds)


## As many as fit, but never one toy alone in the last row.
static func columns_for(room: float, count: int) -> int:
	var columns := clampi(floori((room + GAP) / (CARD_WIDE + GAP)), 2, mini(4, maxi(2, count)))
	while columns > 2 and count % columns == 1:
		columns -= 1
	return columns


static func _greeting(hour: int) -> String:
	if hour < 5 or hour >= 21:
		return "Slow down for the night."
	if hour < 12:
		return "A calm start."
	return "Take a breath." if hour < 17 else "Let the day go."


func _arrange() -> void:
	_safe = DeviceScreen.safe_part(get_window())
	_table.position = Vector2.ZERO
	_table.size = size
	_paint.set_shader_parameter("area", size)
	_scroll.position = Vector2(0.0, _safe.position.y)
	_scroll.size = Vector2(size.x, size.y - _safe.position.y)
	var room := _safe.size.x - 2.0 * SIDE
	var columns := columns_for(room, cards.size())
	var wide := minf(CARD_MOST, (room - GAP * (columns - 1)) / columns)
	var tall := ToyCard.tall_for(wide)
	var rows := ceili(cards.size() / float(columns))
	var case_wide := wide * columns + GAP * (columns - 1)
	var case_tall := HEAD + rows * tall + (rows - 1) * GAP * 0.5
	var left := _safe.position.x + (_safe.size.x - case_wide) * 0.5
	# On a tall screen the case sits a little above the middle, in the thumb's reach.
	var top := maxf(12.0, (_scroll.size.y - case_tall) * 0.42)
	_title.position = Vector2(left + 4.0, top)
	_line.position = Vector2(left + 4.0, top + 46.0)
	for i in cards.size():
		cards[i].position = Vector2(left + (i % columns) * (wide + GAP), top + HEAD + (i / columns) * (tall + GAP * 0.5))
		cards[i].size = Vector2(wide, tall)
	_case.custom_minimum_size = Vector2(0.0, top + case_tall + 20.0 + size.y - _safe.end.y)
	_gear.position = Vector2(_safe.end.x - 56.0, _safe.position.y + 8.0)
	_gear.size = Vector2.ONE * 48.0
	if _settings != null:
		_settings.fit(_safe)


func _process(delta: float) -> void:
	var reading := App.sensor.read()
	for card in cards:
		card.live(reading, delta)
	# The table is the same one the toys lie on, so it dims with them.
	_paint.set_shader_parameter("dark", cards[0].toy.dark)


func _open(card: ToyCard) -> void:
	if _opening:
		return
	_opening = true
	_scrolled = _scroll.scroll_vertical
	App.haptics.bump(0.3)
	App.sound.strike(0.2)
	var clear := create_tween().set_parallel(true)
	for control: Control in cards + [_title, _line, _gear]:
		if control != card:
			clear.tween_property(control, "modulate:a", 0.0, CLEAR)
	await clear.finished
	App.router.go("toy", {"toy": card.kind.id, "well": card.layout_on_screen(), "before": card.toy})


func _show_settings() -> void:
	_settings = SettingsCard.new(App.settings, App.haptics.allowed())
	_settings.closed.connect(_hide_settings)
	add_child(_settings)
	_settings.fit(_safe)


func _hide_settings() -> void:
	if _settings != null:
		_settings.queue_free()
		_settings = null


func go_back() -> void:
	if _settings != null:
		_hide_settings()
	else:
		get_tree().quit()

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
## Toys that move in one frame, those that waited longest first: the case stays
## smooth however many it holds.
const AT_ONCE := 2
## Away longer than this (s) is a new visit: the favourites go on top.
const NEW_VISIT := 600

static var _scrolled := 0

var cards: Array[ToyCard] = []

var _table := ColorRect.new()
var _paint := ShaderMaterial.new()
var _scroll := ScrollContainer.new()
var _case := Control.new()
var _title := Label.new()
var _line := Label.new()
var _gear := IconButton.new(IconButton.Icon.SETTINGS, "Settings")
var _settings: BottomCard  # or the gift
var _today := TodayCard.new()
var _from := ""
var _before: Toy  # how that toy was moving
var _opening := false
var _safe := Rect2()
var _left_at := 0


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
	_today.pressed.connect(_open_today)
	_case.add_child(_today)
	for kind: ToyKind in [App.garden] + App.toys:
		var card := ToyCard.new(kind)
		card.chosen.connect(_open)
		if cards.size() % 2 == 1:
			card.wait_half_a_turn()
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
	_show_day()
	# Not over the splash, and not before the toy lies in its well again.
	if _from != "":
		get_tree().create_timer(0.6).timeout.connect(_hand_over_gift)


func card_of(toy: String) -> ToyCard:
	for card in cards:
		if card.kind.id == toy:
			return card
	return null


## Everything but one toy, which is already where the eye is, comes up softly.
func come_up_round(toy: String, seconds: float) -> void:
	for control: Control in cards + [_today, _title, _line, _gear]:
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
	var places: Array[Control] = [_today]
	places.append_array(cards)
	var columns := columns_for(room, places.size())
	var wide := minf(CARD_MOST, (room - GAP * (columns - 1)) / columns)
	var tall := ToyCard.tall_for(wide)
	var rows := ceili(places.size() / float(columns))
	var case_wide := wide * columns + GAP * (columns - 1)
	var case_tall := HEAD + rows * tall + (rows - 1) * GAP * 0.5
	var left := _safe.position.x + (_safe.size.x - case_wide) * 0.5
	# On a tall screen the case sits a little above the middle, in the thumb's reach.
	var top := maxf(12.0, (_scroll.size.y - case_tall) * 0.42)
	_title.position = Vector2(left + 4.0, top)
	_line.position = Vector2(left + 4.0, top + 46.0)
	for i in places.size():
		places[i].position = Vector2(left + (i % columns) * (wide + GAP), top + HEAD + (i / columns) * (tall + GAP * 0.5))
		places[i].size = Vector2(wide, tall)
	_case.custom_minimum_size = Vector2(0.0, top + case_tall + 20.0 + size.y - _safe.end.y)
	_gear.position = Vector2(_safe.end.x - 56.0, _safe.position.y + 8.0)
	_gear.size = Vector2.ONE * 48.0
	if _settings != null:
		_settings.fit(_safe)


func _process(delta: float) -> void:
	var reading := App.sensor.read()
	var seen := Rect2(0.0, 0.0, size.x, size.y)
	var waiting: Array[ToyCard] = []
	for card in cards:
		if seen.intersects(card.get_global_rect()):  # those scrolled away may sleep
			card.live(delta)
			if card.wants_turn():
				waiting.append(card)
	waiting.sort_custom(func(one: ToyCard, other: ToyCard) -> bool: return one.waited > other.waited)
	for card: ToyCard in waiting.slice(0, AT_ONCE):
		card.take_turn(reading)
	# The table is the same one the toys lie on, so it dims with them.
	_paint.set_shader_parameter("dark", cards[0].toy.dark)
	_today.live(delta, cards[0].toy.dark)


func _open(card: ToyCard) -> void:
	if _opening:
		return
	_opening = true
	_scrolled = _scroll.scroll_vertical
	App.haptics.bump(0.3)
	App.sound.strike(0.2)
	var clear := create_tween().set_parallel(true)
	for control: Control in cards + [_today, _title, _line, _gear]:
		if control != card:
			clear.tween_property(control, "modulate:a", 0.0, CLEAR)
	await clear.finished
	card.view.leave(card.toy)
	App.router.go("toy", {"toy": card.kind.id, "well": card.layout_on_screen(), "before": card.toy})


## Today's toy may lie far down the case, so it doesn't fly out of its well.
func _open_today() -> void:
	if _opening:
		return
	_opening = true
	_scrolled = _scroll.scroll_vertical
	App.haptics.bump(0.3)
	App.sound.strike(0.2)
	var clear := create_tween()
	clear.tween_property(self, "modulate:a", 0.0, CLEAR)
	await clear.finished
	App.router.go("toy", {"toy": App.moment().toy})


func _show_day() -> void:
	_today.show_day(App.moment(), App.days.is_done(App.today()))


func _hand_over_gift() -> void:
	var gift := App.days.gift_waiting()
	if gift == null or _settings != null or _opening or not is_inside_tree():
		return
	App.days.gift_told()
	var card := GiftCard.new(gift, App.material_part(gift.toy, gift.material, "look"))
	card.wanted.connect(func() -> void:
		App.settings.choose(gift.toy, gift.material)
		_opening = true
		App.router.go("toy", {"toy": gift.toy}))
	_settings = card
	card.closed.connect(_hide_settings)
	add_child(card)
	card.fit(_safe)
	App.haptics.bump(0.3)


func _show_settings() -> void:
	_settings = SettingsCard.new(App.settings, App.haptics.allowed())
	_settings.closed.connect(_hide_settings)
	add_child(_settings)
	_settings.fit(_safe)


func _hide_settings() -> void:
	if _settings != null:
		_settings.queue_free()
		_settings = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_left_at = App.clock.now_unix()
	elif what == NOTIFICATION_APPLICATION_RESUMED and _left_at > 0 and not _opening:
		_show_day()
		if App.clock.now_unix() - _left_at > NEW_VISIT:
			_welcome_back()
		_left_at = 0


func _welcome_back() -> void:
	App.sort_toys()
	var sorted: Array[ToyCard] = []
	for kind: ToyKind in [App.garden] + App.toys:
		sorted.append(card_of(kind.id))
	cards = sorted
	_line.text = _greeting(App.local_hour())
	_arrange()
	_scroll.scroll_vertical = 0


func go_back() -> void:
	if _settings != null:
		_hide_settings()
	else:
		get_tree().quit()

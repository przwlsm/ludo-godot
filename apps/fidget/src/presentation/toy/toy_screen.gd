class_name ToyScreen
extends Control
## Any toy, and buttons that keep out of its way: they fade while it is played
## with and come back when it is left alone or the table is tapped. The toy
## grows out of its well on the home page, and goes back into it.

const SHOW_FOR := 5.0
const REST_FPS := 30
## Left alone this long, the phone may dim and lock as usual.
const AWAKE_FOR := 60.0
const TRAVEL := 0.42
## A toy counts as played with this long after the last touch, if it still moves.
const ATTENTION := 30.0
## Played this long today (s), a flower grows.
const FLOWER := 15.0
## The slot of ToySound no toy uses.
const CHIME := 23
const BELL := {"notes": [[784, -8, 24], [1568, -22, 40], [2352, -28, 70], [4233, -32, 130]], "noise": [0.02, 3000, 900]}

var _kind: ToyKind
var _toy: Toy
var _view: ToyView
var _layout := ToyLayout.new()
var _well: ToyLayout  # where it came from, or null
var _before: Toy  # the same toy as it moved there
var _travel := 1.0  # 0 in the well, 1 in the player's hand
var _leaving := false
var _bar := BoxContainer.new()
var _home := IconButton.new(IconButton.Icon.HOME, "All toys")
var _gear := IconButton.new(IconButton.Icon.SETTINGS, "Settings")
var _note := Label.new()
var _card: BottomCard
var _safe := Rect2()
var _swatches := {}
var _show_for := SHOW_FOR
var _idle := 0.0
var _untouched := ATTENTION
var _played := 0.0  # s in this visit
var _saved := 0.0  # of them already written down
var _output := ToySound.Output.SPEAKER
var _note_for := 0.0
var _advice := ""
var _moment: Moment  # today's, if it is with this toy and not done yet
var _bar_of_moment := SoftBar.new()
var _news := ""  # told once the fingers are off
var _quiet := 0.0


## `toy`: its id. `well`: the ToyLayout it had on the home page, if any.
func setup(params: Dictionary) -> void:
	_kind = App.kind(params.toy)
	_well = params.get("well")
	_before = params.get("before")
	_travel = 0.0 if _well != null else 1.0


func _ready() -> void:
	theme = ToyTheme.build()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toy = _kind.make_toy.call(App.sensor, App.sound, App.haptics)
	_view = _kind.make_view.call()
	add_child(_view)
	_build_buttons()
	var moment := App.moment()
	if moment.toy == _kind.id and not App.days.is_done(App.today()):
		_moment = moment
	App.sound.set_metal(CHIME, MetalSound.from_dict(BELL, 1.0))
	_dress()
	App.settings.changed.connect(_dress)
	resized.connect(_arrange)
	_arrange()
	if _before != null:
		_toy.take_over(_before)
		_before = null
	_toy.greet()
	if not App.haptics.allowed() and App.settings.vibration and not App.settings.told_vibration:
		App.settings.told_vibration = true
		App.settings.save()
		_say("Vibration is off in your phone's settings.\nTurn it on there to feel the toy.")
	else:
		_say(_moment.words if _moment != null else _kind.hint)


func _exit_tree() -> void:
	_write_down_play()
	App.sound.follow(0.0, 1.0, 0.0, 0.0)
	App.sound.tones(PackedFloat32Array())
	Engine.max_fps = 0


func _build_buttons() -> void:
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.add_theme_constant_override("separation", 10)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var materials := App.materials_of(_kind)
	for name_of: String in materials if materials.size() > 1 else []:
		var look := App.material_part(_kind.id, name_of, "look")
		var swatch := Swatch.new(SafeRead.color(look, "ball", SafeRead.color(look, "body", Color.GRAY)), SafeRead.color(look, "glow", Color.WHITE), name_of.capitalize())
		swatch.pressed.connect(_pick.bind(name_of))
		_swatches[name_of] = swatch
		_bar.add_child(swatch)
	add_child(_bar)
	_home.pressed.connect(go_back)
	add_child(_home)
	_gear.pressed.connect(func() -> void: _open(SettingsCard.new(App.settings, App.haptics.allowed())))
	_gear.held.connect(func() -> void: _open(TuningCard.new(_kind, App.toy_data(_kind.id), App.settings)))
	add_child(_gear)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_theme_color_override("font_color", ToyTheme.FAINT)
	add_child(_note)
	add_child(_bar_of_moment)
	for control: Control in [_bar, _home, _gear, _note, _bar_of_moment]:
		control.modulate.a = 0.0


func _arrange() -> void:
	_safe = DeviceScreen.safe_part(get_window())
	_layout = ToyLayout.on(_safe, _toy.reach())
	_view.position = Vector2.ZERO
	_view.size = size
	_place_toy()
	_bar.vertical = _layout.bar_upright
	_bar.position = _layout.bar.position
	_bar.size = _layout.bar.size
	for pair: Array in [[_home, _layout.home], [_gear, _layout.gear]]:
		pair[0].position = pair[1].position
		pair[0].size = pair[1].size
	if _card != null:
		_card.fit(_safe)
	var top := _layout.centre.y - _toy.reach().y * _layout.scale
	_bar_of_moment.size = Vector2(112.0, 4.0)
	_bar_of_moment.position = Vector2(_safe.get_center().x - 56.0, _safe.position.y + 30.0)
	_note.size = Vector2(minf(300.0, _safe.size.x - 140.0), 60.0)
	if _layout.bar_upright and top - 68.0 < _safe.position.y:  # no room above: beside it
		_note.size = Vector2(ToyLayout.BAR + 12.0, 120.0)
		_note.position = Vector2(_safe.position.x + 4.0, _safe.get_center().y - 40.0)
		return
	_note.position = Vector2(_safe.get_center().x - _note.size.x * 0.5, maxf(_safe.position.y + 4.0, minf(top - 76.0, _safe.position.y + 90.0)))


func _place_toy() -> void:
	var now := _layout
	if _well != null and _travel < 1.0:
		now = ToyLayout.between(_well, _layout, ease(_travel, -2.2))
	_view.place(now.centre, now.scale, get_window().content_scale_factor)


## Reads the chosen material (and any tuned numbers) into the toy.
func _dress() -> void:
	var name_of := App.settings.material_of(_kind.id)
	_toy.dress(App.toy_data(_kind.id), name_of)
	_view.wear(App.material_part(_kind.id, name_of, "look"))
	for key: String in _swatches:
		_swatches[key].chosen = key == name_of


func _pick(name_of: String) -> void:
	App.settings.choose(_kind.id, name_of)
	App.sound.strike(0.3)
	App.haptics.bump(0.3)
	_show_for = SHOW_FOR


func _process(delta: float) -> void:
	_go(delta)
	_toy.advance(delta)
	_view.show_toy(_toy, delta)
	var advice := _toy.advice()
	if advice != _advice:
		_advice = advice
		if advice != "":
			_say(advice)
	_show_for = maxf(0.0, _show_for - delta)
	var wanted := _card == null and not _leaving and _travel >= 1.0 and not _toy.is_held() and (_show_for > 0.0 or not _toy.is_lively())
	_bar.modulate.a = move_toward(_bar.modulate.a, 1.0 if wanted else 0.0, delta * (8.0 if _leaving else 3.0))
	for button: Control in [_home, _gear]:
		button.modulate.a = _bar.modulate.a
		button.visible = _bar.modulate.a > 0.01
	_bar.visible = _bar.modulate.a > 0.01
	_note_for = maxf(0.0, _note_for - delta)
	_note.modulate.a = move_toward(_note.modulate.a, 1.0 if _note_for > 0.0 and _card == null and not _leaving else 0.0, delta * (8.0 if _leaving else 1.5))
	_count_play(delta)
	_follow_moment(delta)
	_tell_news(delta)
	_save_power(delta)
	_watch_earphones()


## The way out of the well and back.
func _go(delta: float) -> void:
	if _leaving:
		_travel = maxf(0.0, _travel - delta / TRAVEL)
		_place_toy()
		if _travel <= 0.0:
			set_process(false)
			_view.leave(_toy)
			App.router.go("home", {"from": _kind.id, "before": _toy})
	elif _travel < 1.0:
		_travel = minf(1.0, _travel + delta / TRAVEL)
		_place_toy()


## Only real play counts, not a toy left running on the table.
func _count_play(delta: float) -> void:
	_untouched = 0.0 if _toy.is_held() or _toy.is_lively() else _untouched + delta
	if _untouched < ATTENTION and not _toy.is_resting():
		_played += delta
		if _played >= FLOWER and _kind != App.garden and App.days.play(_kind.id, App.today()):
			_news = "A new flower grows in your garden."


func _write_down_play() -> void:
	App.played.add(_kind.id, _written_down())


func _written_down() -> float:
	var seconds := _played - _saved
	_saved = _played
	return seconds


func _follow_moment(delta: float) -> void:
	if _moment != null and _travel >= 1.0 and not _leaving:
		if _moment.watch(_toy, delta):
			_finish_moment()
	var wanted := _moment != null and _card == null and not _leaving and _travel >= 1.0 and _moment.share > 0.0
	_bar_of_moment.share = _moment.share if _moment != null else 1.0
	_bar_of_moment.modulate.a = move_toward(_bar_of_moment.modulate.a, 1.0 if wanted else 0.0, delta * (8.0 if _leaving else 0.9 if _moment == null else 3.0))


func _finish_moment() -> void:
	_moment = null
	App.days.finish(_kind.id, App.today())
	_news = "Lovely. A glowing flower\nis waiting in your garden."
	for i in 3:
		App.sound.clank_at(CHIME, 0.30, [-0.4, 0.0, 0.4][i], i * 0.16, pow(2.0, [0, 4, 7][i] / 12.0))
	App.haptics.bump(0.3)


func _tell_news(delta: float) -> void:
	_quiet = 0.0 if _toy.is_held() else _quiet + delta
	if _news != "" and _quiet > 0.5:
		_say(_news)
		_news = ""


## A toy at rest needs no 90 pictures a second, and no lit screen for ever.
func _save_power(delta: float) -> void:
	_idle = _idle + delta if _toy.is_resting() else 0.0
	var fps := REST_FPS if _idle > 3.0 and _card == null and not _leaving else 0
	if Engine.max_fps != fps:
		Engine.max_fps = fps
	var awake := _idle < AWAKE_FOR
	if DisplayServer.screen_is_kept_on() != awake:
		DisplayServer.screen_set_keep_on(awake)


func _watch_earphones() -> void:
	var now := App.sound.output()
	if now == _output:
		return
	_output = now
	if now != ToySound.Output.SPEAKER and not App.settings.told_earphones:
		App.settings.told_earphones = true
		App.settings.save()
		_say("Earphones on. Close your eyes and listen.")


func _say(text: String) -> void:
	_note.text = text
	_note_for = 5.0


func _open(card: BottomCard) -> void:
	_close()
	_card = card
	card.closed.connect(_close)
	add_child(card)
	card.fit(_safe)


func _close() -> void:
	if _card != null:
		_card.queue_free()
		_card = null
		_show_for = SHOW_FOR


func go_back() -> void:
	if _card != null:
		_close()
		return
	if _leaving:
		return
	_toy.let_go()
	_leaving = true
	if _well == null:
		_travel = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			_toy.let_go()
		elif not event.pressed:
			_toy.lift(event.index)
		elif _toy.press(event.index, _layout.to_metres(event.position)):
			_show_for = 0.0
			_note_for = minf(_note_for, 0.4)
		else:
			_show_for = SHOW_FOR
		Engine.max_fps = 0
		_idle = 0.0
	elif event is InputEventScreenDrag:
		_toy.move(event.index, _layout.to_metres(event.position))


func _notification(what: int) -> void:
	if _toy != null and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT):
		_toy.let_go()
		_write_down_play()

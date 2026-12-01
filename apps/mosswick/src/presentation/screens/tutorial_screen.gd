extends Control
## The tutorial (spec §5.1): three tiny puzzles, one rule each, played on the
## real board. Barnaby explains the rule, reacts to a rule break and cheers the
## solve. After 10 quiet seconds he lights the tile to tap next (it's the very
## start, so nobody should stay stuck). Opens before the first puzzle
## (App.play) and from Settings; when it ends or is skipped, the puzzle the
## player asked for opens. A theme with a living backdrop (Firefly Forest)
## dresses the screen in its night look: dark glass, gold rings, cream words.

## Seconds without a move before Barnaby shows where to tap.
const IDLE_SECONDS := 10.0

var _lessons: Array[Lesson] = []
var _index := 0
var _then := {}
var _session: PuzzleSession
var _board: BoardView
var _heading: Label
var _title: Label
var _owl: Barnaby
var _say: Label
var _undo: RoundButton
var _restart: RoundButton
var _tools: HBoxContainer
var _next: CandyButton
var _idle: Timer
var _night := false


## `then`: the params for the puzzle to open afterwards.
func setup(params: Dictionary) -> void:
	var then: Variant = params.get("then", {})
	_then = then if then is Dictionary else {}


func _ready() -> void:
	_lessons = App.lessons()
	_idle = Timer.new()
	_idle.one_shot = true
	_idle.wait_time = IDLE_SECONDS
	_idle.timeout.connect(_nudge)
	add_child(_idle)
	_night = App.board_theme().is_night()
	if _night:
		add_child(Scenes.for_theme(App.board_theme()))
	var page := MarginContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		page.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	page.add_theme_constant_override("margin_top", 28)
	page.add_theme_constant_override("margin_bottom", 36)
	add_child(page)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	page.add_child(column)
	column.add_child(_build_top())
	column.add_child(_build_barnaby())
	_board = BoardView.new()
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Wired once; each goes to whichever lesson is current.
	_board.cell_tapped.connect(func(cell: int) -> void: _session.tap(cell))
	_board.stroke_started.connect(func() -> void: _session.begin_stroke())
	_board.cell_painted.connect(func(cell: int, lay_leaf: bool) -> void: _session.paint(cell, lay_leaf))
	_board.stroke_finished.connect(func() -> void: _session.end_stroke())
	column.add_child(_board)
	_tools = HBoxContainer.new()
	_tools.alignment = BoxContainer.ALIGNMENT_CENTER
	_tools.add_theme_constant_override("separation", 28)
	var tool_tone := Tones.GLASS if _night else Tones.WOOD
	_undo = RoundButton.new("undo", tool_tone, 96, "Undo")
	_undo.pressed.connect(func() -> void: _session.undo())
	_restart = RoundButton.new("restart", tool_tone, 96, "Restart")
	if _night:
		for button: RoundButton in [_undo, _restart]:
			button.caption_color = Palette.NIGHT_INK
			button.skin = App.board_theme().skin_texture("button")
	_restart.pressed.connect(func() -> void: _session.restart())
	_tools.add_child(_undo)
	_tools.add_child(_restart)
	column.add_child(_tools)
	_next = CandyButton.new("Next lesson", Tones.HONEY if _night else Tones.FOREST, "arrow", 104)
	_next.pressed.connect(_advance)
	_next.visible = false
	column.add_child(_next)
	if _lessons.is_empty():
		_finish()
		return
	_start_lesson(0)
	Motion.rise_in([_board])


## Android back: leave without finishing; the tutorial comes back next time.
func go_back() -> void:
	App.router.go(App.VILLAGE)


func _build_top() -> HBoxContainer:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	var back := RoundButton.new("back", Tones.GLASS if _night else Tones.CREAM, 84, "", "Back")
	if _night:
		back.skin = App.board_theme().skin_texture("button")
	back.pressed.connect(go_back)
	top.add_child(back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_theme_constant_override("separation", -4)
	_heading = UiTheme.label("", Fonts.TITLE - 6, Palette.NIGHT_INK if _night else Palette.INK, true, 700)
	_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(_heading)
	_title = UiTheme.label("", Fonts.SMALL, Palette.GOLD_TRIM if _night else Palette.ACCENT, false, 700)
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(_title)
	top.add_child(titles)
	var skip := CandyButton.new("Skip", Tones.GLASS if _night else Tones.PEACH, "", 72)
	skip.font_size = Fonts.SMALL
	skip.custom_minimum_size.x = 140
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip.accessibility_name = "Skip the tutorial"
	skip.pressed.connect(_finish)
	top.add_child(skip)
	return top


func _build_barnaby() -> PanelContainer:
	var card := Card.panel(_card_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	_owl = Barnaby.new(108)
	if _night:
		_owl.portrait = App.board_theme().skin_texture("owl")
	_owl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_owl)
	_say = UiTheme.label("", Fonts.BODY - 2, Palette.NIGHT_INK if _night else Palette.INK, false, 600)
	_say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say.custom_minimum_size.y = (Fonts.BODY - 2) * 4.4  # four lines, so the board doesn't jump
	_say.accessibility_live = AccessibilityServer.LIVE_ASSERTIVE
	row.add_child(_say)
	return card


## Barnaby's card: the theme's painted panel, its glass, or cream by day.
func _card_style() -> StyleBox:
	if not _night:
		return Card.cream(24)
	var painted := App.board_theme().skin_texture("panel")
	return Card.painted(painted, 30.0, 40.0) if painted != null else Card.glass(24)


func _start_lesson(index: int) -> void:
	_index = index
	var lesson := _lessons[_index]
	_heading.text = "Lesson %d of %d" % [_index + 1, _lessons.size()]
	_title.text = lesson.title
	_session = PuzzleSession.new(lesson.puzzle, lesson.start_state(), lesson.pieces)
	_session.auto_mark = true
	_session.changed.connect(_on_changed)
	_session.conflicts_changed.connect(_on_conflicts)
	_session.solved.connect(_on_solved)
	_board.setup(lesson.puzzle, App.board_theme(), App.piece_set(), "village")
	_board.set_patterns(App.preferences.flag("region_patterns"))
	_board.is_auto_mark = _session.is_auto_mark
	# The givens pop in, so the player sees what the lesson starts from.
	var given := PackedInt32Array(lesson.pieces)
	given.append_array(lesson.marks)
	_board.feedback = false
	_board.show_state(_session.state, given)
	_board.feedback = true
	_speak(lesson.intro)
	_tools.visible = true
	_next.visible = false
	_refresh()
	_idle.start()


func _on_changed(state: BoardState, cells: PackedInt32Array) -> void:
	_board.clear_hint()
	_board.show_state(state, cells)
	_refresh()
	if not _session.is_solved:
		_idle.start()  # a move: the quiet moment starts again


## The player has been quiet: light the tile to tap next and say why.
func _nudge() -> void:
	if _session == null or _session.is_solved:
		return
	var lesson := _lessons[_index]
	var nudge := lesson.nudge(_session.state)
	if nudge.is_empty():
		return
	var hint := Hint.new(Hint.REVEAL)
	if nudge.has("remove"):
		hint.remove = PackedInt32Array([nudge.remove])
		_speak("That {piece} isn't in the right spot. Tap the glowing tile again to clear it.")
	else:
		hint.place = PackedInt32Array([nudge.place])
		_speak(lesson.hint)
	_board.show_hint(hint)


func _on_conflicts(cells: PackedInt32Array) -> void:
	_board.show_conflicts(cells)
	if not cells.is_empty():
		_speak("Oops! Those {pieces} break a rule: they share a line or patch, or touch. Tap one again to clear it.")
	else:
		_speak(_lessons[_index].intro)


func _on_solved(_perfect: bool) -> void:
	_idle.stop()
	_board.clear_hint()
	_refresh()
	_board.celebrate()
	UiFeedback.win()
	_speak(_lessons[_index].done)
	var last := _index == _lessons.size() - 1
	_next.set_label("Start playing" if last else "Next lesson")
	_tools.visible = false
	_next.visible = true
	_next.attract()


func _advance() -> void:
	if _index < _lessons.size() - 1:
		_start_lesson(_index + 1)
	else:
		_finish()


## Done or skipped: the rules are taught, so neither the tutorial nor the
## guide opens by itself again, and the asked-for puzzle opens. A skip leaves
## the guide on, so a player who skipped still gets the rules once.
func _finish() -> void:
	var completed := not _lessons.is_empty() and _session != null and _index == _lessons.size() - 1 and _session.is_solved
	App.preferences.set_value("tutorial_done", true)
	var params := _then.duplicate()
	if completed:
		App.preferences.set_value("guide_seen", true)
		params["gift"] = App.tutorial_gift()
	App.router.go(App.PUZZLE, params)


func _refresh() -> void:
	if _session == null:
		return
	_undo.disabled = not _session.can_undo()
	_restart.disabled = _session.is_solved


func _speak(text: String) -> void:
	var pieces := App.piece_set()
	var noun := pieces.noun if pieces != null else "piece"
	var plural := pieces.plural if pieces != null else "pieces"
	var line := Lesson.words(text, noun, plural)
	if _say.text == line:
		return
	_say.text = line
	_owl.talk()
	if not UiFeedback.reduced_motion():
		_say.visible_ratio = 0.0
		create_tween().tween_property(_say, "visible_ratio", 1.0, clampf(line.length() * 0.015, 0.3, 1.0))

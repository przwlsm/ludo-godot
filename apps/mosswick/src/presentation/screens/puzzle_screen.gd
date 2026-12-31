extends Control
## The Puzzle screen (spec §10). Layout and wiring only: taps go to the
## PuzzleSession, its signals go to the board, and hints come from App.hints.
## What is being played (a level, the daily, a weekend shape, a friend's
## challenge, a Zen puzzle) is the PuzzleMode's business: it names the puzzle,
## records the solve and builds the result. The clock runs only while the
## puzzle is on screen.

var _mode: PuzzleMode
var _puzzle: Puzzle
var _session: PuzzleSession
var _board: BoardView
var _top: TopBar
var _undo: RoundButton
var _mark: RoundButton
var _hint: RoundButton
var _restart: RoundButton
var _help: RoundButton
var _status: Label
var _overlay: Control
var _hint_card: HintCard
var _active_hint: Hint
var _hint_busy := false
var _sheet: Sheet
var _seconds := 0.0


func setup(params: Dictionary) -> void:
	_mode = PuzzleModes.from_params(params)
	_puzzle = _mode.puzzle


func _ready() -> void:
	if _mode == null:
		setup({})
	var night := App.board_theme().is_night()
	if night:
		add_child(Scenes.for_theme(App.board_theme()))  # the living backdrop, behind everything
	var page := MarginContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		page.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	page.add_theme_constant_override("margin_top", 28)
	page.add_theme_constant_override("margin_bottom", 36)
	add_child(page)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 26)
	page.add_child(column)
	_top = TopBar.new(_mode.title(), _subtitle())
	_top.back_pressed.connect(go_back)
	_top.lamps_pressed.connect(_show_out_of_lamps)
	_top.settings_pressed.connect(_show_settings)
	column.add_child(_top)
	if _puzzle == null:
		column.add_child(UiTheme.label("This level could not be loaded.", Fonts.BODY, Palette.BAD))
		return
	_board = BoardView.new()
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_board)
	column.add_child(_build_tools())
	_status = UiTheme.label("", Fonts.SMALL, Palette.INK_SOFT, false, 600)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.accessibility_live = AccessibilityServer.LIVE_POLITE
	column.add_child(_status)
	if night:
		var button_skin := App.board_theme().skin_texture("button")
		_top.use_night(button_skin)
		_status.add_theme_color_override("font_color", Palette.NIGHT_INK)
		_status.add_theme_constant_override("outline_size", 6)
		_status.add_theme_color_override("font_outline_color", Color(0.0, 0.05, 0.06, 0.75))
		for tool: RoundButton in [_undo, _mark, _hint, _restart, _help]:
			tool.tone = Tones.GLASS
			tool.skin = button_skin
			tool.caption_color = Palette.NIGHT_INK
		_mark.icon_color = Color("#8FE07A")
		_hint.icon_color = Palette.GLOW
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_start_session()
	App.preferences.changed.connect(_on_preference)
	Motion.rise_in([_top, _board])
	# The guide opens by itself on the first puzzle, and again on the first
	# puzzle with two pieces per line (the rule changes).
	if _puzzle != null and (not App.preferences.flag("guide_seen") or (_puzzle.k > 1 and not App.preferences.flag("guide_k2_seen"))):
		_show_guide.call_deferred()


func _exit_tree() -> void:
	if App.preferences.changed.is_connected(_on_preference):
		App.preferences.changed.disconnect(_on_preference)


## Android back: close what is open, else leave to where the puzzle was opened from.
func go_back() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
	elif _hint_card != null:
		_close_hint()
	else:
		_mode.leave()


func _start_session() -> void:
	var stones := _mode.stones()
	if stones.is_empty():
		_session = PuzzleSession.new(_puzzle)
	else:
		var start := BoardState.new(_puzzle)
		for cell in stones:
			start = start.with_cell(cell, CellState.MARK)
		_session = PuzzleSession.new(_puzzle, start, stones)
	_session.tap_places = App.preferences.flag("tap_places")
	_session.auto_mark = App.preferences.flag("auto_mark")
	_session.changed.connect(_on_changed)
	_session.conflicts_changed.connect(_on_conflicts)
	_session.solved.connect(_on_solved)
	_board.setup(_puzzle, App.board_theme(), App.piece_set(), App.outfit_for(_mode.district_id()))
	if not stones.is_empty():
		_board.is_stone = _session.is_locked
		_board.feedback = false  # the stones are there from the start, not laid
		_board.show_state(_session.state, stones)
		_board.feedback = true
	_board.set_patterns(App.preferences.flag("region_patterns"))
	_board.is_auto_mark = _session.is_auto_mark
	_board.cell_tapped.connect(_session.tap)
	_board.stroke_started.connect(_session.begin_stroke)
	_board.cell_painted.connect(_session.paint)
	_board.stroke_finished.connect(_session.end_stroke)
	_refresh_tools()
	var opening := _mode.opening()
	_status.text = opening if opening != "" else "Tap a tile: leaf, then %s. Drag to lay leaves." % App.piece_set().noun


func _process(delta: float) -> void:
	# The clock stops while a sheet (the guide, settings) covers the board, and
	# a long stall (the app paused) isn't play time.
	if _session != null and not _session.is_solved and _sheet == null:
		_seconds += minf(delta, 0.5)


func _build_tools() -> HBoxContainer:
	var tools := HBoxContainer.new()
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_theme_constant_override("separation", 18)
	_undo = RoundButton.new("undo", Tones.WOOD, 92, "Undo")
	_undo.pressed.connect(func() -> void: _session.undo())
	_mark = RoundButton.new("leaf", Tones.LEAF, 92, "Leaves", "Leaf mode")
	_mark.pressed.connect(_toggle_mark_mode)
	_hint = RoundButton.new("lamp", Tones.HONEY, 92, "Hint", "Hint, uses one lamp")
	_hint.pressed.connect(_ask_hint)
	_restart = RoundButton.new("restart", Tones.WOOD, 92, "Restart")
	_restart.pressed.connect(func() -> void: _session.restart())
	_help = RoundButton.new("help", Tones.SKY, 92, "Help", "How to play")
	_help.pressed.connect(_show_guide)
	for button in [_undo, _mark, _hint, _restart, _help]:
		tools.add_child(button)
	App.wallet.changed.connect(_refresh_tools)
	tree_exiting.connect(func() -> void:
		if App.wallet.changed.is_connected(_refresh_tools):
			App.wallet.changed.disconnect(_refresh_tools))
	return tools


func _refresh_tools() -> void:
	if _session == null:
		return
	_undo.disabled = not _session.can_undo()
	_restart.disabled = _session.is_solved
	_hint.disabled = _session.is_solved or _hint_busy
	_hint.badge = App.wallet.lamps
	_mark.active = _session.mark_mode
	_mark.accessibility_description = "On" if _session.mark_mode else "Off"


func _toggle_mark_mode() -> void:
	_session.mark_mode = not _session.mark_mode
	_status.text = "Leaf mode: taps lay leaves." if _session.mark_mode else "Tap a tile: leaf, then %s." % App.piece_set().noun
	_refresh_tools()


# ---------- session ----------

func _on_changed(state: BoardState, cells: PackedInt32Array) -> void:
	_board.show_state(state, cells)
	if _hint_card != null:
		_close_hint()
	_refresh_tools()


func _on_conflicts(cells: PackedInt32Array) -> void:
	_board.show_conflicts(cells if App.preferences.flag("show_conflicts") else PackedInt32Array())
	if not cells.is_empty():
		var plural := App.piece_set().plural
		_status.text = ("Two %s can't share a line or patch, or touch." % plural) if _puzzle.k == 1 else ("Only %d %s per line and patch, and none may touch." % [_puzzle.k, plural])


func _on_solved(perfect: bool) -> void:
	_refresh_tools()
	_status.text = ""
	_board.celebrate()
	UiFeedback.win()
	_mode.record(perfect, maxi(1, roundi(_seconds)))
	await get_tree().create_timer(1.2 if not UiFeedback.reduced_motion() else 0.1).timeout
	if is_inside_tree():
		_open_sheet(_mode.result(), false)


# ---------- hints ----------

## Finds the hint on a worker thread (the hardest deductions can take a few
## hundred ms on a slow phone), then charges the lamp only if the board is
## still the one the hint was found for.
func _ask_hint() -> void:
	if _session.is_solved or _hint_card != null or _hint_busy:
		return
	if not App.hints.can_afford():
		_show_out_of_lamps()
		return
	_hint_busy = true
	_hint.disabled = true
	var asked_for := _session.state
	var found := []
	# Capture the service here: the worker must not touch nodes (App is one).
	var service: HintService = App.hints
	await App.run_task(func() -> void: found.append(service.peek(asked_for)), true)
	_hint_busy = false
	# A screen fading out is still in the tree: only the current one charges.
	if not is_inside_tree() or App.router.current() != self:
		return
	_refresh_tools()
	var hint: Hint = found[0] if not found.is_empty() else null
	if _session.state != asked_for or _session.is_solved:
		return  # the player moved meanwhile; a stale hint would mislead
	if hint == null:
		_status.text = "Nothing to hint here."
		return
	if not App.hints.pay():
		_show_out_of_lamps()
		return
	_session.note_hint()
	UiFeedback.play("hint", -5.0)
	if App.techniques.learn(hint, asked_for):
		_status.text = "New page in Barnaby's book: \"%s\". Find it in the Journal." % HintCopy.chip(hint)
	_active_hint = hint
	_board.show_hint(hint)
	_hint_card = HintCard.new(hint, _puzzle.k, App.piece_set().noun, App.piece_set().plural)
	_hint_card.show_me.connect(_apply_hint)
	_hint_card.got_it.connect(_close_hint)
	_hint_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_card.offset_left = Palette.GUTTER
	_hint_card.offset_right = -Palette.GUTTER
	_hint_card.offset_bottom = -36
	_overlay.add_child(_hint_card)
	_slide_in(_hint_card)


func _apply_hint() -> void:
	var hint := _active_hint
	_close_hint()
	if hint != null:
		_session.apply_hint(hint)


func _close_hint() -> void:
	_board.clear_hint()
	_active_hint = null
	if _hint_card != null:
		var card := _hint_card
		_hint_card = null
		if UiFeedback.reduced_motion():
			card.queue_free()
		else:
			var tween := card.create_tween().set_parallel(true)
			tween.tween_property(card, "modulate:a", 0.0, 0.18)
			tween.tween_property(card, "position:y", card.position.y + 60.0, 0.18)
			tween.chain().tween_callback(card.queue_free)


func _slide_in(control: Control) -> void:
	if UiFeedback.reduced_motion():
		return
	control.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(control):
		return
	var rest := control.position.y
	control.position.y = rest + 140.0
	var tween := control.create_tween().set_parallel(true)
	tween.tween_property(control, "modulate:a", 1.0, 0.2)
	tween.tween_property(control, "position:y", rest, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_out_of_lamps() -> void:
	var panel := OutOfLamps.new(App.wallet.lamps, App.economy.lamps_per_ad if App.ad_rewards.can_give_lamp() else 0)
	panel.done.connect(func() -> void:
		if _sheet != null and is_instance_valid(_sheet):
			_sheet.dismiss())
	panel.ad_pressed.connect(func() -> void:
		var given: int = await App.ad_rewards.watch_for_lamp()
		if not is_instance_valid(panel) or not is_inside_tree():
			return  # closed during the ad; the lamp is already paid
		if given > 0:
			if _sheet != null and is_instance_valid(_sheet):
				_sheet.dismiss()
			_refresh_tools()
			_status.text = "+%d lamp! Tap the lamp for your hint." % given
			UiFeedback.reward()
		else:
			panel.ad_failed()
			App.report_ad_failed())
	panel.market_pressed.connect(func() -> void: App.router.go(App.MARKET))
	panel.friends_pressed.connect(func() -> void: App.router.go(App.FRIENDS))
	_open_sheet(panel, true)


## The How to play guide. Closing it any way counts as seen, so it only opens
## by itself on the very first puzzle.
func _show_guide() -> void:
	if not is_inside_tree() or _puzzle == null:
		return
	if _hint_card != null:
		_close_hint()
	var panel := HowToPlay.new(App.board_theme(), App.piece_set(), _puzzle.k)
	panel.done.connect(func() -> void: _sheet.dismiss())
	_open_sheet(panel, true)
	var k := _puzzle.k
	_sheet.closed.connect(func() -> void:
		App.preferences.set_value("guide_seen", true)
		if k > 1:
			App.preferences.set_value("guide_k2_seen", true))


func _show_settings() -> void:
	var panel := SettingsPanel.new()
	panel.done.connect(func() -> void: _sheet.dismiss())
	_open_sheet(panel, true)


func _open_sheet(content: Control, dismissable: bool) -> void:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.queue_free()
	_sheet = Sheet.new(content, dismissable)
	_sheet.closed.connect(func() -> void: _sheet = null)
	add_child(_sheet)


# ---------- settings ----------

func _on_preference(key: String) -> void:
	match key:
		"board_theme":
			_board.set_board_theme(App.board_theme())
		"region_patterns":
			_board.set_patterns(App.preferences.flag("region_patterns"))
		"tap_places":
			_session.tap_places = App.preferences.flag("tap_places")
		"auto_mark":
			_session.auto_mark = App.preferences.flag("auto_mark")


func _subtitle() -> String:
	return _mode.subtitle()

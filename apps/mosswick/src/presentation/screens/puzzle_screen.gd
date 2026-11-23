extends Control
## The Puzzle screen (spec §10). Layout and wiring only: taps go to the
## PuzzleSession, its signals go to the board, hints come from App.hints and
## the result from the district's campaign, or App.daily for the daily puzzle.

const BAND_NAMES := ["", "Easy", "Medium", "Hard", "Expert"]
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var _level := 0
var _pool := App.POOL
var _campaign: Campaign
var _daily := false
var _day := -1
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


func setup(params: Dictionary) -> void:
	if params.get("daily") == true:
		_daily = true
		_day = App.daily.today()
		return
	var pool: Variant = params.get("pool", App.POOL)
	var info := App.district_of_pool(pool) if pool is String else null
	# Only an open district plays; anything else falls back to the Village.
	_pool = info.pool if App.is_district_open(info) else App.POOL
	_campaign = App.campaign_for(_pool)
	var wanted: Variant = params.get("level", -1)
	var count := _campaign.level_count()
	_level = clampi(wanted, 0, maxi(0, count - 1)) if wanted is int and wanted >= 0 else _campaign.current_level()


func _ready() -> void:
	if _campaign == null:
		_campaign = App.campaign
	_puzzle = App.daily.puzzle_for(_day) if _daily else _campaign.puzzle(_level)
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
	_top = TopBar.new(_title(), _subtitle())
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


## Android back: close what is open, else return to the Village.
func go_back() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
	elif _hint_card != null:
		_close_hint()
	else:
		if _daily:
			App.router.go(App.DAILY)
		elif _pool != App.POOL:
			App.router.go(App.DISTRICT, {"district": App.district_of_pool(_pool).id})
		else:
			App.router.go(App.VILLAGE)


func _start_session() -> void:
	_session = PuzzleSession.new(_puzzle)
	_session.tap_places = App.preferences.flag("tap_places")
	_session.auto_mark = App.preferences.flag("auto_mark")
	_session.changed.connect(_on_changed)
	_session.conflicts_changed.connect(_on_conflicts)
	_session.solved.connect(_on_solved)
	var district := App.district_of_pool(_pool)
	_board.setup(_puzzle, App.board_theme(), App.piece_set(), district.id if district != null and not _daily else "village")
	_board.set_patterns(App.preferences.flag("region_patterns"))
	_board.is_auto_mark = _session.is_auto_mark
	_board.cell_tapped.connect(_session.tap)
	_board.stroke_started.connect(_session.begin_stroke)
	_board.cell_painted.connect(_session.paint)
	_board.stroke_finished.connect(_session.end_stroke)
	_refresh_tools()
	_status.text = "Tap a tile: leaf, then %s. Drag to lay leaves." % App.piece_set().noun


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
	_board.celebrate()
	UiFeedback.win()
	var report := App.daily.complete(_day, perfect) if _daily else _campaign.complete(_level, perfect)
	await get_tree().create_timer(1.2 if not UiFeedback.reduced_motion() else 0.1).timeout
	if not is_inside_tree():
		return
	var panel: SolvedPanel
	if _daily:
		panel = SolvedPanel.new(report, perfect, "Daily cleared!", _subtitle(), "CALENDAR")
		panel.next_pressed.connect(func() -> void: App.router.go(App.DAILY))
	else:
		var has_next := not _campaign.is_last(_level)
		panel = SolvedPanel.new(report, perfect, "Level %d cleared!" % (_level + 1), _subtitle(), "NEXT LEVEL" if has_next else "")
		panel.next_pressed.connect(func() -> void: App.router.go(App.PUZZLE, {"level": _level + 1, "pool": _pool}))
	panel.home_pressed.connect(func() -> void: App.router.go(App.VILLAGE))
	_open_sheet(panel, false)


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
	var task := WorkerThreadPool.add_task(func() -> void: found.append(service.peek(asked_for)))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_hint_busy = false
	if not is_inside_tree():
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
	var panel := OutOfLamps.new(App.wallet.lamps)
	panel.done.connect(func() -> void: _sheet.dismiss())
	panel.market_pressed.connect(func() -> void: App.router.go(App.MARKET))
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


func _title() -> String:
	return "Daily puzzle" if _daily else "Level %d" % (_level + 1)


func _subtitle() -> String:
	if _puzzle == null:
		return ""
	var grid := "%d×%d · %s" % [_puzzle.size, _puzzle.size, BAND_NAMES[clampi(_puzzle.band, 0, 4)]]
	if _puzzle.k > 1:
		grid += " · %d each" % _puzzle.k
	if _daily:
		var date := DailyPuzzles.date_of(_day)
		return "%s %d · %s" % [MONTHS[date.month - 1], date.day, grid]
	var district := App.district_of_pool(_pool)
	var place := district.name.trim_prefix("Mosswick ") if district != null else "Village"
	return "%s · Ch. %d · %s" % [place, _campaign.chapter_of(_level), grid]

extends Control
## The match, after the Royal Road design: a close button, the table's name
## and goal, and a menu at the top; the other players across the top, the
## one on turn standing on a panel of their colour; the board; quick chat
## (Hi, GG, Well played...); and the dock: whose turn it is, a turn timer
## ring and the gold dice tile you tap to roll. A tip line says what the roll
## means ("Move the highlighted pawn to capture Jade..."). If the timer runs
## out the computer plays that turn for you; Auto plays every turn.
## Listens to the GameSession, plays each animation with sound and vibration,
## then calls advance(). The person playing always sits bottom-left.

const COMPUTER_THINK := 0.5
const COMPUTER_SHAKE := 0.45
const AFTER_ROLL_PAUSE := 0.32
const SHAKE_THRESHOLD := 13.0  # m/s^2 change between frames
## Seconds a person has to roll or move before the computer plays for them.
const TURN_SECONDS := 20.0
const BOT_NAMES := {
	"GREEN": "Rohan", "YELLOW": "Priya", "BLUE": "Arjun", "RED": "Meera",
	"PURPLE": "Kabir", "ORANGE": "Diya", "PINK": "Ananya", "CYAN": "Vihaan",
}
## Quick chat: the chip's label, and the line it says.
const CHAT := [["HI", "Hi!"], ["GG", "Good game"], ["WP", "Well played"], ["!", "Wow!"], [":)", ":)"]]
const BOT_REPLIES := ["Hi!", "Good luck!", "GG", "Nice roll", ":)", "Watch out!"]

var _setup := MatchSetup.new()
var _session: GameSession
var _recorder: MatchRecorder
var _board: BoardSurface
var _dice: DiceView
var _seats := {}  # colour -> SeatTile
var _you := ""
var _choices: Array[Move] = []
var _last_accel := Vector3.ZERO
var _shake_cooldown := 0.0
var _over := false
## True for a Royal Road cup game, and the rival's name in it.
var _cup := false
var _rival := ""
var _turn := 0
var _last_turn_color := ""
## Auto: the computer rolls and moves for the person.
var _auto := false
var _timer := 0.0
var _timing := false
## True while a person on this phone is rolling or moving: the dice tile is gold.
var _human_turn := false

# The dock.
var _dock_avatar: Control
var _dock_name := ""
var _dock_tint := Color.WHITE
var _title: Label
var _sub: Label
var _ring: Control
var _dice_tile: Control
var _dice_caption: Label
var _tip: Label
var _tip_bar: Control
var _subtitle: Label


func setup(params: Dictionary) -> void:
	if params.has("setup"):
		_setup = params.setup
	_cup = params.get("cup", false)
	if _cup:
		_rival = App.cups.rival_name()


func _ready() -> void:
	_session = App.new_session(_setup)
	_you = _session.state.players[0].color
	_recorder = MatchRecorder.new(_session, _you)
	_build_layout()
	_session.turn_started.connect(_on_turn_started)
	_session.rolled.connect(_on_rolled)
	_session.choice_needed.connect(_on_choice_needed)
	_session.moved.connect(_on_moved)
	_session.turn_passed.connect(_on_turn_passed)
	_session.game_over.connect(_on_game_over)
	_board.show_state(_session.state)
	_refresh_seats(_session.state)
	# Let the layout settle so the dice can find its tile.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		_snap_dice()
		_session.start()


func go_back() -> void:
	if _over:
		App.router.go(App.BRACKET if _cup else App.HOME)
	else:
		_confirm_leave()


func _process(delta: float) -> void:
	if _timing and not _auto:
		_timer = maxf(0.0, _timer - delta)
		_ring.queue_redraw()
		if _timer <= 0.0:
			_timing = false
			_play_for_person()
	_shake_cooldown = maxf(0.0, _shake_cooldown - delta)
	if _dice == null or not _dice.interactive or not App.preferences.get_flag("shake_to_roll"):
		_last_accel = Vector3.ZERO
		return
	var accel := Input.get_accelerometer()
	if accel == Vector3.ZERO:
		return
	if _last_accel != Vector3.ZERO and (accel - _last_accel).length() > SHAKE_THRESHOLD and _shake_cooldown <= 0.0:
		_shake_cooldown = 1.0
		_dice.throw()
	_last_accel = accel


# ---------- session events ----------

func _on_turn_started(color: String) -> void:
	if color == _session.state.players[0].color and _last_turn_color != color:
		_turn += 1
		_subtitle.text = "Turn %d · %s" % [_turn, _goal_text()]
	_last_turn_color = color
	_set_active(color)
	_human_turn = _session.is_human_turn()
	if _session.is_human_turn():
		_dice.interactive = true
		_set_dock(color, "Your turn" if _is_you(color) else "%s's turn" % _name(color), "Roll the dice")
		_dice_caption.text = "TAP TO ROLL"
		_start_timer()
		App.feedback.turn()
		if _auto:
			_auto_roll()
		return
	_dice.interactive = false
	_set_dock(color, "%s's turn" % _name(color), "Thinking…")
	_dice_caption.text = _name(color).to_upper()
	await _pause(COMPUTER_THINK)
	if not is_inside_tree():
		return
	# The computer picks the dice up and shakes it before throwing, like a person.
	_dice.hold()
	App.feedback.dice_grab()
	await _pause(COMPUTER_SHAKE)
	if not is_inside_tree():
		return
	_dice.let_go()
	App.feedback.dice_release()
	_session.advance()


func _on_dice_pressed() -> void:
	App.feedback.dice_release()
	_dice.interactive = false
	_timing = false
	_ring.queue_redraw()
	_dice_tile.queue_redraw()
	_session.roll()


func _on_rolled(color: String, value: int) -> void:
	await _dice.roll_to(value)
	if not is_inside_tree():
		return
	_dice_caption.text = "BONUS ROLL" if value == 6 else "ROLLED %d" % value
	if value == 6:
		App.feedback.six()
		Motion.pop(_dice_tile, 1.08)
		if _session.state.consecutive_sixes >= GameEngine.MAX_CONSECUTIVE_SIXES:
			_set_tip("Three sixes in a row: the turn passes.")
		else:
			_set_tip("A six! Move, then roll again.")
	else:
		_set_tip("%s rolled %d." % ["You" if _is_you(color) else _name(color), value])
	await _pause(AFTER_ROLL_PAUSE)
	if is_inside_tree():
		_session.advance()


func _on_choice_needed(moves: Array[Move]) -> void:
	_choices = moves
	_board.show_choices(moves)
	var mover := GameEngine.controlled_color(_session.state)
	_set_dock(mover, "Your move" if _is_you(mover) else "%s's move" % _name(mover), "Select a pawn")
	_set_tip(_hint(moves))
	_start_timer()
	App.feedback.vibrate(12, 0.4)
	if _auto:
		_auto_choose()


## What the choices on the board mean, for the tip line.
func _hint(moves: Array[Move]) -> String:
	for move in moves:
		if not move.captured_ids.is_empty():
			var victim := _session.state.piece_by_id(move.captured_ids[0])
			return "Move the highlighted pawn to capture %s and earn another roll." % _name(victim.color)
	var finish := LudoBoard.finish_progress(_session.state.player_count())
	for move in moves:
		if move.to_progress == finish:
			return "One pawn can reach home with this roll."
	for move in moves:
		if move.from_progress == Piece.YARD:
			return "Bring a new pawn out, or move one already on the track."
	return "Tap a glowing pawn to move it."


func _on_piece_tapped(piece: Piece) -> void:
	for move in _choices:
		if move.from_progress == piece.progress:
			_choices = []
			_timing = false
			App.feedback.tap()
			_session.choose(move)
			return


func _on_moved(move: Move, before: GameState, after: GameState) -> void:
	await _board.animate_move(move, before, after)
	if not is_inside_tree():
		return
	_refresh_seats(after)
	var finish := LudoBoard.finish_progress(before.player_count())
	if not move.captured_ids.is_empty():
		var victim := before.piece_by_id(move.captured_ids[0])
		_set_tip("Captured %s! Roll again." % _name(victim.color))
		if _seats.has(victim.color) and not _session.controller_of(victim.color).is_human() and randf() < 0.6:
			_seats[victim.color].say(["Oh no!", "Hey!", "Not fair!"][randi() % 3])
	elif move.to_progress == finish and not after.finished:
		_set_tip("A pawn reached home! Roll again.")
	elif before.current_index == after.current_index and not after.finished:
		_set_tip("Bonus roll.")
	await _pause(0.12)
	if is_inside_tree():
		_session.advance()


func _on_turn_passed(color: String) -> void:
	_set_tip("%s had no move." % ("You" if _is_you(color) else _name(color)))


func _on_game_over(state: GameState) -> void:
	_over = true
	_timing = false
	_dice.interactive = false
	_board.active_color = ""
	var won := ProfileService.placement_of(state, _you) == 1
	_set_dock(state.winner, "%s won!" % ("You" if _is_you(state.winner) else _name(state.winner)), "Game over")
	if _setup.vs_computer:
		App.tournament.record_match(won)
	if _cup:
		App.cups.report(won)
	var xp_before := App.profiles.profile.pass_xp
	var reward := App.profiles.record_match(state, _you, _recorder.stats)
	var xp_after := App.profiles.profile.pass_xp
	if won or not _setup.vs_computer:
		App.feedback.win()
		var confetti := Confetti.new(size.x)
		add_child(confetti)
		confetti.position = Vector2(size.x / 2.0, -20)
	else:
		App.feedback.lose()
	await _pause(0.6)
	if not is_inside_tree():
		return
	var result := ResultPanel.new(state, _name, _tint, won and _setup.vs_computer, reward, xp_before, xp_after, "Continue" if _cup else "Play again", _recorder.stats, _you)
	if _cup:
		result.play_again.connect(func() -> void: App.router.go(App.BRACKET))
	else:
		result.play_again.connect(func() -> void: App.router.go(App.GAME, {"setup": _setup}))
	result.home.connect(func() -> void: App.router.go(App.HOME))
	add_child(result)


# ---------- auto, the timer and quick chat ----------

func _start_timer() -> void:
	_timer = TURN_SECONDS
	_timing = true


## The time ran out: the computer rolls or moves for the person this once.
func _play_for_person() -> void:
	if _dice.interactive:
		_dice.throw()
	elif not _choices.is_empty():
		var move := App.assist_strategy().select_move(_session.state, _choices)
		_choices = []
		_session.choose(move)


## Auto: throws the dice for the person after a short beat.
func _auto_roll() -> void:
	await _pause(0.45)
	if is_inside_tree() and _auto and _dice.interactive:
		_dice.throw()


## Auto: picks the move the computer would, after a short beat.
func _auto_choose() -> void:
	await _pause(0.4)
	if not is_inside_tree() or not _auto or _choices.is_empty():
		return
	var move := App.assist_strategy().select_move(_session.state, _choices)
	_choices = []
	_session.choose(move)


func _set_auto(on: bool) -> void:
	_auto = on
	_ring.queue_redraw()
	if _auto and _session.is_human_turn():
		if _dice.interactive:
			_auto_roll()
		elif not _choices.is_empty():
			_auto_choose()


func _chat(line: String) -> void:
	App.feedback.tap()
	_say_from_dock(line)
	# Someone at the table may answer.
	var bots := _seats.keys().filter(func(c: String) -> bool: return not _session.controller_of(c).is_human())
	if bots.is_empty() or randf() > 0.7:
		return
	await _pause(randf_range(0.8, 1.6))
	if is_inside_tree():
		_seats[bots[randi() % bots.size()]].say(BOT_REPLIES[randi() % BOT_REPLIES.size()])


func _say_from_dock(line: String) -> void:
	var bubble := PanelContainer.new()
	var box := UiTheme.card(Color.WHITE, UiTheme.PILL, 6, Color.TRANSPARENT)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	bubble.add_theme_stylebox_override("panel", box)
	bubble.add_child(UiTheme.label(line, 19, Color("#1f2a23"), 800))
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble)
	var from := _dock_avatar.global_position - global_position + Vector2(0, -20)
	bubble.position = from
	bubble.modulate.a = 0.0
	var tween := bubble.create_tween()
	tween.tween_property(bubble, "modulate:a", 1.0, 0.15)
	tween.parallel().tween_property(bubble, "position:y", from.y - 46, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.6)
	tween.tween_property(bubble, "modulate:a", 0.0, 0.3)
	tween.tween_callback(bubble.queue_free)


# ---------- helpers ----------

func _is_you(color: String) -> bool:
	return _setup.vs_computer and color == _you


func _name(color: String) -> String:
	if _cup and color != _you:
		return _rival
	var index := _session.state.players.map(func(p: Player) -> String: return p.color).find(color)
	if index >= 0 and index < _setup.names.size() and _setup.names[index] != "":
		return _setup.names[index]
	if _setup.vs_computer:
		return "You" if color == _you else BOT_NAMES.get(color, Palette.seat_name(color))
	return _board.seat_name(color)


## A name for the dock and seats: the player's own name instead of "You".
func _display_name(color: String) -> String:
	return App.profiles.profile.name if _is_you(color) else _name(color)


func _tint(color: String) -> Color:
	return _board.seat_color(color)


func _pause(seconds: float) -> Signal:
	return get_tree().create_timer(seconds).timeout


func _goal_text() -> String:
	if _cup:
		return "Cup game"
	return GameVariant.INFO[_setup.variant].description.trim_suffix(".")


func _set_active(color: String) -> void:
	_board.active_color = color
	for seat: String in _seats:
		_seats[seat].set_active(seat == color)


func _set_dock(color: String, heading: String, hint: String) -> void:
	_dock_name = _display_name(color)
	_dock_tint = _tint(color)
	_dock_avatar.queue_redraw()
	_title.text = heading
	_sub.text = hint
	_dice_tile.queue_redraw()


func _set_tip(text: String) -> void:
	_tip.text = text
	Motion.pop(_tip_bar, 1.03)


func _refresh_seats(state: GameState) -> void:
	var count := state.player_count()
	for i in count:
		var player := state.players[i]
		var seat: SeatTile = _seats.get(player.color)
		if seat != null:
			seat.show_progress(player.coins_home(count), state.goal, state.scores[i] if GameVariant.is_points(state) else -1)


## The dice rests in the middle of the gold tile.
func _snap_dice() -> void:
	if _dice != null and _dice_tile != null:
		var tile := _dice_tile.get_global_rect()
		_dice.position = tile.get_center() - global_position - _dice.size * _dice.scale / 2.0 - Vector2(0, 14)


# ---------- layout ----------

func _build_layout() -> void:
	var table_id := App.profiles.profile.table
	var diorama := TableCatalog.create_board(table_id, _session.state.player_count())
	if diorama != null:
		add_child(diorama)
	else:
		add_child(EmeraldBackdrop.new(Vector2(0.5, 0.45), true))
	var column := ScreenKit.page(self, 22, 12, 14)
	column.add_theme_constant_override("separation", 10)
	column.add_child(_top_bar())

	_board = diorama if diorama != null else BoardView.new()
	_board.board_id = App.profiles.profile.board
	_board.speed = 1.7 if App.preferences.get_flag("fast_moves") else 1.0
	# Turn the board so the person on this phone sits bottom-left.
	_board.face(_you, _session.state.player_count())
	_board.piece_tapped.connect(_on_piece_tapped)
	_board.hopped.connect(func() -> void: App.feedback.step())
	_board.coin_entered.connect(func(_c: String) -> void: App.feedback.enter())
	_board.coin_captured.connect(func(_at: Vector2) -> void: App.feedback.capture())
	_board.coin_home.connect(func(_c: String, _at: Vector2) -> void: App.feedback.home())

	column.add_child(_seat_row())
	var board_box := AspectRatioContainer.new()
	board_box.ratio = 1.0
	board_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if diorama != null:
		var slot := Control.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_box.add_child(slot)
		slot.resized.connect(func() -> void: diorama.fit_to(Rect2(slot.global_position - diorama.global_position, slot.size)))
		# The board lies behind the layout: let taps fall through to it.
		for control: Control in [column.get_parent(), column, board_box]:
			control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		board_box.add_child(_board)
	column.add_child(board_box)
	column.add_child(_chat_row())
	column.add_child(_dock())
	column.add_child(_tip_line())

	# The 3D view is half again larger than the dice needs, so the throw's high
	# bounces never clip; only the dice itself takes taps.
	_dice = DiceView.new(140, 1.5)
	_dice.skin = App.profiles.profile.dice
	_dice.style = _board.dice_style()
	_dice.size = Vector2(210, 210)
	_dice.grabbed.connect(func() -> void: App.feedback.dice_grab())
	_dice.pressed.connect(_on_dice_pressed)
	_dice.bounced.connect(func(strength: float) -> void: App.feedback.dice_hit(strength))
	add_child(_dice)
	_dice.position = Vector2(-300, size.y / 2.0)
	resized.connect(func() -> void: _snap_dice.call_deferred())


func _top_bar() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var close := Kit.header_button("close", true)
	close.pressed.connect(go_back)
	row.add_child(close)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_theme_constant_override("separation", 0)
	var mode: String = "Cup game" if _cup else GameVariant.INFO[_setup.variant].title.split(":")[0]
	var where: String = Cups.hall(App.cups.bracket.hall_id).name if _cup else "Free table"
	var top := Kit.caps("%s · %s" % [mode, where], Palette.GOLD, 14)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titles.add_child(top)
	_subtitle = Kit.body(_goal_text(), 18, Color(1, 1, 1, 0.75))
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titles.add_child(_subtitle)
	row.add_child(titles)
	var more := Kit.header_button("more", true)
	more.pressed.connect(_open_menu)
	row.add_child(more)
	return row


## The other players across the top (everyone, in pass and play).
func _seat_row() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22 if _session.state.player_count() <= 4 else 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for player in _session.state.players:
		if _setup.vs_computer and player.color == _you:
			continue
		var seat := SeatTile.new(player.color, _tint(player.color), _display_name(player.color))
		if _session.state.player_count() > 4:
			seat.custom_minimum_size.x = 104
		_seats[player.color] = seat
		row.add_child(seat)
	return row


func _chat_row() -> Control:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(0, 0, 0, 0.28), 24, 0, Color(1, 1, 1, 0.08))
	box.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", box)
	center.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	for chat in CHAT:
		var chip := PressButton.new(chat[0], "ghost", "", 52, 17)
		chip.custom_minimum_size.x = 66
		chip.radius = 14.0
		chip.set_kind("ghost")
		var line: String = chat[1]
		chip.pressed.connect(func() -> void: _chat(line))
		row.add_child(chip)
	return center


## The dock: the player on turn, the timer ring and the gold dice tile.
func _dock() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(0.05, 0.12, 0.08, 0.82), 32, 12, Color(1, 1, 1, 0.1))
	box.content_margin_left = 18
	box.content_margin_right = 16
	box.content_margin_top = 14
	box.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	_dock_avatar = Control.new()
	_dock_avatar.custom_minimum_size = Vector2(76, 76)
	_dock_avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dock_avatar.draw.connect(func() -> void:
		var rect := Rect2(Vector2.ZERO, _dock_avatar.size)
		Smooth.rounded_rect(_dock_avatar, rect, 22, _dock_tint)
		Smooth.rounded_rect(_dock_avatar, rect.grow(-4), 19, Palette.avatar_color(_dock_name))
		ScreenKit.centered_text(_dock_avatar, Kit.initials(_dock_name), rect.get_center(), 23, Color.WHITE, UiTheme.font(800))
	)
	row.add_child(_dock_avatar)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	_title = UiTheme.label("", UiTheme.BODY - 1, Color.WHITE, 700)
	_title.clip_text = true
	texts.add_child(_title)
	_sub = Kit.body("", 19, Color(1, 1, 1, 0.65))
	texts.add_child(_sub)
	_ring = Control.new()
	_ring.custom_minimum_size = Vector2(76, 76)
	_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ring.draw.connect(func() -> void:
		var c := _ring.size / 2.0
		Smooth.ring(_ring, c, 30, 5, Color(1, 1, 1, 0.12))
		if _timing and not _auto:
			var share := _timer / TURN_SECONDS
			var tint := Palette.GOLD if _timer > 5.0 else Palette.DANGER
			_ring.draw_arc(c, 30, -PI / 2.0, -PI / 2.0 + TAU * share, 48, tint, 5, true)
			ScreenKit.centered_text(_ring, str(ceili(_timer)), c, 22, Color.WHITE, UiTheme.font(800))
		elif _auto:
			ScreenKit.centered_text(_ring, "AUTO", c, 14, Palette.GOLD, UiTheme.font(800))
	)
	row.add_child(_ring)
	_dice_tile = Control.new()
	_dice_tile.custom_minimum_size = Vector2(150, 150)
	_dice_tile.mouse_filter = Control.MOUSE_FILTER_STOP
	_dice_tile.draw.connect(func() -> void:
		var rect := Rect2(Vector2.ZERO, _dice_tile.size)
		var live := _human_turn and not _over
		Smooth.rounded_rect(_dice_tile, Rect2(rect.position + Vector2(0, 5), rect.size), 30, Palette.GOLD_DEEP if live else Color(0, 0, 0, 0.3))
		Smooth.rounded_rect(_dice_tile, rect, 30, Palette.GOLD if live else Color(1, 1, 1, 0.08))
		Smooth.rounded_rect(_dice_tile, Rect2(rect.position + Vector2(10, 8), Vector2(rect.size.x - 20, 40)), 18, Color(1, 1, 1, 0.18 if live else 0.04))
	)
	_dice_tile.gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT and _dice.interactive:
			_dice.throw()
	)
	_dice_tile.resized.connect(func() -> void:
		_dice_tile.pivot_offset = _dice_tile.size / 2.0
		_snap_dice.call_deferred()
	)
	row.add_child(_dice_tile)
	_dice_caption = Kit.caps("", Palette.ON_GOLD, 12)
	_dice_tile.draw.connect(func() -> void: _dice_caption.add_theme_color_override("font_color", Palette.ON_GOLD if _human_turn and not _over else Color(1, 1, 1, 0.6)))
	_dice_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dice_caption.offset_top = -30
	_dice_caption.offset_bottom = -10
	_dice_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dice_tile.add_child(_dice_caption)
	return panel


func _tip_line() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(0, 0, 0, 0.22), 22, 0, Color(1, 1, 1, 0.06))
	box.content_margin_left = 16
	box.content_margin_right = 18
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var info := Icon.new("info", 34, Color(1, 1, 1, 0.65))
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	_tip = Kit.body("Good luck! Roll a six to bring a pawn out.", 19, Color(1, 1, 1, 0.75), true)
	_tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_tip)
	_tip_bar = panel
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size / 2.0)
	return panel


# ---------- the menu and leaving ----------

func _open_menu() -> void:
	var sheet := Sheet.new("Table")
	var info: Dictionary = GameVariant.INFO[_setup.variant]
	var rows := [
		["play", "Auto play", "The computer plays your turns · %s" % ("On" if _auto else "Off"), func() -> void:
			_set_auto(not _auto)
			ScreenKit.toast(self, "Auto play %s" % ("on" if _auto else "off"), "play")],
		["sound", "Sound", "On" if App.preferences.get_flag("sound") else "Off", func() -> void:
			App.preferences.set_flag("sound", not App.preferences.get_flag("sound"))],
		["info", "How to play", "Rules for this table", func() -> void:
			Sheet.text_page(self, info.title, [["Goal", info.description], ["Turns", "Roll a six to bring a pawn out and roll again. Captures and pawns reaching home also earn a roll. You have %d seconds each turn." % int(TURN_SECONDS)]])],
		["close", "Leave table", "Your progress in this game is lost", go_back],
	]
	for spec in rows:
		var row := Kit.row(spec[0], Palette.BRAND if spec[0] != "close" else Palette.DANGER, spec[1], spec[2])
		var action: Callable = spec[3]
		row.pressed.connect(func() -> void:
			sheet.close()
			action.call()
		)
		sheet.add(row)
	add_child(sheet)


func _confirm_leave() -> void:
	if _cup:
		_confirm("Leave this cup game?", "Leaving counts as a loss in the cup.", func() -> void:
			App.cups.report(false)
			App.router.go(App.BRACKET)
		)
		return
	_confirm("Leave this match?", "Your progress in this game will be lost.", func() -> void: App.router.go(App.HOME))


func _confirm(question: String, detail: String, on_leave: Callable) -> void:
	var sheet := Sheet.new(question)
	sheet.add(Kit.body(detail, 22, Palette.SUBTLE, true))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	var leave := CtaButton.new("Leave", "outline", false, 88)
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.pressed.connect(on_leave)
	buttons.add_child(leave)
	var stay := CtaButton.new("Keep playing", "secondary", false, 88)
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay.pressed.connect(sheet.close)
	buttons.add_child(stay)
	sheet.add(buttons)
	add_child(sheet)

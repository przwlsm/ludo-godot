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
var _title: Label
var _sub: Label
var _ring: Control
var _dice_tile: Control
var _dice_caption: Label
var _tip: Label
var _tip_bar: Control
var _subtitle: Label
var _roll: PressButton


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
	var reward := App.profiles.record_match(state, _you, _recorder.stats, _setup.vs_computer)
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
	_dock_avatar.queue_redraw()
	_title.text = heading.to_upper()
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
	var column := ScreenKit.page(self, 30, 12, 14)
	column.add_theme_constant_override("separation", 12)
	column.add_child(_top_bar())
	column.add_child(_info_row())
	column.add_child(_rule_pill())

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

	var seat_rows := _seat_rows()
	column.add_child(seat_rows[0])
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
	column.add_child(seat_rows[1])
	column.add_child(_timer_bar())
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
	var row := Kit.hbox(15)
	var back := ScreenKit.icon_button("arrow_back_ios_new", 81)
	back.set_kind("icon")
	back.pressed.connect(go_back)
	row.add_child(back)
	var mode: String = "Cup game" if _cup else GameVariant.INFO[_setup.variant].title.split(":")[0]
	var where: String = Cups.hall(App.cups.bracket.hall_id).name if _cup else ("Vs computer" if _setup.vs_computer else "Pass & play")
	var title := Royal.caps("%s · %s" % [mode, where], UiTheme.HEAD_SM, Palette.ON_SURFACE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(title)
	var more := ScreenKit.icon_button("more_horiz", 70)
	more.set_kind("icon")
	more.pressed.connect(_open_menu)
	row.add_child(more)
	return row


## The table bar: the rule, the number of players, and what a win pays.
func _info_row() -> Control:
	var row := Kit.hbox(15)
	var rule: String = GameVariant.INFO[_setup.variant].title.split(":")[0]
	row.add_child(Royal.tag(rule, Palette.HIGH, Palette.ON_SURFACE, UiTheme.LABEL_SM, "tag"))
	row.add_child(Royal.tag("%dP" % _session.state.player_count(), Color(Palette.TERTIARY_C, 0.3), Palette.TERTIARY))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	# Pass and play pays nothing, so it shows no prize.
	if _cup or _setup.vs_computer:
		var prize: int = Cups.hall(App.cups.bracket.hall_id).prize if _cup else OfflineReward.WIN_COINS
		var pot := Royal.tag("Win: %s" % CurrencyChip.format(prize), Palette.HIGH, Palette.SECONDARY_C, UiTheme.LABEL_MD, "monetization_on", false)
		row.add_child(pot)
	return row


## The goal of this table, updated with the turn count.
func _rule_pill() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.CONTAINER, 0.7), UiTheme.PILL, 0)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", box)
	_subtitle = Royal.text(_goal_text(), UiTheme.BODY_SM, Palette.ON_SURFACE)
	_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(Royal.icon_label("verified", _subtitle, Palette.SECONDARY, 26, true, 7))
	return panel


## The players around the board, as pods in the corners where their yards
## are drawn: the two top corners above the board, the two bottom ones below
## it (an empty corner stays empty). Past four seats they simply share the rows.
func _seat_rows() -> Array[Control]:
	var players := _session.state.players
	# Corners: 0 top-left, 1 top-right, 2 bottom-right, 3 bottom-left.
	var slots: Array = [null, null, null, null]
	if players.size() <= 4:
		for player in players:
			slots[_board.corner_of(player.color)] = player
	var rows: Array[Control] = []
	for corners: Array in [[0, 1], [3, 2]]:
		var row := Kit.hbox(15, true)
		rows.append(row)
		for corner: int in corners:
			var player: Player = slots[corner]
			if player == null:
				var gap := Control.new()
				gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(gap)
				continue
			row.add_child(_pod(player, corner == 1 or corner == 2))
	if players.size() > 4:
		var half := ceili(players.size() / 2.0)
		for i in players.size():
			rows[0 if i < half else 1].add_child(_pod(players[i], false))
	return rows


func _pod(player: Player, right: bool) -> SeatTile:
	var players := _session.state.players
	var you := _setup.vs_computer and player == players[0]
	var badge := "P%d" % (players.find(player) + 1)
	if _setup.vs_computer:
		badge = "YOU" if you else "AI"
	var seat := SeatTile.new(player.color, _tint(player.color), _display_name(player.color), badge, you, right)
	_seats[player.color] = seat
	return seat


## The turn timer as a bar running from gold to red, with the seconds left and
## whose turn it is.
func _timer_bar() -> Control:
	var column := Kit.vbox(7, true)
	_ring = Control.new()
	_ring.custom_minimum_size = Vector2(0, 15)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_ring)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var seconds := Royal.head("", UiTheme.LABEL_SM, Palette.SECONDARY_C, 800)
	seconds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(Royal.icon_label("timer", seconds, Palette.SECONDARY_C, 26))
	(row.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = Royal.caps("", UiTheme.LABEL_SM, Palette.TERTIARY)
	row.add_child(_title)
	_ring.draw.connect(func() -> void:
		var track := Rect2(Vector2.ZERO, _ring.size)
		Smooth.rounded_rect(_ring, track, track.size.y / 2.0, Palette.LOWEST)
		var share := (_timer / TURN_SECONDS) if _timing and not _auto else (1.0 if _auto else 0.0)
		if share > 0.0:
			var inner := track.grow(-2)
			var w := maxf(inner.size.y, inner.size.x * share)
			var fill := Rect2(inner.position, Vector2(w, inner.size.y))
			Textures.draw_at(_ring, Textures.soft(), fill.end - Vector2(0, fill.size.y / 2.0), 24.0, Color(Palette.SECONDARY_C, 0.5))
			var a := Palette.SECONDARY_C
			var b := Palette.TERTIARY if share > 0.35 else Palette.ERROR
			_ring.draw_polygon(PackedVector2Array([fill.position, Vector2(fill.end.x, fill.position.y), fill.end, Vector2(fill.position.x, fill.end.y)]),
				PackedColorArray([a, b, b, a]))
		if _auto:
			seconds.text = "Auto play"
		elif _timing:
			seconds.text = "%ds Remaining" % ceili(_timer)
		else:
			seconds.text = "Waiting"
	)
	return column


## The dock: quick chat on the left, the gold dice tray and the ROLL! button.
func _dock() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Palette.LOW, 44, 16)
	box.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", box)
	var row := Kit.hbox(15)
	panel.add_child(row)
	var chats := Kit.hbox(11)
	chats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(chats)
	for chat in CHAT.slice(0, 3):
		var chip := PressButton.new(chat[0], "quiet", "", 74, 20)
		chip.custom_minimum_size.x = 74
		chip.radius = 37.0
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.set_kind("quiet")
		var line: String = chat[1]
		chip.pressed.connect(func() -> void: _chat(line))
		chats.add_child(chip)
	_dice_tile = Control.new()
	_dice_tile.custom_minimum_size = Vector2(130, 130)
	_dice_tile.mouse_filter = Control.MOUSE_FILTER_STOP
	_dice_tile.draw.connect(func() -> void:
		var rect := Rect2(Vector2.ZERO, _dice_tile.size - Vector2(0, 10))
		var live := _human_turn and not _over
		# A gold jewel tray on its brown shelf when it is yours to roll.
		if live:
			Textures.draw_at(_dice_tile, Textures.soft(), rect.get_center() + Vector2(0, 14), rect.size.x * 0.9, Color(Palette.SECONDARY_C, 0.45))
		Smooth.rounded_rect(_dice_tile, Rect2(rect.position + Vector2(0, 10), rect.size), 30, Color("#8c3800") if live else Palette.LOWEST)
		Smooth.rounded_rect(_dice_tile, rect, 30, Palette.SECONDARY_C if live else Palette.HIGH)
		Smooth.rounded_rect(_dice_tile, rect.grow(-7), 24, Color("#1a0e00") if live else Palette.CONTAINER)
		if _roll != null:
			_roll.set_enabled(live and _dice.interactive)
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
	_dice_caption = Royal.caps("", 15, Palette.ON_SECONDARY_C)
	_dice_caption.visible = false
	_dice_tile.add_child(_dice_caption)
	_roll = PressButton.new("ROLL!", "primary", "casino", 96, UiTheme.HEAD_SM)
	_roll.radius = 30.0
	_roll.set_kind("primary")
	_roll.custom_minimum_size.x = 200
	_roll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_roll.pressed.connect(func() -> void:
		if _dice.interactive:
			_dice.throw()
	)
	row.add_child(_roll)
	# Chat lines float up from the dice tray.
	_dock_avatar = _dice_tile
	_sub = Royal.text("", UiTheme.BODY_SM)
	_sub.visible = false
	panel.add_child(_sub)
	return panel


func _tip_line() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(0, 0, 0, 0.22), 22, 0, Color(1, 1, 1, 0.06))
	box.content_margin_left = 16
	box.content_margin_right = 18
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", box)
	var row := Kit.hbox(14)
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
		["music", "Music", "On" if App.preferences.get_flag("music") else "Off", func() -> void:
			App.preferences.set_flag("music", not App.preferences.get_flag("music"))
			ScreenKit.toast(self, "Music %s" % ("on" if App.preferences.get_flag("music") else "off"), "music")],
		["sound", "Sound", "On" if App.preferences.get_flag("sound") else "Off", func() -> void:
			App.preferences.set_flag("sound", not App.preferences.get_flag("sound"))
			ScreenKit.toast(self, "Sound %s" % ("on" if App.preferences.get_flag("sound") else "off"), "sound")],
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
	var buttons := Kit.hbox(14)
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

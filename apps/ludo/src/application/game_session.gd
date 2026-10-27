class_name GameSession
extends RefCounted
## Runs one match: pairs the immutable GameState with who controls each seat.
##
## The session never waits on its own. It emits a signal, the screen plays its
## animation, then calls advance() to move on. That keeps timing in the screen and
## rules out of it.
##
##   turn_started -> (computer: advance() rolls / person: roll())
##   rolled       -> advance() -> no moves: turn_passed, next turn_started
##                              one choice / computer: moved
##                              person with choices: choice_needed -> choose()
##   moved        -> advance() -> turn_started or game_over

signal turn_started(color: String)
signal rolled(color: String, value: int)
signal choice_needed(moves: Array[Move])
signal moved(move: Move, before: GameState, after: GameState)
signal turn_passed(color: String)
signal game_over(state: GameState)

enum Phase { READY, ROLL, ROLLED, CHOOSING, MOVED, OVER }

var state: GameState
var phase := Phase.READY

var _controllers: Dictionary  # colour -> PlayerController
var _random: RandomProvider
var _pending: Array[Move] = []


func _init(initial: GameState, controllers: Dictionary, random: RandomProvider) -> void:
	state = initial
	_controllers = controllers
	_random = random


func start() -> void:
	_begin_turn()


func current_color() -> String:
	return state.current_player().color


func controller_of(color: String) -> PlayerController:
	return _controllers[color]


func is_human_turn() -> bool:
	return controller_of(current_color()).is_human()


## Rolls for the player on turn. The screen calls this when a person taps the dice.
func roll() -> void:
	if phase != Phase.ROLL:
		return
	var next := GameEngine.roll_dice(state, _random)
	if next == null:
		return
	state = next
	phase = Phase.ROLLED
	rolled.emit(current_color(), state.last_roll)


## A person's choice. Returns false if the move is not one of the offered choices.
func choose(move: Move) -> bool:
	if phase != Phase.CHOOSING or not _pending.has(move):
		return false
	_pending.clear()
	_play(move)
	return true


## Moves the match on after the screen has finished showing the last event.
func advance() -> void:
	match phase:
		Phase.ROLL:
			if not is_human_turn():
				roll()
		Phase.ROLLED:
			_resolve_roll()
		Phase.MOVED:
			_begin_turn()


func _resolve_roll() -> void:
	var moves := GameEngine.valid_moves(state)
	if moves.is_empty():
		var color := current_color()
		state = GameEngine.end_turn_without_move(state)
		turn_passed.emit(color)
		_begin_turn()
		return

	var choices := MoveValidator.distinct_moves(moves)
	if choices.size() == 1:
		_play(choices[0])
	elif is_human_turn():
		_pending = choices
		phase = Phase.CHOOSING
		choice_needed.emit(choices)
	else:
		_play(controller_of(current_color()).select_move(state, choices))


func _play(move: Move) -> void:
	var after := GameEngine.apply_move(state, move)
	if after == null:
		push_error("Rejected illegal move for %s" % move.piece_id)
		return
	var before := state
	state = after
	phase = Phase.MOVED
	moved.emit(move, before, after)


func _begin_turn() -> void:
	if state.finished:
		phase = Phase.OVER
		game_over.emit(state)
		return
	phase = Phase.ROLL
	turn_started.emit(current_color())

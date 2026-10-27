class_name BoardSurface
extends Control
## What the game screen needs from a board, whatever draws it: the flat 2D
## board (BoardView) or a themed 3D diorama (Board3DView). Shows a GameState,
## lights the playable coins, animates moves, and reports taps. Boards only
## read GameState; they never change the rules.

signal piece_tapped(piece: Piece)
## A coin landed on the next square of its walk.
signal hopped
signal coin_entered(color: String)
signal coin_captured(at: Vector2)
signal coin_home(color: String, at: Vector2)

## The board cosmetic (tile and seat colours).
var board_id := Cosmetics.DEFAULT_BOARD
## Animation speed: 1 is normal, higher is faster.
var speed := 1.0
## The colour on turn; its yard glows.
var active_color := ""
## Round tables turn by any angle (radians) instead of quarter turns.
var turn_angle := 0.0


func show_state(_state: GameState) -> void:
	pass


func show_choices(_moves: Array[Move]) -> void:
	pass


func clear_choices() -> void:
	pass


## Hops the coin along its path and knocks captured coins home. Await it.
func animate_move(_move: Move, _before: GameState, _after: GameState) -> void:
	pass


## Turns the board so `color`'s yard sits at the bottom-left.
func face(_color: String, _count: int) -> void:
	pass


## Frames the board into `rect` (this control's coordinates). Boards that fill
## the screen behind the layout use it; others ignore it.
func fit_to(_rect: Rect2) -> void:
	pass


## The colour a seat is drawn in on this board.
func seat_color(color: String) -> Color:
	return BoardThemes.seat(board_id, color)


## What a seat is called on this board ("Red", "Blue", ...).
func seat_name(color: String) -> String:
	return Palette.seat_name(color)


## The dice style this board wants ("" for the player's own dice skin).
func dice_style() -> String:
	return ""


## The seat whose portrait stands for `color` on this board.
func portrait_seat(color: String) -> String:
	return color


## Screen corner (0 top-left, 1 top-right, 2 bottom-right, 3 bottom-left) where
## `color`'s yard is drawn, on the four-seat board.
func corner_of(_color: String) -> int:
	return 0

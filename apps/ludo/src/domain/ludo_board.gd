class_name LudoBoard
## Track geometry in progress terms. A piece only knows how far it has travelled;
## this file turns that into track squares. It is the only rules file that changes
## if the track changes.

## Squares on the shared track for up to four players.
const TRACK_LENGTH := 52
## Entry squares are this far apart.
const ENTRY_SPACING := 13
## The "star" safe square sits this many steps after each entry square.
const STAR_OFFSET := 8
## Squares in each player's private home column before the finish.
const HOME_COLUMN_LENGTH := 5


static func track_length(player_count: int = 4) -> int:
	return player_count * ENTRY_SPACING if player_count > 4 else TRACK_LENGTH


## Progress value of a piece that has finished.
static func finish_progress(player_count: int = 4) -> int:
	return track_length(player_count) + HOME_COLUMN_LENGTH


## A colour's entry square on the shared track.
static func entry_square(color: String) -> int:
	return PlayerColors.ALL.find(color) * ENTRY_SPACING


## Shared-track square for a progress value, or -1 when the piece is in the yard,
## in its home column, or finished.
static func track_square(color: String, progress: int, player_count: int = 4) -> int:
	var length := track_length(player_count)
	if progress < 1 or progress >= length:
		return -1
	return (entry_square(color) + progress - 1) % length


## Step in the home column (1 to 5), or 0 when the piece is not in its home column.
static func home_step(progress: int, player_count: int = 4) -> int:
	var length := track_length(player_count)
	if progress < length or progress >= finish_progress(player_count):
		return 0
	return progress - length + 1


## Safe squares never allow captures: every entry square, plus the star square
## STAR_OFFSET steps after each entry.
static func is_safe_square(square: int, player_count: int = 4) -> bool:
	var colors: Array = PlayerColors.ALL.slice(0, player_count) if player_count > 4 else PlayerColors.CLASSIC
	var length := track_length(player_count)
	for color in colors:
		var entry := entry_square(color)
		if square == entry or square == (entry + STAR_OFFSET) % length:
			return true
	return false

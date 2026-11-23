class_name BoardSpeech
## What a screen reader says for the board and each tile, so a blind or
## low-vision player can solve by ear: position, patch (with its pattern name
## when patterns are on), what the tile holds, and any rule break or hint.


static func board(puzzle: Puzzle) -> String:
	return "Puzzle board, %d by %d. %d %s in every row, column and patch; none may touch." % [
		puzzle.size, puzzle.size, puzzle.k, "piece" if puzzle.k == 1 else "pieces"]


static func cell(state: BoardState, cell_index: int, noun: String, patterns: bool, conflict: bool, target: bool) -> String:
	var puzzle := state.puzzle
	var region := puzzle.region_of(cell_index)
	var patch := "patch %d" % (region + 1)
	if patterns:
		patch += ", %s" % RegionPatterns.NAMES[region % RegionPatterns.COUNT]
	var holds := "empty"
	match state.at(cell_index):
		CellState.MARK:
			holds = "leaf"
		CellState.PIECE:
			holds = noun
	var text := "Row %d, column %d, %s: %s" % [puzzle.row_of(cell_index) + 1, puzzle.column_of(cell_index) + 1, patch, holds]
	if conflict:
		text += ", breaks a rule"
	if target:
		text += ", hint"
	return text

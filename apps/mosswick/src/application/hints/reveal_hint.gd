class_name RevealHint
extends HintStrategy
## Last resort: show one missing piece of the solution. Shipped puzzles are
## graded solvable, so this only runs if a deduction is ever missing.


func find(state: BoardState) -> Hint:
	for cell in state.puzzle.solution:
		if not state.is_piece(cell):
			var hint := Hint.new(Hint.REVEAL)
			hint.place = PackedInt32Array([cell])
			hint.focus.append(state.puzzle.units_of(cell)[2])
			return hint
	return null

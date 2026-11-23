class_name MistakeHint
extends HintStrategy
## First, point out pieces and leaves that disagree with the solution, so a
## hint never builds on a wrong move (spec §4).


func find(state: BoardState) -> Hint:
	var wrong := Rules.mistakes(state)
	if wrong.is_empty():
		return null
	var hint := Hint.new(Hint.MISTAKE)
	hint.remove = wrong
	return hint

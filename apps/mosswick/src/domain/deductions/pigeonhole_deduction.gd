class_name PigeonholeDeduction
extends Deduction
## Tier 3: if some regions together can only use the same number of rows (or
## columns) and need exactly what those lines need, those lines are used up by
## them, so every other open cell in those lines is out. The reverse holds for
## lines confined to as many regions.


func id() -> String:
	return "pigeonhole"


func tier() -> int:
	return HARD


func find(state: BoardState) -> DeductionStep:
	var puzzle := state.puzzle
	for lines in [puzzle.rows(), puzzle.columns()]:
		var step := _search(state, puzzle.region_units(), lines)
		if step != null:
			return step
		step = _search(state, lines, puzzle.region_units())
		if step != null:
			return step
	return null


## Groups of 2 .. n-1 `inners` whose open cells fit in as many `outers`.
func _search(state: BoardState, inners: Array, outers: Array) -> DeductionStep:
	var n := inners.size()
	var spans: Array[int] = []  # bitmask of outers each inner touches
	var needs: Array[int] = []
	for inner: PuzzleUnit in inners:
		spans.append(_span(state, inner, outers))
		needs.append(state.need(inner))
	for subset in range(1, 1 << n):
		var members := _bits(subset)
		if members < 2 or members >= n:
			continue
		var span := 0
		var inner_need := 0
		var usable := true
		for i in n:
			if subset & (1 << i):
				if needs[i] <= 0:
					usable = false
					break
				span |= spans[i]
				inner_need += needs[i]
		if not usable or _bits(span) != members:
			continue
		var outer_need := 0
		for j in outers.size():
			if span & (1 << j):
				outer_need += state.need(outers[j])
		if inner_need != outer_need:
			continue
		var step := _rule_out(state, inners, outers, subset, span)
		if step != null:
			return step
	return null


func _rule_out(state: BoardState, inners: Array, outers: Array, subset: int, span: int) -> DeductionStep:
	var inside := {}
	var focus: Array[PuzzleUnit] = []
	for i in inners.size():
		if subset & (1 << i):
			focus.append(inners[i])
			for cell in inners[i].cells:
				inside[cell] = true
	var out := PackedInt32Array()
	for j in outers.size():
		if span & (1 << j):
			focus.append(outers[j])
			for cell in state.empties(outers[j]):
				if not inside.has(cell):
					out.append(cell)
	if out.is_empty():
		return null
	return _step(PackedInt32Array(), out, focus)


func _span(state: BoardState, inner: PuzzleUnit, outers: Array) -> int:
	var mask := 0
	for cell in state.empties(inner):
		for j in outers.size():
			if outers[j].has(cell):
				mask |= 1 << j
	return mask


func _bits(mask: int) -> int:
	var n := 0
	while mask:
		mask &= mask - 1
		n += 1
	return n

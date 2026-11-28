class_name Techniques
extends RefCounted
## Barnaby's book of techniques: the first time a hint explains a kind of
## reasoning, the page for it is written with the board it was learned on, so
## the Journal can show the same moment again. Pages are save data, so each
## is checked on load: a known technique, a valid puzzle, a board that fits it.

signal learned(id: String)

const KEY := "techniques"
## In the order the book lists them, easiest first.
const IDS := ["neighbours", "full_unit", "last_space", "confined", "would_empty", "pigeonhole", "chain"]
const MAX_LINE := 400

var _store: KeyValueStore
var _clock: Clock
var _pages := {}  # id -> {"puzzle": codec line, "cells": "0120...", "at": unix}


func _init(store: KeyValueStore, clock: Clock) -> void:
	_store = store
	_clock = clock
	var saved := store.load_dict(KEY)
	for id: String in IDS:
		var page: Variant = saved.get(id)
		if page is Dictionary and _example_of(page) != null:
			_pages[id] = {"puzzle": page.puzzle, "cells": page.cells, "at": SafeRead.int_in(page, "at", 0, 0, 1 << 40)}


func is_learned(id: String) -> bool:
	return _pages.has(id)


func learned_count() -> int:
	return _pages.size()


## Writes the page for a hint's technique, the first time. True when new.
func learn(hint: Hint, state: BoardState) -> bool:
	if hint == null or state == null or hint.kind != Hint.DEDUCTION or not IDS.has(hint.reason) or _pages.has(hint.reason):
		return false
	var line := PuzzleCodec.encode(state.puzzle)
	var cells := ""
	for cell in state.cells:
		cells += str(cell)
	if line.length() > MAX_LINE:
		return false
	_pages[hint.reason] = {"puzzle": line, "cells": cells, "at": _clock.now_unix()}
	_store.save_dict(KEY, _pages)
	learned.emit(hint.reason)
	return true


## The board a technique was learned on, or null.
func example(id: String) -> BoardState:
	return _example_of(_pages.get(id, {}))


static func _example_of(page: Dictionary) -> BoardState:
	var line := SafeRead.text(page, "puzzle", "", MAX_LINE)
	var cells := SafeRead.text(page, "cells", "", 100)
	if line == "" or cells == "":
		return null
	var puzzle := PuzzleCodec.decode(line)
	if puzzle == null or cells.length() != puzzle.cell_count():
		return null
	var bytes := PackedByteArray()
	bytes.resize(cells.length())
	for i in cells.length():
		var value := cells.unicode_at(i) - 48
		if value < CellState.EMPTY or value > CellState.PIECE:
			return null
		bytes[i] = value
	return BoardState.new(puzzle, bytes)

class_name CupBracket
extends RefCounted
## One knockout as a value. Seat 0 is the player; seats 1 to 3 are rivals.
## Semi-final A is seat 0 v seat 1, semi-final B is seat 2 v seat 3, and the
## final is the two semi winners. A seat number of -1 means "not decided yet".

const SEMI := "semi"
const FINAL := "final"
const DONE := "done"

var hall_id: String
var names: Array[String] = []
## Winners of semi A and semi B.
var semi_winners: Array[int] = [-1, -1]
var final_winner := -1
## True once the prize for a finished cup has been paid.
var paid := false


func _init(p_hall_id := "", p_names: Array[String] = []) -> void:
	hall_id = p_hall_id
	names = p_names


func copy() -> CupBracket:
	var b := CupBracket.new(hall_id, names.duplicate())
	b.semi_winners = semi_winners.duplicate()
	b.final_winner = final_winner
	b.paid = paid
	return b


## Which game the player plays next, or DONE when their cup is over.
func stage() -> String:
	if final_winner >= 0:
		return DONE
	if semi_winners[0] < 0:
		return SEMI
	return FINAL if semi_winners[0] == 0 else DONE


## 1 champion, 2 runner-up, 3 out in the semi-final; 0 while still playing.
func placement() -> int:
	if stage() != DONE:
		return 0
	if final_winner == 0:
		return 1
	return 2 if semi_winners[0] == 0 else 3


## The finalists' seats, once both semi-finals are decided.
func finalists() -> Array[int]:
	var out: Array[int] = []
	if semi_winners[0] >= 0 and semi_winners[1] >= 0:
		out.assign(semi_winners)
	return out


func to_dict() -> Dictionary:
	return {"hall": hall_id, "names": names, "semis": semi_winners, "final": final_winner, "paid": paid}


## Rebuilds a bracket from saved data, or returns null if it is not a valid one.
static func from_dict(data: Dictionary) -> CupBracket:
	var hall: Variant = data.get("hall")
	var saved_names: Variant = data.get("names")
	var semis: Variant = data.get("semis")
	if not hall is String or Cups.hall(hall) == null or not saved_names is Array or saved_names.size() != Cups.PLAYERS:
		return null
	if not semis is Array or semis.size() != 2:
		return null
	var seat_names: Array[String] = []
	for n in saved_names:
		seat_names.append(str(n))
	var b := CupBracket.new(hall, seat_names)
	b.semi_winners = [_seat(semis[0], [0, 1]), _seat(semis[1], [2, 3])]
	b.final_winner = _seat(data.get("final", -1), b.finalists())
	b.paid = data.get("paid", false) == true
	return b


static func _seat(value: Variant, allowed: Array) -> int:
	if (value is int or value is float) and allowed.has(int(value)):
		return int(value)
	return -1

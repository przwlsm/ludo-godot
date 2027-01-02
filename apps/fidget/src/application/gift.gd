class_name Gift
extends RefCounted
## A new look for a toy after so many days of play. The days needn't follow each
## other, and nothing is ever taken back.

const DAYS: Array[int] = [3, 7, 14, 30]

var days := 0
var toy := ""
var material := ""
var title := ""


static func all() -> Array[Gift]:
	return [
		_of(DAYS[0], "slime", "galaxy", "Galaxy slime"),
		_of(DAYS[1], "spinner", "gold", "Solid gold spinner"),
		_of(DAYS[2], "water", "moonlight", "Moonlight candles"),
		_of(DAYS[3], "gyroball", "aurora", "Aurora gyro ball"),
	]


## The next one to look forward to, or null.
static func after(days_played: int) -> Gift:
	for gift in all():
		if gift.days > days_played:
			return gift
	return null


static func _of(to_days: int, to_toy: String, to_material: String, to_title: String) -> Gift:
	var gift := Gift.new()
	gift.days = to_days
	gift.toy = to_toy
	gift.material = to_material
	gift.title = to_title
	return gift

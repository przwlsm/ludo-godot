class_name DayBook
extends RefCounted
## The days the player came to play: one flower each. A day without play leaves
## no mark. Stays on the phone; odd entries of a damaged save are left out.

const KEY := "days"
const MOST := 4000

signal grew


class Flower:
	var day := 0
	var toy := ""  # the first toy of that day
	var glows := false  # its moment was done


var flowers: Array[Flower] = []
## How many flowers the player has seen grow, and gifts they were told about.
var seen := 0
var told := 0

var _store: KeyValueStore
var _toys: Array[String]


func _init(store: KeyValueStore, toys: Array[String]) -> void:
	_store = store
	_toys = toys
	var data := store.load_dict(KEY)
	var listed: Variant = data.get("flowers")
	for entry: Variant in listed if listed is Array else []:
		if flowers.size() >= MOST or not entry is Dictionary:
			continue
		var flower := Flower.new()
		flower.day = SafeRead.int_in(entry, "day", -1, -1, 1_000_000)
		flower.toy = SafeRead.one_of(entry, "toy", toys, toys[0])
		flower.glows = SafeRead.bool_of(entry, "glows", false)
		if flower.day >= 0:
			flowers.append(flower)
	seen = SafeRead.int_in(data, "seen", flowers.size(), 0, flowers.size())
	told = SafeRead.int_in(data, "told", 0, 0, 1000)


func count() -> int:
	return flowers.size()


func has_grown(day: int) -> bool:
	return not flowers.is_empty() and flowers[-1].day == day


func is_done(day: int) -> bool:
	return has_grown(day) and flowers[-1].glows


## The toy was really played with. True when that brought today's flower.
func play(toy: String, day: int) -> bool:
	if has_grown(day) or not _toys.has(toy) or flowers.size() >= MOST:
		return false
	# A clock set back a little brings no second flower for the same day; one that
	# once stood far ahead mustn't stop the garden for ever.
	if not flowers.is_empty() and day < flowers[-1].day and day >= flowers[-1].day - 2:
		return false
	var flower := Flower.new()
	flower.day = day
	flower.toy = toy
	flowers.append(flower)
	_save()
	grew.emit()
	return true


## Today's moment is done: today's flower glows, and has the colour of its toy.
func finish(toy: String, day: int) -> void:
	play(toy, day)
	if has_grown(day) and not flowers[-1].glows:
		flowers[-1].toy = toy
		flowers[-1].glows = true
		_save()


func see_all() -> void:
	if seen != flowers.size():
		seen = flowers.size()
		_save()


## The next gift the player has earned but not been told about, or null.
func gift_waiting() -> Gift:
	var gifts := Gift.all()
	return gifts[told] if told < gifts.size() and gifts[told].days <= count() else null


func gift_told() -> void:
	told += 1
	_save()


func _save() -> void:
	var listed := []
	for flower in flowers:
		listed.append({"day": flower.day, "toy": flower.toy, "glows": flower.glows})
	_store.save_dict(KEY, {"flowers": listed, "seen": seen, "told": told})

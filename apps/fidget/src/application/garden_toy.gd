class_name GardenToy
extends Toy
## The bowl the flowers of all played days grow in. Touch one and it nods and rings;
## stroke over many and they play a tune. A swipe beside them turns to another month.

const LOOKS_DOWN := 0.66  # rad from level
const MIDDLE := Vector3(0.0, 1.35, 0.0)  # cm
const AWAY := 46.0
const NEAR := 0.0085  # m from a flower's head
const TURNS_PAGE := 0.022  # m
const GROWS := 2.4  # s
const BUD := 0.42  # how far an unseen flower is open on the home page
const AWAKE := 20.0
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]  # five notes that always agree

var bed := 0
var time := 0.0
## -1..1 while one bowl makes room for the next.
var slide := 0.0
var flowers: Array[DayBook.Flower] = []  # of this bowl
var grown := PackedFloat32Array()
var nods := PackedVector2Array()

var _book: DayBook
var _nod_speed := PackedVector2Array()
var _loud := 0.5
var _tap := 0.3
var _fingers := {}  # id -> [the flower it is on, where it began]
var _touched := 0.0
var _told := ""
var _turning := 0  # to which side
var _growing := false


func _init(sensor: MotionSensor, sound: ToySound, haptics: ToyHaptics, book: DayBook) -> void:
	super(sensor, sound, haptics)
	_book = book
	_show_bed(GardenPlan.beds(book.count()) - 1)


func reach() -> Vector2:
	return Vector2(0.056, 0.056)


func reach_in_well() -> Vector2:
	return Vector2(0.051, 0.051)


func dress(data: Dictionary, _material: String) -> void:
	var feel := _part(data, "feel")
	_loud = SafeRead.float_in(feel, "loud", _loud, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_metal(0, MetalSound.from_dict(_part(_part(data, "metals"), "chime"), 1.0))


func take_over(other: Toy) -> void:
	super(other)
	time = (other as GardenToy).time


## New flowers open while the player watches.
func greet() -> void:
	_growing = true
	_told = _summary()


func press(id: int, at: Vector2) -> bool:
	var flower := flower_at(at)
	_fingers[id] = [flower, at]
	_touched = 0.0
	if flower >= 0:
		_ring(flower, Vector2.ZERO)
	return true


func move(id: int, to: Vector2) -> void:
	if not _fingers.has(id):
		return
	var finger: Array = _fingers[id]
	var way := to - Vector2(finger[1])
	if finger[0] == -2:
		return
	var flower := flower_at(to)
	if flower >= 0 and flower != finger[0]:
		_ring(flower, way.normalized())
		_fingers[id] = [flower, to]
	elif finger[0] == -1 and absf(way.x) > TURNS_PAGE:
		turn_to(-1 if way.x > 0.0 else 1)
		_fingers[id] = [-2, to]
	_touched = 0.0


func lift(id: int) -> void:
	_fingers.erase(id)


func let_go() -> void:
	_fingers.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	return not is_held() and _touched > AWAKE and _turning == 0


func is_lively() -> bool:
	return false


func advice() -> String:
	return _told


## Another bowl, one to the left (-1) or to the right (1).
func turn_to(side: int) -> void:
	if _turning == 0 and bed + side >= 0 and bed + side < GardenPlan.beds(_book.count()):
		_turning = side


## The flower whose head is at this place on the screen, or -1.
func flower_at(at: Vector2) -> int:
	var best := -1
	var near := NEAR
	for i in flowers.size():
		var away := at.distance_to(seen_at(GardenPlan.head(i)))
		if away < near:
			near = away
			best = i
	return best


## Where the eye sees a place in the bowl: metres from the middle, y up.
static func seen_at(place: Vector3) -> Vector2:
	var from := place - MIDDLE
	var nearer := AWAY / (AWAY - from.y * sin(LOOKS_DOWN) - from.z * cos(LOOKS_DOWN))
	return Vector2(from.x, from.y * cos(LOOKS_DOWN) - from.z * sin(LOOKS_DOWN)) * nearer * 0.01


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	if flowers.size() != mini(_book.count() - bed * GardenPlan.BED, GardenPlan.BED):
		_show_bed(GardenPlan.beds(_book.count()) - 1)
	time += seconds


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	time += seconds
	_touched += seconds
	if _growing:
		_grow(seconds)
	_turn_page(seconds)
	# The phone's own movement goes through the flowers like wind.
	var wind := Vector2(-reading.push.x, reading.push.z) * 0.9
	for i in nods.size():
		var pulls := -nods[i] * 46.0 - _nod_speed[i] * 2.6 + wind * (0.7 + 0.3 * sin(i * 2.4))
		_nod_speed[i] += pulls * minf(seconds, 0.03)
		nods[i] = (nods[i] + _nod_speed[i] * minf(seconds, 0.03)).limit_length(0.9)


func _grow(seconds: float) -> void:
	var still := false
	for i in grown.size():
		if grown[i] < 1.0:
			var before := grown[i]
			grown[i] = minf(1.0, grown[i] + seconds / GROWS)
			if before < 0.75 and grown[i] >= 0.75:
				_chime(i, 0.8, 0.0)
				_chime(i + 2, 0.6, 0.14)
			still = true
			break  # one after another
	if not still:
		_growing = false
		_book.see_all()


func _turn_page(seconds: float) -> void:
	if _turning == 0:
		slide = move_toward(slide, 0.0, seconds * 3.2)
		return
	slide = move_toward(slide, -_turning, seconds * 3.6)
	if absf(slide) >= 1.0:
		_show_bed(bed + _turning)
		_growing = true
		slide = _turning
		_turning = 0
		_told = _summary()


func _show_bed(to: int) -> void:
	bed = to
	flowers = _book.flowers.slice(to * GardenPlan.BED, (to + 1) * GardenPlan.BED)
	grown.resize(flowers.size())
	nods.resize(flowers.size())
	_nod_speed.resize(flowers.size())
	nods.fill(Vector2.ZERO)
	_nod_speed.fill(Vector2.ZERO)
	for i in flowers.size():
		grown[i] = 1.0 if to * GardenPlan.BED + i < _book.seen else BUD


func _ring(flower: int, way: Vector2) -> void:
	_nod_speed[flower] += (way if way != Vector2.ZERO else Vector2(0.4, 0.9)) * 3.2
	_chime(flower, 1.0, 0.0)
	if _since_bump > 0.09:
		_bump(_tap)
	var date := Time.get_date_dict_from_unix_time(flowers[flower].day * 86400)
	const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	_told = "%d %s" % [date.day, MONTHS[date.month - 1]]
	if flowers[flower].glows:
		_told += ", a moment of calm"


func _chime(flower: int, strength: float, later: float) -> void:
	var side := clampf(GardenPlan.head(flower % GardenPlan.BED).x / 5.0, -1.0, 1.0)
	_sound.clank_at(0, _loud * strength, side * 0.7, later, pow(2.0, SCALE[(flower * 3) % SCALE.size()] / 12.0))


func _summary() -> String:
	var days := _book.count()
	if days == 0:
		return "Play with any toy,\nand your first flower grows here."
	var line := "1 day of calm" if days == 1 else "%d days of calm" % days
	var gift := Gift.after(days)
	if gift != null:
		var left := gift.days - days
		line += "\nA gift comes in %s" % ("1 more day" if left == 1 else "%d more days" % left)
	return line

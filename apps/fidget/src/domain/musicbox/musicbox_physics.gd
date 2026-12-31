class_name MusicboxPhysics
extends RefCounted
## A spring drives a pinned cylinder; a little fly holds it back by the air it
## beats, so the speed goes as the root of the spring's pull. Pure: a new state
## comes back.

const LONGEST := 0.05
const GATHERS := 7.0  # 1/s it gets up to speed, or stops when held
const WEAKEST := 0.13  # share of the pull left as the last of the spring runs out


## `key_turn`: how far the key was turned clockwise (rad); a turn back does
## nothing, the ratchet holds. `held`: a finger lies on the cylinder.
static func step(state: MusicboxState, key_turn: float, held: bool, spec: MusicboxSpec, seconds: float) -> MusicboxState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	_wind(next, key_turn, spec)
	var goal := 0.0 if held else speed_at(next.wound, spec)
	next.speed = lerpf(next.speed, goal, 1.0 - exp(-time * GATHERS * (3.0 if held else 1.0)))
	if next.speed < 0.0005 and goal == 0.0:
		next.speed = 0.0
	var way := minf(next.speed * time, next.wound)
	next.wound -= way
	_pluck(next, way, spec)
	next.place = fposmod(next.place + way, 1.0)
	return next


## Turns a second with this much left in the spring.
static func speed_at(wound: float, spec: MusicboxSpec) -> float:
	if wound <= 0.0:
		return 0.0
	var pull := 1.0 - spec.weakens * (1.0 - clampf(wound / spec.holds, 0.0, 1.0))
	pull *= lerpf(WEAKEST, 1.0, smoothstep(0.0, spec.sags, wound))
	return sqrt(pull) / spec.turn


static func _wind(next: MusicboxState, key_turn: float, spec: MusicboxSpec) -> void:
	if not is_finite(key_turn) or key_turn <= 0.0:
		return
	var room := (spec.holds - next.wound) / spec.per_key_turn * TAU
	var way := minf(key_turn, maxf(room, 0.0))
	next.full = way < key_turn
	var tooth := TAU / spec.clicks
	next.clicks = floori((next.key + way) / tooth) - floori(next.key / tooth)
	next.key = fposmod(next.key + way, TAU)
	next.wound = minf(next.wound + way / TAU * spec.per_key_turn, spec.holds)


static func _pluck(next: MusicboxState, way: float, spec: MusicboxSpec) -> void:
	if way <= 0.0:
		return
	for i in spec.pin_at.size():
		var ahead := fposmod(spec.pin_at[i] - next.place, 1.0)
		if ahead < way:
			next.plucked.append(Vector2(spec.pin_tooth[i], ahead / way))

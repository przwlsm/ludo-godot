class_name BowlPhysics
extends RefCounted
## Strikes, rubs and quiets a bowl. Pure: a new state comes back.

const LONGEST := 0.1
const SEED := 0.02  # a rubbing mallet always starts the bowl a little
const ORDINARY := 0.55  # from here on a knock is as bright as the recorded ones
const CHATTER := 0.042  # s between two bounces of the mallet


## A knock on the rim at this angle, 0..1 hard. A softer one is also duller.
static func strike(state: BowlState, angle: float, hard: float, spec: BowlSpec) -> BowlState:
	var next := state.copy()
	var hit := clampf(hard, 0.0, 1.0)
	for i in BowlSpec.NOTES:
		var lobes := i + 2
		var much := hit * db_to_linear(spec.levels[i]) * pow(minf((0.3 + 0.7 * hit) / ORDINARY, 1.0), i)
		# It lands anywhere in the swing, so it may add to it or take from it.
		next.level[i * 2] = clampf(next.level[i * 2] * 0.9 + much * cos(lobes * angle), -1.5, 1.5)
		next.level[i * 2 + 1] = clampf(next.level[i * 2 + 1] * 0.9 + much * sin(lobes * angle), -1.5, 1.5)
	return next


## `rubs`: a mallet goes along the rim, now at `angle`, at `speed` (m/s).
## `stopped`: a finger rests on the bowl.
static func step(state: BowlState, rubs: bool, angle: float, speed: float, stopped: bool, spec: BowlSpec, seconds: float) -> BowlState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	for i in BowlSpec.NOTES:
		var fade := spec.fades[i] + (spec.stops * (1.0 + 0.6 * i) if stopped else 0.0)
		# A mallet that rubs lets the lowest note live and quiets the others.
		if rubs and i > 0:
			fade += 5.0 * i
		var left := db_to_linear(-fade * time)
		next.level[i * 2] *= left
		next.level[i * 2 + 1] *= left
	if not rubs:
		next.bounce = 0.0
		return next
	var good := spec.sings_at(speed)
	var now := Vector2(next.level[0], next.level[1])
	var much := now.length()
	if good > 0.0:
		var goal := Vector2.from_angle(2.0 * angle)
		var full := 0.35 + 0.65 * good
		var more := spec.grow * good * (much + SEED) * maxf(1.0 - much / full, 0.0) * time
		# The ellipse turns with the mallet.
		var way := now.normalized() if much > 1e-4 else goal
		way = way.slerp(goal, 1.0 - exp(-spec.turns * good * time)) if way.dot(goal) > -0.999 else goal
		now = way * (much + more)
	if absf(speed) > spec.chatters:
		# Too fast: the mallet bounces off, and each time robs the note.
		next.bounce += time
		now *= exp(-2.5 * time)
		if next.bounce >= CHATTER:
			next.bounce -= CHATTER
			next.knocks = 1
	else:
		next.bounce = 0.0
	next.level[0] = now.x
	next.level[1] = now.y
	return next

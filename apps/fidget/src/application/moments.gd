class_name Moments
extends RefCounted
## The daily moments, one for each toy, and which one a day brings.

const STEP := 7


static func all() -> Array[Moment]:
	return [
		Moment.of("spinner", "Give it a long, quiet spin", Moment.Way.HOLD, 20.0, func(t: SpinnerToy) -> float: return float(absf(t.state.spin) > 12.0)),
		Moment.of("cradle", "Watch the balls swing", Moment.Way.HOLD, 20.0, func(t: CradleToy) -> float: return float(not t.is_held() and t.state.liveliest() > 0.3)),
		Moment.of("bubbles", "Press every bubble", Moment.Way.REACH, 1.0, func(t: BubbleToy) -> float: return t.state.count_down() / float(t.state.depth.size())),
		Moment.of("slider", "Let it snap twenty times", Moment.Way.TIMES, 20.0, func(t: SliderToy) -> float: return float(t.state.passed.any(func(e: Array) -> bool: return e[0] == SliderState.Event.SEAT))),
		Moment.of("sand", "Draw slow lines in the sand", Moment.Way.HOLD, 20.0, func(t: SandToy) -> float: return float(t.is_held())),
		Moment.of("balls", "Let the balls roll round", Moment.Way.HOLD, 20.0, func(t: BallsToy) -> float: return float(t.state.fastest() > 0.03)),
		Moment.of("pen", "Click the pen, twenty clicks", Moment.Way.TIMES, 10.0, func(t: PenToy) -> float: return float(t.state.writing)),
		Moment.of("ferro", "Lead the liquid with a finger", Moment.Way.HOLD, 20.0, func(t: FerroToy) -> float: return float(t.is_held())),
		Moment.of("bowl", "Let the bowl sing", Moment.Way.HOLD, 20.0, func(t: BowlToy) -> float: return float(t.state.strength(0) > 0.12)),
		Moment.of("lighter", "Light it five times", Moment.Way.TIMES, 5.0, func(t: LighterToy) -> float: return float(t.state.lit)),
		Moment.of("lock", "Open the lock", Moment.Way.REACH, 1.0, func(t: LockToy) -> float: return 1.0 if t.state.open else t.state.right * 0.25),
		Moment.of("slime", "Knead the slime", Moment.Way.HOLD, 20.0, func(t: SlimeToy) -> float: return float(t.is_held())),
		Moment.of("musicbox", "Wind it up and listen", Moment.Way.HOLD, 20.0, func(t: MusicboxToy) -> float: return float(t.state.speed > 0.0)),
		Moment.of("gyroball", "Light all seven lamps", Moment.Way.REACH, 1.0, func(t: GyroballToy) -> float: return t.spec.lamps_at(t.state.spin) / GyroballSpec.LAMPS),
		Moment.of("water", "Send ten rings over the water", Moment.Way.TIMES, 10.0, func(t: WaterToy) -> float: return float(not t.state.fingers.is_empty())),
		Moment.of("switches", "Turn every switch on", Moment.Way.REACH, 1.0, _switched_on),
	]


## Every toy comes once before any comes again, and never twice in a row.
static func for_day(day: int) -> Moment:
	var list := all()
	return list[posmod(day * STEP + floori(day / float(list.size())) * 3, list.size())]


static func _switched_on(toy: SwitchesToy) -> float:
	var on := 0
	for part in SwitchesSpec.Part.KEY:  # the key springs back by itself
		on += int(toy.state.is_on(part))
	return on / float(SwitchesSpec.Part.KEY)

class_name Moment
extends RefCounted
## One small calm thing to do with one toy, about half a minute long. It only
## watches the toy; leaving half way loses nothing but the moment itself.

## HOLD: keep it going so many seconds in all. REACH: get there once.
## TIMES: do it so often.
enum Way { HOLD, REACH, TIMES }

var toy := ""
var words := ""
var way := Way.HOLD
var amount := 1.0
## (Toy) -> float: 0 nothing, 1 it happens now; for REACH the share reached.
var probe: Callable
var share := 0.0

var _was := 1.0  # what already goes on when it starts doesn't count


static func of(to_toy: String, to_words: String, to_way: Way, to_amount: float, to_probe: Callable) -> Moment:
	var moment := Moment.new()
	moment.toy = to_toy
	moment.words = to_words
	moment.way = to_way
	moment.amount = to_amount
	moment.probe = to_probe
	return moment


## True in the frame it is done.
func watch(player: Toy, seconds: float) -> bool:
	if share >= 1.0:
		return false
	var now := float(probe.call(player))
	match way:
		Way.HOLD:
			if now >= 1.0:
				share += seconds / amount
		Way.REACH:
			share = maxf(share, now)
		Way.TIMES:
			if now >= 1.0 and _was < 1.0:
				share += 1.0 / amount
	_was = now
	if share > 0.999:
		share = 1.0
	return share >= 1.0

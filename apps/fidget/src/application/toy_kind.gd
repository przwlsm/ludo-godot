class_name ToyKind
extends RefCounted
## One entry of the collection. The home page and the toy screen work from
## these alone, so a new toy is a new entry in App, not a new screen.

var id := ""
var title := ""
var hint := ""
## False: only its empty place is shown.
var ready := false
var data_path := ""
var materials: Array = []
## (MotionSensor, ToySound, ToyHaptics) -> Toy, and () -> its picture.
var make_toy: Callable
var make_view: Callable
## Rows of the hidden tuning panel: [path, name, least, most].
var tuning: Array = []


static func soon(to_id: String, to_title: String) -> ToyKind:
	var kind := ToyKind.new()
	kind.id = to_id
	kind.title = to_title
	return kind


static func finished(to_id: String, to_title: String, to_hint: String, to_materials: Array, toy: Callable, view: Callable, rows: Array) -> ToyKind:
	var kind := soon(to_id, to_title)
	kind.hint = to_hint
	kind.ready = true
	kind.data_path = "res://data/toys/%s.json" % to_id
	kind.materials = to_materials
	kind.make_toy = toy
	kind.make_view = view
	kind.tuning = rows
	return kind

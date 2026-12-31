class_name SpinnerLook
extends RefCounted
## How one material looks. Read from the toy's data file, range-checked.

var body := Color("a9afb8")
var ring := Color("e8eaf0")
var glow := Color("ff9a4d")
var metal := 1.0
var rough := 0.13
var brushed := 0.3


static func from_dict(data: Dictionary) -> SpinnerLook:
	var look := SpinnerLook.new()
	look.body = SafeRead.color(data, "body", look.body)
	look.ring = SafeRead.color(data, "ring", look.ring)
	look.glow = SafeRead.color(data, "glow", look.glow)
	look.metal = SafeRead.float_in(data, "metal", look.metal, 0.0, 1.0)
	look.rough = SafeRead.float_in(data, "rough", look.rough, 0.02, 1.0)
	look.brushed = SafeRead.float_in(data, "brushed", look.brushed, 0.0, 1.0)
	return look

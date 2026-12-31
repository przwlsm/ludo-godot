class_name CradleLook
extends RefCounted
## How one material looks. Read from the toy's data file, range-checked.

var ball := Color("e3e7ec")
var frame := Color("d8dce2")
var base := Color("17171a")
var glow := Color("ff9a4d")
var metal := 1.0
var rough := 0.0


static func from_dict(data: Dictionary) -> CradleLook:
	var look := CradleLook.new()
	for part: String in ["ball", "frame", "base", "glow"]:
		look.set(part, SafeRead.color(data, part, look.get(part)))
	look.metal = SafeRead.float_in(data, "metal", look.metal, 0.0, 1.0)
	look.rough = SafeRead.float_in(data, "rough", look.rough, 0.0, 1.0)
	return look

class_name BowlLook
extends RefCounted
## How one bowl looks. Read from the toy's data file, range-checked.

## The metal, the same where years have darkened it, its shine, and the cushion.
var body := Color("d9a05b")
var worn := Color("7a4b26")
var glow := Color("ffd9a0")
var cloth := Color("8e1f2f")
## 1: frosted crystal instead of metal.
var clear := 0.0


static func from_dict(data: Dictionary) -> BowlLook:
	var look := BowlLook.new()
	for part: String in ["body", "worn", "glow", "cloth"]:
		look.set(part, SafeRead.color(data, part, look.get(part)))
	look.clear = SafeRead.float_in(data, "clear", look.clear, 0.0, 1.0)
	return look

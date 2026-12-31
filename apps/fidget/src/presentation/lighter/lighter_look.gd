class_name LighterLook
extends RefCounted
## How one lighter's case looks. Read from the toy's data file, range-checked.

var body := Color("d9dce0")
## 0..1 each: metal or paint, brushed, coated in rainbow colours, engraved.
var metal := 1.0
var brushed := 0.0
var rainbow := 0.0
var engraved := 0.0


static func from_dict(data: Dictionary) -> LighterLook:
	var look := LighterLook.new()
	look.body = SafeRead.color(data, "body", look.body)
	for part: String in ["metal", "brushed", "rainbow", "engraved"]:
		look.set(part, SafeRead.float_in(data, part, look.get(part), 0.0, 1.0))
	return look

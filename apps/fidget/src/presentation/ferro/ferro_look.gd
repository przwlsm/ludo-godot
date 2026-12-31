class_name FerroLook
extends RefCounted
## How one magnetic liquid looks. Read from the toy's data file, range-checked.

## The liquid, the same where it is thin, its dish, and the light under or on it.
var body := Color("0b0a0c")
var thin := Color("7a3a16")
var dish := Color("efeae2")
var glow := Color("ffffff")
var metal := 0.0
## 1: the dish itself is a lamp.
var lamp := 0.0


static func from_dict(data: Dictionary) -> FerroLook:
	var look := FerroLook.new()
	for part: String in ["body", "thin", "dish", "glow"]:
		look.set(part, SafeRead.color(data, part, look.get(part)))
	for part: String in ["metal", "lamp"]:
		look.set(part, SafeRead.float_in(data, part, look.get(part), 0.0, 1.0))
	return look

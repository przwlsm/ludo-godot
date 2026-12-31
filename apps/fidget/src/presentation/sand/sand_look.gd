class_name SandLook
extends RefCounted
## How one sand looks. Read from the toy's data file, range-checked.

## Most grains, the darker ones among them, the few that glint, and the tray.
var body := Color("efe7da")
var dark := Color("b7a68d")
var glow := Color("ffffff")
var wood := Color("7a4e30")


static func from_dict(data: Dictionary) -> SandLook:
	var look := SandLook.new()
	for part: String in ["body", "dark", "glow", "wood"]:
		look.set(part, SafeRead.color(data, part, look.get(part)))
	return look

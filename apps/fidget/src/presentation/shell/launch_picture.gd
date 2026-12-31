class_name LaunchPicture
extends RefCounted
## The picture the engine shows while it starts (project setting boot_splash).
## tools/bake_icon.gd draws it with these numbers and the splash starts from
## them, so the resting spinner can wake up without a jump.

const PATH := "res://assets/icon/launch.png"
## Length of an arm and how far below the middle, as shares of the short side.
## They put it where Android's own launch screen shows the icon on a phone.
const SIZE := 0.189
const DOWN := 0.021
const ARM := 0.0405  # metres


static func layout(screen: Vector2) -> ToyLayout:
	var short := minf(screen.x, screen.y)
	var place := ToyLayout.new()
	place.centre = screen * 0.5 + Vector2(0.0, short * DOWN)
	place.scale = short * SIZE / ARM
	return place

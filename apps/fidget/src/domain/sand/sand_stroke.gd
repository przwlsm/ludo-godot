class_name SandStroke
extends RefCounted
## What one fingertip or rake tooth did to the sand during one frame.

var from := Vector2.ZERO
var to := Vector2.ZERO
## Half its flat width, and how deep it went (m).
var tool := Vector2.ZERO
## It has just been put down, so the sand rises all round it.
var starts := false


static func make(at_first: Vector2, at_last: Vector2, with: Vector2, is_new: bool) -> SandStroke:
	var stroke := SandStroke.new()
	stroke.from = at_first
	stroke.to = at_last
	stroke.tool = with
	stroke.starts = is_new
	return stroke

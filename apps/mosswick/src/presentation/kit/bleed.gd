class_name Bleed
extends RefCounted
## Screens sit inside the phone's safe area and, on wide screens, in a centred
## column. A painting or a dimming layer reaches past that to every edge of the
## window, and follows it when the window changes (rotation, split screen).


## Keeps `part` covering the whole window, wherever its parent sits. Call once
## `part` is in the tree.
static func to_window(part: Control) -> void:
	var window := part.get_viewport()
	var follow := _cover.bind(part)
	window.size_changed.connect(follow, CONNECT_DEFERRED)
	part.tree_exiting.connect(func() -> void: window.size_changed.disconnect(follow), CONNECT_ONE_SHOT)
	_cover.call_deferred(part)


static func _cover(part: Control) -> void:
	if not is_instance_valid(part) or not part.is_inside_tree() or part.get_parent_control() == null:
		return
	var screen := part.get_viewport_rect().size
	var at := part.get_parent_control().get_global_rect()
	part.offset_left = -at.position.x
	part.offset_top = -at.position.y
	part.offset_right = screen.x - at.end.x
	part.offset_bottom = screen.y - at.end.y

class_name Backdrop
extends Control
## A full-bleed painting behind a screen, cropped to fill, with a soft haze
## over it (the "atmospheric tint" in the Figma title screen) so text on top
## stays readable. The haze is one smooth gradient, top to bottom. It bleeds
## past the safe area to the screen edges.

var _picture: TextureRect


## `stops` are [offset 0-1, Color] pairs for the haze, top to bottom.
func _init(picture: Texture2D, stops: Array) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if picture != null:
		_picture = TextureRect.new()
		_picture.texture = picture
		_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_picture)
	var haze := TextureRect.new()
	haze.texture = _gradient(stops)
	haze.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	haze.stretch_mode = TextureRect.STRETCH_SCALE
	haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(haze)


func _ready() -> void:
	get_viewport().size_changed.connect(_bleed)
	_bleed.call_deferred()


## Screens sit inside the phone's safe area; the painting reaches past it to
## every screen edge, under the status bar and the navigation bar.
func _bleed() -> void:
	var holder := get_parent_control()
	if holder == null or not is_inside_tree():
		return
	var screen := get_viewport_rect().size
	var at := holder.get_global_rect()
	offset_left = -at.position.x
	offset_top = -at.position.y
	offset_right = screen.x - at.end.x
	offset_bottom = screen.y - at.end.y


## A very slow drift and zoom, so the painting feels alive.
func breathe() -> void:
	if _picture == null or UiFeedback.reduced_motion():
		return
	await get_tree().process_frame
	if not is_instance_valid(_picture):
		return
	_picture.pivot_offset = _picture.size / 2.0
	var tween := _picture.create_tween().set_loops()
	tween.tween_property(_picture, "scale", Vector2(1.06, 1.06), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_picture, "scale", Vector2.ONE, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func _gradient(stops: Array) -> GradientTexture2D:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for stop: Array in stops:
		offsets.append(stop[0])
		colors.append(stop[1])
	gradient.offsets = offsets
	gradient.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 4
	texture.height = 256
	return texture

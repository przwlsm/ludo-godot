class_name Sheet
extends Control
## A modal layer: the whole window dims and the content rises from the bottom with a
## spring. Tapping the dim area closes it when `dismissable`. Frees itself.

signal closed

var dismissable := true
var _scrim: ColorRect
var _holder: MarginContainer
var _closing := false


func _init(content: Control, p_dismissable := true) -> void:
	dismissable = p_dismissable
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim = ColorRect.new()
	_scrim.color = Palette.SCRIM
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.gui_input.connect(_on_scrim_input)
	add_child(_scrim)
	_holder = MarginContainer.new()
	_holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for side in ["left", "right"]:
		_holder.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	_holder.add_theme_constant_override("margin_bottom", 48)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(content)
	add_child(_holder)


func _ready() -> void:
	Bleed.to_window(_scrim)
	get_viewport().size_changed.connect(_settle)
	UiFeedback.play("sheet", -12.0)
	if UiFeedback.reduced_motion():
		return
	_scrim.modulate.a = 0.0
	create_tween().tween_property(_scrim, "modulate:a", 1.0, 0.22)
	await get_tree().process_frame
	if not is_instance_valid(_holder):
		return
	var rest := _holder.position.y
	_holder.position.y = rest + _holder.size.y + 80.0
	create_tween().tween_property(_holder, "position:y", rest, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The window changed (unfolded, split screen): once the content has refitted,
## the sheet takes its new height and sits on the bottom edge again.
func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if _closing or not is_inside_tree():
		return
	_holder.reset_size()
	_holder.size.x = size.x
	_holder.position = Vector2(0.0, size.y - _holder.size.y)


func dismiss() -> void:
	if _closing:
		return
	_closing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiFeedback.reduced_motion():
		_finish()
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_scrim, "modulate:a", 0.0, 0.2)
	tween.tween_property(_holder, "position:y", _holder.position.y + _holder.size.y + 80.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_finish)


func _finish() -> void:
	closed.emit()
	queue_free()


func _on_scrim_input(event: InputEvent) -> void:
	if dismissable and event is InputEventMouseButton and event.pressed:
		dismiss()

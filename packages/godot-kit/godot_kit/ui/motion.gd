class_name Motion
## Small shared animations: content rising in on arrival, pops and floats.


## Fades and scales each control in, one after another.
static func rise_in(controls: Array, step := 0.06, first_delay := 0.05) -> void:
	for i in controls.size():
		var control: Control = controls[i]
		control.modulate.a = 0.0
		control.scale = Vector2(0.94, 0.94)
		var delay := first_delay + i * step
		if control.is_inside_tree():
			_rise(control, delay)
		else:
			control.ready.connect(func() -> void: _rise(control, delay), CONNECT_ONE_SHOT)


static func _rise(control: Control, delay: float) -> void:
	# Containers place children after the frame starts, so centre the pivot then.
	await control.get_tree().process_frame
	if not is_instance_valid(control):
		return
	control.pivot_offset = control.size / 2.0
	var tween := control.create_tween().set_parallel(true)
	tween.tween_property(control, "modulate:a", 1.0, 0.35).set_delay(delay)
	tween.tween_property(control, "scale", Vector2.ONE, 0.45).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A quick swell and settle, for something that just changed.
static func pop(control: CanvasItem, amount := 1.15) -> void:
	if control is Control:
		control.pivot_offset = control.size / 2.0
	var tween := control.create_tween()
	tween.tween_property(control, "scale", Vector2(amount, amount), 0.09)
	tween.tween_property(control, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Bobs a control up and down forever, gently.
static func float_forever(control: Control, height := 8.0, seconds := 2.2) -> void:
	var tween := control.create_tween().set_loops()
	tween.tween_property(control, "position:y", -height, seconds / 2.0).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(control, "position:y", height, seconds / 2.0).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

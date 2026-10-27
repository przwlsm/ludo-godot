class_name ButtonFeel
extends Node
## Add as a child of any Button or TextureButton to make it feel physical: on
## touch it squashes and flashes bright, on release it springs back past full
## size, and a tap plays a click and a light buzz.

## Scale while held.
@export_range(0.5, 1.0, 0.01) var press_scale := 0.9
## Brightness at the instant of touch (1 is none); it fades back while held.
@export_range(1.0, 2.0, 0.05) var flash := 1.4
## The GameFeedback sound played on a tap; empty for silence.
@export var sound := "tap"
@export var volume_db := -6.0

var _button: BaseButton
var _tween: Tween


func _ready() -> void:
	_button = get_parent() as BaseButton
	assert(_button != null, "ButtonFeel goes under a Button or TextureButton.")
	_button.button_down.connect(_on_down)
	_button.button_up.connect(_on_up)
	_button.pressed.connect(_on_tap)
	_button.resized.connect(func() -> void: _button.pivot_offset = _button.size / 2.0)
	_button.pivot_offset = _button.size / 2.0


func _on_down() -> void:
	var alpha := _button.modulate.a
	_button.modulate = Color(flash, flash, flash, alpha)
	_restart()
	_tween.tween_property(_button, "scale", Vector2.ONE * press_scale, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_button, "modulate", Color(1, 1, 1, alpha), 0.25)


func _on_up() -> void:
	_restart()
	_tween.tween_property(_button, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_button, "modulate", Color(1, 1, 1, _button.modulate.a), 0.12)


## The sound hook: set `sound` per button, or override this for custom audio.
func _on_tap() -> void:
	if sound != "":
		App.feedback.play(sound, volume_db)
	App.feedback.vibrate(8, 0.25)


func _restart() -> void:
	if _tween != null:
		_tween.kill()
	_tween = _button.create_tween().set_parallel()

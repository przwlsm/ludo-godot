class_name FantasyPopup
extends Control
## A heavy fantasy popup: a stone-and-gold frame that bounces onto the screen
## over a dim backdrop, with a ribbon title, art, a message and up to two
## buttons. The look (textures, slicing, fonts) lives in fantasy_popup.tscn and
## fantasy_theme.tres; this script fits the panel to the screen, animates it and
## reports the choice. Open one with FantasyPopup.open().

signal confirmed
## The X, the second button, a tap on the backdrop or Esc.
signal cancelled
## The close animation has ended; the popup frees itself right after.
signal closed

const SCENE := "res://src/presentation/popups/fantasy_popup.tscn"
## Space kept between the panel and the sides of the screen.
const GUTTER := 32.0
## How far the ribbon rises above the panel; the pair is centred together.
const RIBBON_RISE := 56.0
## Ribbon width beyond its title (the folded tails), and its narrowest.
const RIBBON_ENDS := 168.0
const RIBBON_MIN := 320.0
## Panel width the ribbon leaves free for the close button in the corner.
const CLOSE_ROOM := 200.0

@export var title := "Daily Reward"
@export_multiline var message := "Your chest is ready! Claim 250 coins before tomorrow's chest replaces it."
@export var confirm_text := "Claim"
## Empty hides the second button.
@export var cancel_text := "Later"
## The panel's widest, so it does not sprawl across a tablet.
@export var max_width := 640.0
@export var close_on_backdrop := true

var _tweens: Array[Tween] = []
var _closing := false
var _dim_alpha := 0.72

@onready var _dim: ColorRect = $Dim
@onready var _panel: NinePatchRect = $Panel
@onready var _content: MarginContainer = $Panel/Content
@onready var _ribbon: NinePatchRect = $Panel/Ribbon
@onready var _title: Label = %Title
@onready var _message: Label = %Message
@onready var _confirm: Button = %ConfirmButton
@onready var _cancel: Button = %CancelButton
@onready var _close: TextureButton = %CloseButton


## Adds a popup on top of `host` and bounces it in.
static func open(host: Node, p_title: String, p_message: String, p_confirm := "OK", p_cancel := "") -> FantasyPopup:
	var popup: FantasyPopup = load(SCENE).instantiate()
	popup.title = p_title
	popup.message = p_message
	popup.confirm_text = p_confirm
	popup.cancel_text = p_cancel
	host.add_child(popup)
	return popup


func _ready() -> void:
	_dim_alpha = _dim.color.a
	_title.text = title.to_upper()
	_message.text = message
	_confirm.text = confirm_text.to_upper()
	_cancel.text = cancel_text.to_upper()
	_cancel.visible = cancel_text != ""

	_confirm.pressed.connect(func() -> void: _finish(confirmed))
	_cancel.pressed.connect(func() -> void: _finish(cancelled))
	_close.pressed.connect(func() -> void: _finish(cancelled))
	_dim.gui_input.connect(_on_dim_input)
	resized.connect(_fit)
	# A wrapped message changes height when the width changes: refit after.
	_content.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_fit()
	_bounce_in()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish(cancelled)


## The panel is pinned to both sides of the screen by its anchors, so it fills
## any phone's width; on a wider screen it stops at max_width, centred. Its
## height follows the content.
func _fit() -> void:
	var spare := maxf(0.0, size.x - GUTTER * 2.0 - max_width) / 2.0
	_panel.offset_left = GUTTER + spare
	_panel.offset_right = -GUTTER - spare
	var height := _content.get_combined_minimum_size().y
	_panel.offset_top = -height / 2.0 + RIBBON_RISE / 2.0
	_panel.offset_bottom = height / 2.0 + RIBBON_RISE / 2.0
	_panel.pivot_offset = _panel.size / 2.0

	# The ribbon hugs its title but never runs under the close button.
	var font := _title.get_theme_font("font")
	var text_width := font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _title.get_theme_font_size("font_size")).x
	var ribbon_width := clampf(text_width + RIBBON_ENDS, RIBBON_MIN, maxf(RIBBON_MIN, _panel.size.x - CLOSE_ROOM))
	_ribbon.offset_left = -ribbon_width / 2.0
	_ribbon.offset_right = ribbon_width / 2.0
	_ribbon.pivot_offset = _ribbon.size / 2.0


## The panel drops in small, overshoots past full size, dips under it and
## settles; the ribbon stamps down on it, the close button pops out, and the
## content rises in one piece after another.
func _bounce_in() -> void:
	App.feedback.whoosh()
	_dim.color.a = 0.0
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.3, 0.3)
	_ribbon.modulate.a = 0.0
	_ribbon.scale = Vector2(1.35, 1.35)
	_close.scale = Vector2.ZERO

	var fade := _track(create_tween().set_parallel())
	fade.tween_property(_dim, "color:a", _dim_alpha, 0.25)
	fade.tween_property(_panel, "modulate:a", 1.0, 0.1)

	var bounce := _track(create_tween())
	bounce.tween_property(_panel, "scale", Vector2(1.08, 1.08), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce.tween_property(_panel, "scale", Vector2(0.96, 0.96), 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bounce.tween_property(_panel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var stamp := _track(create_tween())
	stamp.tween_interval(0.18)
	stamp.tween_property(_ribbon, "modulate:a", 1.0, 0.06)
	stamp.parallel().tween_property(_ribbon, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var pop := _track(create_tween())
	pop.tween_interval(0.3)
	pop.tween_property(_close, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	Motion.rise_in($Panel/Content/Column.get_children(), 0.07, 0.16)


## Reports `choice` once, shrinks the popup away and frees it.
func _finish(choice: Signal) -> void:
	if _closing:
		return
	_closing = true
	choice.emit()
	for tween in _tweens:
		tween.kill()
	_tweens.clear()
	var out := _track(create_tween().set_parallel())
	out.tween_property(_panel, "scale", Vector2(0.8, 0.8), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	out.tween_property(_panel, "modulate:a", 0.0, 0.16)
	out.tween_property(_dim, "color:a", 0.0, 0.2)
	out.chain().tween_callback(func() -> void:
		closed.emit()
		queue_free()
	)


func _on_dim_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if close_on_backdrop and tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
		_finish(cancelled)


func _track(tween: Tween) -> Tween:
	_tweens.append(tween)
	return tween

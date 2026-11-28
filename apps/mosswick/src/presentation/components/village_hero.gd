class_name VillageHero
extends Control
## The big village scene card from the Figma home screen: the painting with
## rounded corners, a soft shade at the bottom, the breathing PLAY button and
## a chip naming the next level. `life` (pandas, fireflies) goes over the
## painting, under the button.

signal play_pressed

var _play: CandyButton


func _init(art: String, level_text: String, life: Control = null) -> void:
	custom_minimum_size = Vector2(0, 640)
	var shadow := Panel.new()
	var shadow_style := Card.cream(0)
	shadow_style.border_color = Palette.CARD
	shadow_style.set_border_width_all(6)
	shadow.add_theme_stylebox_override("panel", shadow_style)
	shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadow)
	var picture := RoundedPicture.new(RoundedPicture.load_texture(art), Palette.RADIUS - 6.0)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top"]:
		picture.set("offset_" + side, 6.0)
	for side in ["right", "bottom"]:
		picture.set("offset_" + side, -6.0)
	add_child(picture)
	if life != null:
		var frame := Control.new()
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.offset_left = 6.0
		frame.offset_top = 6.0
		frame.offset_right = -6.0
		frame.offset_bottom = -6.0
		frame.clip_contents = true
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(life)
		add_child(frame)
	var actions := VBoxContainer.new()
	actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	actions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	actions.offset_left = 70
	actions.offset_right = -70
	actions.offset_bottom = -34
	actions.add_theme_constant_override("separation", 14)
	add_child(actions)
	_play = CandyButton.new("PLAY", Tones.LEAF, "play", 124)
	_play.font_size = Fonts.HUGE - 6
	_play.pressed.connect(func() -> void: play_pressed.emit())
	actions.add_child(_play)
	actions.add_child(Chip.new(level_text, "sprout", Palette.CARD, Palette.ACCENT, Fonts.TINY + 1, true))


func _ready() -> void:
	_play.attract()

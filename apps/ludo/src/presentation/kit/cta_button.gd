class_name CtaButton
extends PressButton
## The design's call-to-action: a wide button with spaced capitals in the
## middle and an arrow at the right ("FIND MATCH  ->"), in yellow, red, white,
## ink or emerald glass.


func _init(text := "", rank := "primary", arrow := true, height := 96.0) -> void:
	super._init(text.to_upper(), rank, "", height, UiTheme.LABEL - 2)
	_label.add_theme_font_override("font", UiTheme.display_font())
	if arrow:
		var mark := Icon.new("arrow", 34, UiTheme.text_color(rank))
		mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		mark.offset_left = -70
		mark.offset_right = -36
		mark.offset_top = -17 - UiTheme.BUTTON_LIP / 2.0
		mark.offset_bottom = 17 - UiTheme.BUTTON_LIP / 2.0
		add_child(mark)

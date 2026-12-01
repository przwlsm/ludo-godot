class_name ProblemPopup
extends PanelContainer
## The one popup for anything that didn't work (App.problem): a title, the
## plain words why (never a server's raw text: see ServerMessage), and OK.
## The root screen shows it above everything.

signal done


func _init(title: String, text: String) -> void:
	add_theme_stylebox_override("panel", Card.cream(32))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	var icon := IconView.new("help", Palette.TERRACOTTA, 72)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var heading := UiTheme.label(title, Fonts.HEADING, Palette.INK, true, 700)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)
	var words := UiTheme.label(text, Fonts.BODY - 2, Palette.INK_SOFT, false, 600)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.accessibility_live = AccessibilityServer.LIVE_ASSERTIVE
	column.add_child(words)
	var ok := CandyButton.new("OK", Tones.FOREST, "check", 96)
	ok.pressed.connect(func() -> void: done.emit())
	column.add_child(ok)
	accessibility_name = "%s. %s" % [title, text]

class_name BadgeShelf
extends PanelContainer
## The finisher badges in a row (Journeys.BADGES): earned ones in their
## metal, the rest locked, each with how many journeys it takes. Shown in the
## Journal and on the Journey screen. A tap opens the Journey screen when
## `tappable`.

signal open


func _init(tappable := false) -> void:
	add_theme_stylebox_override("panel", Card.cream(18))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)
	for badge: Array in Journeys.BADGES:
		var earned := App.journeys.has_badge(badge[1])
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 2)
		var medal := Medal.new(badge[1], badge[0], earned, 104)
		medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(medal)
		var name_label := UiTheme.label(badge[2].trim_suffix(" Finisher") if earned else "%d×" % badge[0], Fonts.TINY - 2, Palette.INK if earned else Palette.INK_FAINT, false, 800)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(name_label)
		cell.tooltip_text = badge[2]
		row.add_child(cell)
	var next := App.journeys.next_badge()
	var line := "Every badge earned. You're a Mosswick Legend!" if next.is_empty() else "Finish all of Mosswick %d time%s for the %s badge." % [next[0], "" if next[0] == 1 else "s", next[2]]
	var note := UiTheme.label(line, Fonts.TINY, Palette.INK_SOFT, false, 700)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	accessibility_name = "Finisher badges: %d of %d earned. %s" % [_earned_count(), Journeys.BADGES.size(), line]
	if tappable:
		mouse_filter = Control.MOUSE_FILTER_STOP
		gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				UiFeedback.tap()
				open.emit())


func _earned_count() -> int:
	var n := 0
	for badge: Array in Journeys.BADGES:
		if App.journeys.has_badge(badge[1]):
			n += 1
	return n

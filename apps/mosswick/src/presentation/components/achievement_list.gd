class_name AchievementList
extends VBoxContainer
## Every achievement with its progress bar; unlocked ones glow gold. Those
## that bring an outfit say so.


func _init() -> void:
	add_theme_constant_override("separation", 12)
	for entry in App.achievements.list():
		add_child(_row(entry))


func _row(entry: Dictionary) -> PanelContainer:
	var done := App.achievements.is_unlocked(entry.id)
	var card := Card.panel(Card.cream(18) if done else Card.warm(18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	row.add_child(IconView.new("star", StarRow.GOLD if done else Palette.INK_FAINT, 56))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 4)
	row.add_child(texts)
	texts.add_child(UiTheme.label(entry.name, Fonts.BODY, Palette.INK if done else Palette.INK_SOFT, true, 700))
	var detail := UiTheme.label(entry.detail + (" Outfit: %s." % Outfits.name_of(entry.outfit) if entry.outfit != "" else ""), Fonts.TINY, Palette.INK_SOFT, false, 600)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(detail)
	if not done:
		var reached := App.achievements.progress_of(entry)
		var bar := HBoxContainer.new()
		bar.add_theme_constant_override("separation", 10)
		var meter := Meter.new(float(reached) / maxf(1.0, entry.goal), Palette.HONEY_DARK)
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_child(meter)
		bar.add_child(UiTheme.label("%d / %d" % [reached, entry.goal], Fonts.TINY, Palette.INK_SOFT, false, 800))
		texts.add_child(bar)
	card.accessibility_name = "%s, %s" % [entry.name, "unlocked" if done else "%d of %d" % [App.achievements.progress_of(entry), entry.goal]]
	return card

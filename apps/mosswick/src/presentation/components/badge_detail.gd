class_name BadgeDetail
extends PanelContainer
## One badge up close, in a sheet: the big medallion, its tier, name, what
## earns it, how far along you are (or when you earned it) and the outfit it
## brings. Reads App's badges; `done` closes it.

signal done


func _init(entry: Dictionary) -> void:
	add_theme_stylebox_override("panel", Card.cream(34))
	var earned := App.achievements.is_unlocked(entry.id)
	var reached := App.achievements.progress_of(entry)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var medal := BadgeMedallion.new(entry.tier, entry.icon, earned, 210)
	medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(medal)
	var tier := Chip.new(BadgeCard.TIER_NAMES.get(entry.tier, ""), "star", BadgeCard.TIER_PILL[entry.tier], BadgeCard.TIER_INK[entry.tier], Fonts.TINY, true)
	column.add_child(tier)
	var name := UiTheme.label(entry.name, Fonts.TITLE, Palette.INK, true, 700)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name)
	var detail := UiTheme.label(entry.detail, Fonts.BODY, Palette.INK_SOFT, false, 600)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(detail)
	if earned:
		column.add_child(Chip.new("Earned %s" % TrophyDates.words(App.achievements.unlocked_at(entry.id)), "check", Color("#E4F2DF"), Palette.FOREST, Fonts.SMALL))
	else:
		var meter := Meter.new(float(reached) / maxf(1.0, entry.goal), Palette.HONEY_DARK, Palette.CARD_LINE, 18)
		column.add_child(meter)
		var count := UiTheme.label("%d / %d %s" % [reached, entry.goal, entry.unit], Fonts.SMALL, Palette.INK_SOFT, false, 800)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(count)
	if entry.outfit != "":
		var note := "Brings the %s outfit" % Outfits.name_of(entry.outfit)
		column.add_child(Chip.new(note, "hat", Palette.CARD_PEACH, Palette.WOOD_DARK, Fonts.SMALL))
	var ok := CandyButton.new("Lovely", Tones.LEAF, "check", 96)
	ok.pressed.connect(func() -> void: done.emit())
	column.add_child(ok)


## Earned dates in words ("12 Nov 2026").
class TrophyDates:
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

	static func words(unix: int) -> String:
		if unix <= 0:
			return ""
		var date := Time.get_date_dict_from_unix_time(unix)
		return "%d %s %d" % [date.day, MONTHS[clampi(date.month - 1, 0, 11)], date.year]

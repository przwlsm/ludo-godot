class_name TrophySummary
extends PanelContainer
## The top of the Trophy Cabinet (Figma "Overall Trophy Progress Card"): how
## many badges are earned, a gold progress track, and the count per tier.
## Reads App's badges; nothing goes out.

const TIER_ORDER := ["bronze", "silver", "gold", "celestial"]


func _init() -> void:
	var style := Card.cream(28)
	style.set_corner_radius_all(44)
	style.bg_color = Color("#FFF8EE")
	style.border_color = Color("#F0D3A8")
	style.set_border_width_all(2)
	style.border_width_bottom = 6
	add_theme_stylebox_override("panel", style)
	var all := App.achievements.list()
	var earned := App.achievements.unlocked_count()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	column.add_child(top)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	var small := UiTheme.label("YOUR COLLECTION", Fonts.TINY - 3, Palette.ACCENT, false, 800)
	small.add_theme_font_override("font", Fonts.caps(800, 2))
	texts.add_child(small)
	texts.add_child(UiTheme.label("%d of %d badges" % [earned, all.size()], Fonts.HEADING, Palette.INK, true, 700))
	top.add_child(texts)
	top.add_child(BadgeMedallion.new("gold", "trophy", earned > 0, 96))
	column.add_child(Meter.new(float(earned) / maxf(1.0, all.size()), StarRow.GOLD, Color("#EED9BD"), 22))
	var tiers := HBoxContainer.new()
	tiers.add_theme_constant_override("separation", 8)
	column.add_child(tiers)
	for tier: String in TIER_ORDER:
		var have := 0
		var total := 0
		for entry in all:
			if entry.tier == tier:
				total += 1
				if App.achievements.is_unlocked(entry.id):
					have += 1
		var chip := Chip.new("%s %d/%d" % [BadgeCard.TIER_NAMES[tier], have, total], "", BadgeCard.TIER_PILL[tier], BadgeCard.TIER_INK[tier], Fonts.TINY - 4)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tiers.add_child(chip)

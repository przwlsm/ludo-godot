class_name PerkList
extends VBoxContainer
## The restored village's perks as rows: an icon, the perk's name and what it
## does, in the night glass of the Restore the village section. Shown there
## ("Village perks"), in a building's sheet ("What you get") and in the
## restore reward.

## Icons by perk id.
const ICONS := {
	"daily_acorns": "acorn", "acorn_bonus": "acorn", "weekly_freeze": "snow",
	"daily_double": "calendar", "star_bonus": "star", "perfect_bonus": "check",
}


func _init() -> void:
	add_theme_constant_override("separation", 10)


## One row: `icon`, a bold `title` and the `text` under it.
func add_row(icon: String, title: String, text: String, colour := Palette.GOLD_TRIM) -> void:
	var card := Card.panel(Card.glass_inset(16))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var view := IconView.new(icon, colour, 44)
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(view)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	var heading := UiTheme.label(title, Fonts.SMALL, Palette.NIGHT_INK, true, 700)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long one must not widen the page
	texts.add_child(heading)
	var line := UiTheme.label(text, Fonts.TINY, Palette.NIGHT_SOFT, false, 700)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(line)
	row.add_child(texts)
	card.accessibility_name = "%s: %s" % [title, text]
	add_child(card)


## A building's lasting perk.
func add_perk(building: Building) -> void:
	if building.perk != "":
		add_row(ICONS.get(building.perk, "star"), building.perk_title, building.perk_text)


## A building's one-time gift ("" rows are skipped).
func add_gift(building: Building, prefix := "Gift when restored") -> void:
	var parts: PackedStringArray = []
	if building.gift_lamps > 0:
		parts.append("+%d hint lamps" % building.gift_lamps)
	if building.gift_acorns > 0:
		parts.append("+%d acorns" % building.gift_acorns)
	if not parts.is_empty():
		add_row("chest", prefix, ", ".join(parts), Palette.HONEY)

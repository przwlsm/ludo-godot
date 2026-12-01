class_name BadgeCard
extends PanelContainer
## One badge in the Trophy Cabinet grid (Figma "Tactile Badge Grid"): its
## tier pill and a tick or lock on top, the medallion, its name and count
## ("2/3 days"), a progress bar, and when it was earned or how far along it
## is. `wide` lays it out as the cabinet's long relic card. Data in; a tap
## goes out as `pressed`.

signal pressed

const TIER_NAMES := {"bronze": "Bronze", "silver": "Silver", "gold": "Gold", "celestial": "Celestial"}
const TIER_INK := {"bronze": Color("#8A4B22"), "silver": Color("#4F5E6D"), "gold": Color("#8A5A0A"), "celestial": Color("#4B3BB0")}
const TIER_PILL := {"bronze": Color("#FBE3CF"), "silver": Color("#E6ECF1"), "gold": Color("#FFF0C2"), "celestial": Color("#E6E0FF")}

var _tier := "bronze"
var _earned := false
var _pressing := false


## `entry`: name, tier, icon, unit, goal. `reached` is the count so far;
## `when` is the earned date's words ("" when not earned).
func _init(entry: Dictionary, reached: int, earned: bool, when: String, wide := false) -> void:
	_tier = entry.get("tier", "bronze")
	_earned = earned
	add_theme_stylebox_override("panel", _style())
	mouse_filter = Control.MOUSE_FILTER_STOP
	var goal: int = maxi(1, entry.get("goal", 1))
	var count := "%d/%d %s" % [mini(reached, goal), goal, entry.get("unit", "")]
	var ratio := 1.0 if earned else clampf(float(reached) / goal, 0.0, 1.0)
	var medal := BadgeMedallion.new(_tier, entry.get("icon", "star"), earned, 150.0 if wide else 118.0)
	medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var name := UiTheme.label(entry.get("name", ""), Fonts.BODY + (4 if wide else 0), Palette.INK if earned else Palette.INK_SOFT, true, 700)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var counter := UiTheme.label(count.strip_edges(), Fonts.TINY - 2, Palette.INK_SOFT, false, 700)
	var footer := HBoxContainer.new()
	var left := UiTheme.label(("Earned " + when) if earned else ("In progress" if reached > 0 else "Locked"), Fonts.TINY - 3, TIER_INK[_tier] if earned else Palette.INK_FAINT, false, 800)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(left)
	footer.add_child(UiTheme.label("%d%%" % roundi(ratio * 100.0), Fonts.TINY - 3, Palette.INK_SOFT, false, 800))
	var bar := Meter.new(ratio, StarRow.GOLD if earned else TIER_INK[_tier].lightened(0.25), Color(0.45, 0.3, 0.2, 0.12), 12)
	if wide:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 22)
		add_child(row)
		row.add_child(medal)
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", 6)
		row.add_child(column)
		column.add_child(_top_row())
		column.add_child(name)
		var detail := UiTheme.label(entry.get("detail", ""), Fonts.TINY - 1, Palette.INK_SOFT, false, 600)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(detail)
		column.add_child(bar)
		var bottom := HBoxContainer.new()
		var count_label := UiTheme.label(count.strip_edges(), Fonts.TINY - 3, Palette.INK_SOFT, false, 800)
		count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottom.add_child(count_label)
		bottom.add_child(left.duplicate())
		column.add_child(bottom)
	else:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		add_child(column)
		column.add_child(_top_row())
		column.add_child(medal)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(name)
		counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(counter)
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(gap)
		column.add_child(bar)
		column.add_child(footer)
	accessibility_name = "%s, %s badge, %s" % [entry.get("name", ""), TIER_NAMES.get(_tier, ""), "earned" if earned else count]


func _top_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	var pill := Chip.new(TIER_NAMES.get(_tier, ""), "", TIER_PILL[_tier], TIER_INK[_tier], Fonts.TINY - 5, true)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(pill)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	row.add_child(IconView.new("check" if _earned else "lock", Palette.FOREST if _earned else Palette.INK_FAINT, 28))
	return row


func _style() -> StyleBoxFlat:
	var box := Card.cream(22)
	box.set_corner_radius_all(36)
	if _earned:
		box.bg_color = Palette.CARD
		box.border_color = BadgeMedallion.TIERS[_tier][0]
		box.set_border_width_all(3)
		box.border_width_bottom = 6
	else:
		box.bg_color = Color("#FBF3EE")
		box.border_color = Palette.CARD_LINE
	return box


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_pressing = true
	elif _pressing:
		_pressing = false
		UiFeedback.tap()
		pressed.emit()


## A swipe that starts on a card scrolls the cabinet instead of opening it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN:
		_pressing = false

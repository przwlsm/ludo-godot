class_name TrophyShelf
extends PanelContainer
## A peek into the Trophy Cabinet for the Journal and the profile: how many
## badges you have, the latest ones you earned (or the nearest ones while you
## have none), and a button to open the cabinet. Reads App's badges; the tap
## goes out as `open`.

signal open

const SHOWN := 4


func _init() -> void:
	add_theme_stylebox_override("panel", Card.cream(24))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	column.add_child(SectionTitle.new("trophy", "Trophy Cabinet", "%d / %d" % [App.achievements.unlocked_count(), App.achievements.list().size()], Palette.HONEY_DARK))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	for entry in _picks():
		var earned := App.achievements.is_unlocked(entry.id)
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 4)
		var medal := BadgeMedallion.new(entry.tier, entry.icon, earned, 104)
		medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(medal)
		var name := UiTheme.label(entry.name, Fonts.TINY - 4, Palette.INK if earned else Palette.INK_FAINT, false, 800)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(name)
		row.add_child(cell)
	var go := CandyButton.new("Open the cabinet", Tones.HONEY, "trophy", 88)
	go.font_size = Fonts.BODY
	go.pressed.connect(func() -> void: open.emit())
	column.add_child(go)


## The latest earned badges, topped up with the nearest ones.
func _picks() -> Array[Dictionary]:
	var earned: Array[Dictionary] = []
	for entry in App.achievements.list():
		if App.achievements.is_unlocked(entry.id):
			earned.append(entry)
	earned.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return App.achievements.unlocked_at(a.id) > App.achievements.unlocked_at(b.id))
	var out: Array[Dictionary] = earned.slice(0, SHOWN)
	if out.size() < SHOWN:
		out.append_array(App.achievements.closest(SHOWN - out.size()))
	return out

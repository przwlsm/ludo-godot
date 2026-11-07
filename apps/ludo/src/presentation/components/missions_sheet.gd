class_name MissionsSheet
extends Sheet
## Today's missions in a bottom sheet: each with its progress bar and coin
## reward, a Claim button once done, CLAIMED after. Repaints as the profile
## changes, so a claim shows at once.

var _list: VBoxContainer


func _init() -> void:
	super._init("Daily missions")
	_list = Kit.vbox(18)
	add(_list)
	_paint()
	App.profiles.changed.connect(func(_p: Profile) -> void: _paint())


func _paint() -> void:
	for child in _list.get_children():
		child.queue_free()
	for entry in App.profiles.missions():
		_list.add_child(_row(entry[0], entry[1], entry[2]))


func _row(mission: Dictionary, progress: int, claimed: bool) -> Control:
	var line := Kit.hbox(14)
	var complete: bool = progress >= mission.target
	line.add_child(Kit.tile("check" if complete else "flag", Palette.GREEN_FILL if complete else Palette.SURFACE_HIGH, 60, Color.WHITE if complete else Palette.SUBTLE))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 6)
	line.add_child(texts)
	texts.add_child(Kit.body(mission.title, 21, Palette.TEXT, true))
	var meta := Kit.hbox(10)
	var bar := Kit.bar(float(progress) / mission.target, Palette.GREEN_FILL if complete else Palette.GOLD, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta.add_child(bar)
	meta.add_child(Kit.caps("%d/%d · +%d c%s · +%d xp" % [mini(progress, mission.target), mission.target, mission.coins, " +%d gems" % mission.gems if mission.gems > 0 else "", mission.xp], Palette.SUBTLE, 13))
	texts.add_child(meta)
	if claimed:
		var tag := ScreenKit.tag("CLAIMED", Color(Palette.GREEN_FILL, 0.16), Palette.GREEN, 14)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(tag)
	elif complete:
		var claim := PressButton.new("Claim", "primary", "", 56, UiTheme.CAPTION)
		claim.custom_minimum_size.x = 104
		claim.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		claim.pressed.connect(func() -> void:
			if App.profiles.claim_mission(mission.id):
				App.feedback.reward()
				Sparkle.burst(self, claim.get_global_rect().get_center() - global_position, Palette.GOLD, 28, 46)
		)
		line.add_child(claim)
	return line

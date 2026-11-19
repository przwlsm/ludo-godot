extends Control
## Dice Vault: "Crafted for the perfect roll." The chosen finish turns and
## floats inside a glowing orbit; its series and name below; a swatch for every
## finish to pick from; and the button to buy or equip it. Cosmetic only:
## every roll stays fair. Params: {"id": String}.

const SERIES := {
	"ivory": "Classic · Original", "ruby": "Rare · Gemstone", "mint": "Rare · Fresh", "gold": "Epic · Golden hour",
	"galaxy": "Epic · Cosmos", "midnight": "Legendary · Metal", "royal-dice": "Legendary · Crest", "aurora": "Legendary · Festival series",
}
const BLURBS := {
	"ivory": "Polished ivory with deep ink pips.", "ruby": "Rich red resin with pearl pips.", "mint": "Cool mint with forest pips.",
	"gold": "Warm gold with chocolate pips.", "galaxy": "Violet with starlight pips.", "midnight": "Brushed dark metal with gold pips.",
	"royal-dice": "Royal purple with gold pips.", "aurora": "Prismatic glass with a soft light trail.",
}

var _id := "aurora"
var _stage: Control
var _dice: DiceView
var _title: Label
var _series: Label
var _blurb: Label
var _swatches: HBoxContainer
var _action: CtaButton
var _time := 0.0


func setup(params: Dictionary) -> void:
	_id = params.get("id", App.profiles.profile.dice)


func _ready() -> void:
	add_child(EmeraldBackdrop.new(Vector2(0.5, 0.42), false))
	var column := Kit.page(self, 14, 18)
	column.add_child(Kit.header("Dice Vault", "back", go_back, _open_menu, true))
	column.add_child(Kit.caps("%d collectible finishes" % Cosmetics.ids_of(Cosmetics.DICE).size(), Palette.GOLD, 15))
	column.add_child(Kit.title("Crafted for\nthe perfect roll.", 54, Palette.EMERALD_TEXT))
	column.add_child(Kit.body("Cosmetic only. Every roll stays fair.", 20, Palette.EMERALD_MUTED))
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(0, 420)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_orbit)
	_stage.resized.connect(func() -> void:
		if is_instance_valid(_dice):
			_dice.position = _stage.size / 2.0 - Vector2(150, 150)
	)
	column.add_child(_stage)
	_series = Kit.caps("", Palette.GOLD, 14)
	_series.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_series)
	_title = Kit.title("", 44, Palette.EMERALD_TEXT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_blurb = Kit.body("", 19, Palette.EMERALD_MUTED)
	_blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_blurb)
	_swatches = HBoxContainer.new()
	_swatches.alignment = BoxContainer.ALIGNMENT_CENTER
	_swatches.add_theme_constant_override("separation", 12)
	column.add_child(_swatches)
	_action = CtaButton.new("", "primary", false, 96)
	_action.pressed.connect(func() -> void:
		Purchase.act(self, _id)
		_paint()
	)
	column.add_child(_action)
	var fair := RichTextLabel.new()
	fair.bbcode_enabled = true
	fair.fit_content = true
	fair.scroll_active = false
	fair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fair.add_theme_font_size_override("normal_font_size", 17)
	fair.add_theme_font_size_override("bold_font_size", 17)
	fair.add_theme_color_override("default_color", Palette.EMERALD_MUTED)
	fair.text = "[center][b]FAIR PLAY[/b]  Appearance never changes your odds.[/center]"
	column.add_child(fair)
	_pick(_id)


func go_back() -> void:
	App.router.go(App.STORE, {"kind": Cosmetics.DICE})


func _process(delta: float) -> void:
	_time += delta
	_stage.queue_redraw()


func _draw_orbit() -> void:
	var c := _stage.size / 2.0
	var r := minf(c.x, c.y) * 0.9
	Textures.draw_at(_stage, Textures.soft(), c, r * 1.1, Color(DiceSkins.face(_id), 0.18))
	Smooth.ring(_stage, c, r * 0.72, 1.5, Color(1, 1, 1, 0.1))
	_stage.draw_set_transform(c, 0.0, Vector2(1.0, 0.36))
	Smooth.ring(_stage, Vector2.ZERO, r * 1.05, 2.5, Color(1, 1, 1, 0.09))
	_stage.draw_set_transform(Vector2.ZERO)
	for i in 2:
		var a := _time * (0.6 + i * 0.25) + i * PI
		var at := c + Vector2(cos(a) * r * 1.05, sin(a) * r * 0.38)
		Textures.draw_at(_stage, Textures.soft(), at, 14.0, Color(Palette.GOLD, 0.9))
		Smooth.circle(_stage, at, 5, Palette.GOLD_LIGHT)
	Textures.draw_at(_stage, Textures.soft(), c + Vector2(0, r * 0.62), Vector2(r * 0.55, r * 0.12), Color(0, 0, 0, 0.45))


func _pick(id: String) -> void:
	_id = id
	if _dice != null:
		_dice.queue_free()
	_dice = DiceView.new(300)
	_dice.showcase = true
	_dice.skin = id
	_dice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_dice)
	_dice.scale = Vector2(0.6, 0.6)
	_dice.pivot_offset = Vector2(150, 150)
	_dice.create_tween().tween_property(_dice, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_dice.position = _stage.size / 2.0 - Vector2(150, 150)
	_series.text = SERIES.get(id, "").to_upper()
	_title.text = Cosmetics.name_of(id)
	_blurb.text = BLURBS.get(id, "")
	App.feedback.tap()
	_paint()


func _paint() -> void:
	for child in _swatches.get_children():
		child.queue_free()
	for id in Cosmetics.ids_of(Cosmetics.DICE):
		var swatch := Control.new()
		swatch.custom_minimum_size = Vector2(72, 72)
		swatch.mouse_filter = Control.MOUSE_FILTER_STOP
		var chosen: bool = id == _id
		swatch.draw.connect(func() -> void:
			var rect := Rect2(Vector2.ZERO, swatch.size)
			Smooth.rounded_rect(swatch, rect, 18, Palette.GOLD if chosen else Color(1, 1, 1, 0.1))
			var inner := rect.grow(-5)
			Smooth.rounded_rect(swatch, inner, 14, Color(0.05, 0.12, 0.08))
			var face := inner.grow(-6)
			Smooth.rounded_rect(swatch, face, 11, DiceSkins.face(id).darkened(0.08))
			Smooth.rounded_rect(swatch, Rect2(face.position, Vector2(face.size.x, face.size.y * 0.5)), 11, Color(1, 1, 1, 0.14))
			if not App.profiles.profile.owns(id):
				Icon.paint(swatch, "lock", Rect2(rect.end - Vector2(26, 26), Vector2(20, 20)), Color(1, 1, 1, 0.85))
		)
		swatch.gui_input.connect(func(event: InputEvent) -> void:
			var tap := event as InputEventMouseButton
			if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
				_pick(id)
		)
		_swatches.add_child(swatch)
	var equipped := Purchase.is_equipped(_id)
	_action.set_label(("Equipped  ✓" if equipped else Purchase.label(_id)).to_upper())
	_action.set_kind("ghost" if equipped else "primary")


func _open_menu() -> void:
	Sheet.text_page(self, "How our dice work", [
		["Secure random", "Every roll uses the phone's secure random source, the same kind used for encryption."],
		["Cosmetic only", "A finish changes how the dice looks, never what it rolls."],
	])

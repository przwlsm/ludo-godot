extends Control
## Pawn Atelier: "Make every move feel legendary." The chosen signature pawn
## turns on its pedestal in a soft spotlight (drag to spin it); a switch picks
## between the three crown finishes; rarity, finish and set bonus below; the
## rest of the collection in a row to pick from; and the button to buy or
## equip it. An equipped pawn crowns your pieces in every match.
## Params: {"id": String}.

const FEATURED := ["ruby-regent", "ivory-crown", "obsidian-king"]
const DETAILS := {
	"classic-pawn": ["Classic", "Lacquer", "None"],
	"ruby-regent": ["Legendary", "Crystal gloss", "Live trail"],
	"ivory-crown": ["Epic", "Polished bone", "Soft glow"],
	"obsidian-king": ["Legendary", "Volcanic glass", "Shadow trail"],
	"emerald-crown": ["Rare", "Jade lacquer", "Leaf sparks"],
	"sapphire-crown": ["Rare", "Ocean gloss", "Bubbles"],
	"gold-crown": ["Epic", "Gilded", "Gold dust"],
}

var _id := "ruby-regent"
var _stage: Control
var _showcase: Showcase3D
var _stats: HBoxContainer
var _action: CtaButton
var _switch: Segmented
var _plate: Label


func setup(params: Dictionary) -> void:
	_id = params.get("id", App.profiles.profile.pawn if App.profiles.profile.pawn != Cosmetics.DEFAULT_PAWN else "ruby-regent")


func _ready() -> void:
	var column := Kit.page(self, 14, 18)
	column.add_child(Kit.header("Pawn Atelier", "back", go_back, func() -> void: App.router.go(App.COLLECTION)))
	var content := ScreenKit.scroller(column, 16)
	content.add_child(Kit.caps("Your signature piece", Palette.GOLD_TEXT, 15))
	var headline := RichTextLabel.new()
	headline.bbcode_enabled = true
	headline.fit_content = true
	headline.scroll_active = false
	headline.add_theme_font_override("normal_font", UiTheme.display_font())
	headline.add_theme_font_size_override("normal_font_size", 54)
	headline.add_theme_color_override("default_color", Palette.TEXT)
	headline.text = "Make every move\nfeel [color=#%s]legendary.[/color]" % Palette.LUDO_RED.to_html(false)
	headline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(headline)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(0, 520)
	_stage.draw.connect(func() -> void:
		var c := Vector2(_stage.size.x / 2.0, _stage.size.y * 0.46)
		Smooth.circle(_stage, c, _stage.size.y * 0.42, Color(Palette.LUDO_RED, 0.06))
		Smooth.circle(_stage, c, _stage.size.y * 0.34, Color(1, 1, 1, 0.55))
		Smooth.ring(_stage, c, _stage.size.y * 0.34, 2, Color(0, 0, 0, 0.05))
	)
	content.add_child(_stage)
	_plate = Kit.caps("", Color("#8a6a40"), 14)
	_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_plate)

	_switch = Segmented.new(["Ruby", "Ivory", "Obsidian"], maxi(0, FEATURED.find(_id)), "light", [], 80)
	_switch.changed.connect(func(i: int) -> void: _pick(FEATURED[i]))
	content.add_child(_switch)
	_stats = HBoxContainer.new()
	_stats.add_theme_constant_override("separation", 0)
	content.add_child(_stats)
	content.add_child(_collection())
	_action = CtaButton.new("", "danger", true, 100)
	_action.pressed.connect(func() -> void:
		Purchase.act(self, _id)
		_paint()
	)
	column.add_child(_action)
	_pick(_id)


func go_back() -> void:
	App.router.go(App.STORE, {"tab": 2})


func _pick(id: String) -> void:
	_id = id
	if FEATURED.has(id):
		_switch.index = FEATURED.find(id)
		_switch.queue_redraw()
	if _showcase != null:
		_showcase.queue_free()
	var color: Color = Color("#cfc6b4")
	match id:
		"ruby-regent": color = Color("#c43c3c")
		"ivory-crown": color = Color("#efe4cf")
		"obsidian-king": color = Color("#2c2b30")
		"emerald-crown": color = Color("#3f9a5f")
		"sapphire-crown": color = Color("#3f78c0")
		"gold-crown": color = Color("#d9a443")
	_showcase = Showcase3D.new(Showpieces.pawn_on_pedestal(color, Cosmetics.name_of(id).left(1)), 7.0, 1.5)
	_showcase.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_showcase)
	_showcase.modulate.a = 0.0
	_showcase.create_tween().tween_property(_showcase, "modulate:a", 1.0, 0.3)
	_plate.text = Cosmetics.name_of(id).to_upper()
	App.feedback.tap()
	_paint()


func _paint() -> void:
	for child in _stats.get_children():
		child.queue_free()
	var detail: Array = DETAILS.get(_id, ["Classic", "Lacquer", "None"])
	for i in 3:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", 4)
		var caption := Kit.caps(["Rarity", "Finish", "Set bonus"][i], Palette.SUBTLE, 13)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(caption)
		var value := UiTheme.label(detail[i], UiTheme.CAPTION, Palette.TEXT, 700)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(value)
		_stats.add_child(cell)
		if i < 2:
			var line := ColorRect.new()
			line.color = Palette.BORDER
			line.custom_minimum_size = Vector2(1.5, 60)
			_stats.add_child(line)
	var equipped := Purchase.is_equipped(_id)
	_action.set_label(("Equipped" if equipped else ("Equip pawn" if App.profiles.profile.owns(_id) else Purchase.label(_id))).to_upper())
	_action.set_kind("quiet" if equipped else "danger")


## The other signature pawns, standing in a row; tap one to see it up close.
func _collection() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	for id in Cosmetics.ids_of(Cosmetics.PAWN):
		if FEATURED.has(id):
			continue
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		var image := TextureRect.new()
		image.texture = Art.texture("pawn_crown_" + id)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = Vector2(110, 140)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(image)
		var name := Kit.caps(Cosmetics.name_of(id).split(" ")[0], Palette.SUBTLE, 12)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(name)
		cell.gui_input.connect(func(event: InputEvent) -> void:
			var tap := event as InputEventMouseButton
			if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
				_pick(id)
		)
		row.add_child(cell)
	return row

class_name HallCards
## The Royal Road halls as cards for the Cups screen: a compact card for each
## hall, and a raised gold one for the hall in play (or up next) with its
## bounty and a play button. A card only shows; tapping it (or its button)
## emits the card's `pressed`, and the screen decides what happens.

const NUMERALS := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const ICONS := {
	"village": "yard", "merchant": "storefront", "knight": "castle", "baron": "fort",
	"duke": "shield", "king": "crown", "emperor": "stars", "legends": "hotel_class",
}


## A hall: its number and state, its icon and name, and prize and entry.
static func compact(hall: Dictionary, index: int, state: String) -> CardButton:
	var locked := state == "locked"
	var card := CardButton.new(Palette.LOW, 22, Color.TRANSPARENT, UiTheme.RADIUS_LG, 0.0)
	card.custom_minimum_size = Vector2(474, 0)
	card.glow(Vector2(1, 0), Vector2(-40, 40), 120, Color(Palette.PRIMARY, 0.05))
	card.modulate.a = 0.8 if locked else 1.0
	var column := Kit.vbox(22, true)
	card.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var number := Royal.tag("Hall %s" % NUMERALS[index], Palette.HIGH if not locked else Palette.CONTAINER, Palette.ON_VARIANT if not locked else Palette.OUTLINE)
	number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(number)
	match state:
		"won":
			top.add_child(Royal.tag("Claimed", Color(Palette.SECONDARY_C, 0.2), Palette.GOLD_DIM, UiTheme.LABEL_SM, "check_circle", false))
		"open":
			top.add_child(Royal.tag("Open", Color(Palette.PRIMARY_C, 0.25), Palette.PRIMARY, UiTheme.LABEL_SM, "lock_open", false))
		_:
			top.add_child(Symbol.new("lock", 30, Palette.OUTLINE))
	var middle := Kit.hbox(15, true)
	column.add_child(middle)
	middle.add_child(Royal.tile(ICONS.get(hall.id, "castle"), Palette.OUTLINE if locked else Palette.GOLD_DIM, 104, Palette.LOWEST if locked else Palette.CONTAINER, 59, not locked))
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(texts)
	texts.add_child(UiTheme.label(hall.name, UiTheme.TITLE_MD, Palette.ON_SURFACE, 600))
	var line := "Throne claimed" if state == "won" else ("Needs %s coins" % CurrencyChip.format(hall.entry) if locked else "Throne + %d gems" % hall.gems)
	texts.add_child(Royal.text(line, UiTheme.BODY_SM, Palette.OUTLINE if locked else Palette.ON_VARIANT))
	var inset := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.LOWEST, 0.8) if locked else Palette.CONTAINER, UiTheme.RADIUS, 0)
	box.content_margin_left = 15
	box.content_margin_right = 15
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	inset.add_theme_stylebox_override("panel", box)
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(inset)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.add_child(bottom)
	var prize := Kit.vbox(0)
	prize.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prize.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(prize)
	prize.add_child(Royal.head("Prize Pot", UiTheme.LABEL_SM, Palette.OUTLINE if locked else Palette.ON_VARIANT, 700))
	prize.add_child(Royal.head("%s Coins" % CurrencyChip.format(hall.prize), UiTheme.LABEL_MD, Palette.ON_VARIANT if locked else Palette.SECONDARY, 700))
	var entry := Royal.head("Free Entry" if hall.entry == 0 else "%s Entry" % CurrencyChip.format(hall.entry), UiTheme.LABEL_SM, Palette.OUTLINE if hall.entry == 0 or locked else Palette.ON_SURFACE, 700)
	entry.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(entry)
	return card


## The hall in play (or up next): wider, raised and gold, with its bounty and
## the button to play.
static func featured(hall: Dictionary, index: int, state: String, stage := "") -> CardButton:
	var busy := stage != ""
	var card := CardButton.new(Palette.HIGH, 22, Color.TRANSPARENT, UiTheme.RADIUS_LG, 0.0)
	card.custom_minimum_size = Vector2(533, 0)
	card.glow(Vector2(1, 1), Vector2(-60, -60), 200, Color(Palette.SECONDARY_C, 0.2))
	var column := Kit.vbox(15, true)
	card.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var number := Royal.tag("Hall %s · %s" % [NUMERALS[index], "Active" if busy else "Up next"], Palette.SECONDARY_C, Palette.ON_SECONDARY_C)
	number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(number)
	var flame := Royal.icon_label("local_fire_department", Royal.head("Unlocked" if state != "locked" else "Locked", UiTheme.LABEL_SM, Palette.GOLD_DIM, 800), Palette.GOLD_DIM, 26)
	flame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(flame)
	var middle := Kit.hbox(15, true)
	column.add_child(middle)
	middle.add_child(Royal.tile(ICONS.get(hall.id, "castle"), Palette.GOLD_DIM, 118, Palette.LOWEST, 70, true, false, 0.4))
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(texts)
	texts.add_child(Royal.head(hall.name, UiTheme.HEAD_SM, Palette.GOLD_DIM, 700))
	texts.add_child(Royal.text("Four-player knockout", UiTheme.BODY_SM, Palette.ON_VARIANT))
	var inset := PanelContainer.new()
	var box := UiTheme.card(Palette.CONTAINER, UiTheme.RADIUS, 0)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 15
	box.content_margin_bottom = 15
	inset.add_theme_stylebox_override("panel", box)
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(inset)
	var rows := Kit.vbox(7, true)
	inset.add_child(rows)
	var bounty := HBoxContainer.new()
	bounty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(bounty)
	var bounty_label := Royal.text("Grand Bounty", UiTheme.BODY_SM, Palette.ON_VARIANT)
	bounty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bounty.add_child(bounty_label)
	bounty.add_child(Royal.head("%s + %d" % [CurrencyChip.format(hall.prize), hall.gems], UiTheme.HEAD_SM, Palette.SECONDARY, 800))
	bounty.add_child(Symbol.new("diamond", 26, Palette.PRIMARY))
	var entry := HBoxContainer.new()
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(entry)
	var entry_label := Royal.text("Registration", UiTheme.BODY_SM, Palette.ON_VARIANT)
	entry_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_child(entry_label)
	entry.add_child(Royal.head("Free" if hall.entry == 0 else "%s Coins" % CurrencyChip.format(hall.entry), UiTheme.LABEL_MD, Palette.ON_SURFACE, 700))
	var label := "In progress: %s" % stage if busy else "Enter cup"
	var go := PressButton.new(label, "primary", "sports_esports", 74, UiTheme.LABEL_MD)
	go.radius = 37.0
	go.set_kind("primary")
	go.pressed.connect(card.pressed.emit)
	column.add_child(go)
	return card

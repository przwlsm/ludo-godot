class_name ProductCard
extends PanelContainer
## One Market shelf item (Figma "Village Store"): an icon, the title and what
## it gives, an optional ribbon badge, and a price button that emits `buy`.

signal buy

var info: ProductInfo


func _init(p_info: ProductInfo, icon: String, price_tone := Tones.HONEY, compact := false) -> void:
	info = p_info
	add_theme_stylebox_override("panel", Card.cream(14 if compact else 22))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var holder: BoxContainer = VBoxContainer.new() if compact else HBoxContainer.new()
	holder.add_theme_constant_override("separation", 12 if compact else 18)
	if compact:
		holder.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(holder)
	var disc := RoundButton.new(icon, Tones.PEACH, 92 if compact else 100, "", "")
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.focus_mode = Control.FOCUS_NONE
	disc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.icon_scale = 1.3  # the shelf's icons are the product: make them read
	holder.add_child(disc)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	holder.add_child(texts)
	if info.badge != "" and not compact:
		texts.add_child(Chip.new(info.badge, "star", Palette.BERRY, Palette.INK_ON_DARK, Fonts.TINY - 2, true))
	var title := UiTheme.label(info.title, Fonts.BODY + (0 if compact else 2), Palette.INK, true, 700)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if compact:
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texts.add_child(title)
	var detail := UiTheme.label(info.detail, Fonts.TINY, Palette.INK_SOFT, false, 600)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if compact:
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texts.add_child(detail)
	var price := CandyButton.new(info.price, price_tone, "", 84)
	price.font_size = Fonts.BODY
	price.custom_minimum_size.x = 150 if compact else 180
	price.accessibility_name = "Buy %s, %s" % [info.title, info.price]
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if compact else Control.SIZE_SHRINK_END
	price.pressed.connect(func() -> void: buy.emit())
	holder.add_child(price)

class_name AppHeader
extends PanelContainer
## The top bar on every tab screen, as in the design: the emblem; the avatar
## (with its online dot), level and name, which open the profile; the coins
## pill with a gold "+" (ways to earn) and the gems pill with a blue "+" (the
## store); and the bell, with a red dot while rewards are waiting. It follows
## the wallet as coins and gems change.

const HEIGHT := 148.0

var _screen: Control
var _coins: Label
var _gems: Label


func _init(screen: Control) -> void:
	_screen = screen
	custom_minimum_size = Vector2(0, HEIGHT)
	var box := UiTheme.card(Color(Palette.LOWEST, 0.85), 0, 12)
	box.content_margin_left = 30
	box.content_margin_right = 30
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	add_theme_stylebox_override("panel", box)
	# The bar's colour runs up behind the status bar and the notch.
	draw.connect(func() -> void: draw_rect(Rect2(-40, -400, size.x + 80, 400), Color(Palette.LOWEST, 0.85)))
	var row := Kit.hbox(10)
	add_child(row)
	row.add_child(_identity())
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	var profile := App.profiles.profile
	_coins = UiTheme.display_label(CurrencyChip.format(profile.coins), UiTheme.LABEL_SM, Palette.SECONDARY, 800)
	var coins := _pill("monetization_on", Palette.GOLD_DIM, _coins, Palette.SECONDARY_C, Palette.ON_SECONDARY_C)
	coins.gui_input.connect(_on_tap.bind(func() -> void: _screen.add_child(CoinsSheet.new(_screen))))
	row.add_child(coins)
	_gems = UiTheme.display_label(CurrencyChip.format(profile.gems), UiTheme.LABEL_SM, Palette.ON_SURFACE, 800)
	var gems := _pill("diamond", Palette.SKY, _gems, Palette.PRIMARY_C, Palette.ON_PRIMARY_C)
	gems.gui_input.connect(_on_tap.bind(func() -> void: App.router.go(App.STORE)))
	row.add_child(gems)
	row.add_child(_bell())
	App.profiles.changed.connect(_on_profile_changed)


## Emblem, avatar, level and name.
func _identity() -> Control:
	var row := Kit.hbox(7)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect(_on_tap.bind(func() -> void: App.router.go(App.PROFILE)))
	var emblem := TextureRect.new()
	emblem.texture = load("res://assets/icon/icon_192.png")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(54, 54)
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(emblem)
	var avatar := Control.new()
	avatar.custom_minimum_size = Vector2(56, 56)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.draw.connect(func() -> void:
		var c := avatar.size / 2.0
		Smooth.circle(avatar, c, 28, Palette.PRIMARY)
		Symbol.paint(avatar, "person", c, 33, Palette.ON_PRIMARY)
		var dot := c + Vector2(21, 21)
		Textures.draw_at(avatar, Textures.soft(), dot, 16.0, Color(Palette.MINT, 0.7))
		Smooth.circle(avatar, dot, 9, Palette.MINT)
	)
	row.add_child(avatar)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var level := UiTheme.display_label("LV. %d" % App.profiles.level().level, 18, Palette.GOLD_DIM, 800)
	level.add_theme_font_override("font", UiTheme.caps_font())
	texts.add_child(level)
	var name := UiTheme.display_label(App.profiles.profile.name, UiTheme.LABEL_SM, Palette.ON_SURFACE, 800)
	name.custom_minimum_size.x = 100
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(name)
	row.add_child(texts)
	return row


## A wallet pill: the icon, the amount and a round "+" button.
func _pill(icon: String, tint: Color, amount: Label, plus_fill: Color, plus_ink: Color) -> Control:
	var pill := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.HIGH, 0.9), UiTheme.PILL, 0)
	box.content_margin_left = 12
	box.content_margin_right = 6
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	pill.add_theme_stylebox_override("panel", box)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	var line := Kit.hbox(6, true)
	pill.add_child(line)
	line.add_child(Symbol.new(icon, 30, tint, false, 6))
	line.add_child(amount)
	var plus := Control.new()
	plus.custom_minimum_size = Vector2(36, 36)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus.draw.connect(func() -> void:
		Smooth.circle(plus, plus.size / 2.0, 18, plus_fill)
		Symbol.paint(plus, "add", plus.size / 2.0, 26, plus_ink)
	)
	line.add_child(plus)
	return pill


## The bell: a round translucent button with a glowing red dot while rewards
## are waiting; it opens every way to earn coins.
func _bell() -> Control:
	var bell := Control.new()
	bell.custom_minimum_size = Vector2(74, 74)
	bell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bell.mouse_filter = Control.MOUSE_FILTER_STOP
	var waiting := _waiting() > 0
	bell.draw.connect(func() -> void:
		var c := bell.size / 2.0
		Smooth.circle(bell, c, 37, Color(Palette.CONTAINER, 0.6))
		Symbol.paint(bell, "notifications", c, 41, Palette.ON_VARIANT)
		if waiting:
			var dot := Vector2(bell.size.x - 20, 20)
			Textures.draw_at(bell, Textures.soft(), dot, 18.0, Color(Palette.TERTIARY_C, 0.8))
			Smooth.circle(bell, dot, 9, Palette.TERTIARY_C)
	)
	bell.gui_input.connect(_on_tap.bind(func() -> void: _screen.add_child(CoinsSheet.new(_screen))))
	return bell


func _waiting() -> int:
	var count := App.profiles.claimable_count()
	if App.profiles.gift_available():
		count += 1
	if App.profiles.next_spin_cost() == LuckySpin.FREE:
		count += 1
	if App.profiles.can_rescue():
		count += 1
	count += App.profiles.missions().filter(func(m: Array) -> bool: return m[1] >= m[0].target and not m[2]).size()
	return count


func _on_tap(event: InputEvent, action: Callable) -> void:
	var tap := event as InputEventMouseButton
	if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
		App.feedback.tap()
		action.call()


func _on_profile_changed(profile: Profile) -> void:
	_coins.text = CurrencyChip.format(profile.coins)
	_gems.text = CurrencyChip.format(profile.gems)

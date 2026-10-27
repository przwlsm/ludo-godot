class_name Purchase
## Buying and equipping a cosmetic, the same way everywhere: equip it if owned,
## buy and equip it if affordable (with a fanfare), or say what is missing.
## Items without a price come from the Royal Pass.


## The button text for `id`: "Equipped", "Equip", "Buy · 240 gems" or "Royal Pass".
static func label(id: String) -> String:
	var profile := App.profiles.profile
	if is_equipped(id):
		return "Equipped"
	if profile.owns(id):
		return "Equip"
	var price := Cosmetics.price_of(id)
	if price <= 0:
		return "Royal Pass"
	return "Buy · %s %s" % [CurrencyChip.format(price), "gems" if Cosmetics.currency_of(id) == Cosmetics.GEMS else "coins"]


static func is_equipped(id: String) -> bool:
	var profile := App.profiles.profile
	match Cosmetics.kind_of(id):
		Cosmetics.BOARD:
			return profile.board == id
		Cosmetics.DICE:
			return profile.dice == id
		Cosmetics.TABLE:
			return profile.table == id
		Cosmetics.PAWN:
			return profile.pawn == id
	return false


## Does what the button says; `host` shows the toast and confetti.
static func act(host: Control, id: String) -> void:
	var profile := App.profiles.profile
	if is_equipped(id):
		return
	if profile.owns(id):
		App.profiles.equip(id)
		App.feedback.reward()
		ScreenKit.toast(host, "%s equipped" % Cosmetics.name_of(id), "check")
		return
	if Cosmetics.price_of(id) <= 0:
		App.feedback.tap()
		ScreenKit.toast(host, "Earn %s on the Royal Pass" % Cosmetics.name_of(id), "crown")
		return
	if App.profiles.buy(id):
		App.profiles.equip(id)
		App.feedback.win()
		var confetti := Confetti.new(host.size.x)
		host.add_child(confetti)
		confetti.position = Vector2(host.size.x / 2.0, -20)
		ScreenKit.toast(host, "Unlocked %s!" % Cosmetics.name_of(id), "crown")
	else:
		var gems := Cosmetics.currency_of(id) == Cosmetics.GEMS
		ScreenKit.toast(host, "Not enough %s yet: win matches and spin daily" % ("gems" if gems else "coins"), "gem" if gems else "coin")


## A small price (or owned / equipped) mark for a card.
static func tag(id: String, dark := false) -> Control:
	if is_equipped(id):
		return ScreenKit.tag("EQUIPPED", Palette.GOLD, Palette.ON_GOLD, 13)
	if App.profiles.profile.owns(id):
		return ScreenKit.tag("OWNED", Color(1, 1, 1, 0.2) if dark else Color(Palette.GREEN_FILL, 0.16), Color.WHITE if dark else Palette.GREEN, 13)
	var price := Cosmetics.price_of(id)
	if price <= 0:
		return ScreenKit.tag("PASS", Color(1, 1, 1, 0.2) if dark else Palette.SURFACE_HIGH, Color.WHITE if dark else Palette.MUTED, 13)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gems := Cosmetics.currency_of(id) == Cosmetics.GEMS
	row.add_child(Icon.new("gem" if gems else "coin", 20))
	row.add_child(UiTheme.label(WalletPill.short(price), 18, Color.WHITE if dark else Palette.TEXT, 800))
	return row

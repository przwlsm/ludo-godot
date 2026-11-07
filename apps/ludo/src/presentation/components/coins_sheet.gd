class_name CoinsSheet
extends Sheet
## Every way to earn coins, in one sheet (spec section 7): the daily gift, the
## lucky spin, the comeback rescue when coins run low, today's missions, a win
## against the computer, gems to coins, the season pass and the Weekly League,
## and (when the screen offers one) a free cup. Opened from the bell and where
## coins run short, e.g. a cup you can't afford.

var _host: Control


## `need` is how many more coins are wanted (0 to leave the line out), `for`
## what. `on_free_cup` (if given) takes the player to a free cup.
func _init(host: Control, need := 0, what := "", on_free_cup := Callable()) -> void:
	super._init("Get coins")
	_host = host
	var profiles := App.profiles
	if need > 0:
		add(Kit.body("You need %s more coins for %s." % [WalletPill.short(need), what], 20, Palette.SUBTLE))
	if profiles.can_rescue():
		_row("bolt", Palette.DANGER, "Comeback rescue", "Low on coins? Take %d, once a day" % Rescue.COINS, "+%d" % Rescue.COINS, func() -> void:
			if profiles.rescue():
				App.feedback.reward()
				ScreenKit.toast(_host, "+%d coins to get you rolling" % Rescue.COINS, "coin")
		)
	var gift_day := profiles.gift_calendar_day()
	var gift := DailyGift.reward(gift_day, profiles.is_club())
	_row("gift", Palette.LUDO_GREEN, "Daily gift · day %d of 7" % gift_day,
		("%s coins%s today" % [CurrencyChip.format(gift.coins), " + %d gems" % gift.gems if gift.gems > 0 else ""]) if profiles.gift_available() else "Claimed today · keep the streak tomorrow",
		"CLAIM" if profiles.gift_available() else "", func() -> void:
			var paid := profiles.claim_gift()
			if paid.is_empty():
				ScreenKit.toast(_host, "Today's gift is claimed. Come back tomorrow!", "gift")
				return
			App.feedback.reward()
			ScreenKit.toast(_host, "+%s coins%s" % [CurrencyChip.format(paid.coins), " · +%d gems" % paid.gems if paid.gems > 0 else ""], "gift")
	)
	_row("dice", Palette.LUDO_YELLOW, "Lucky spin", _spin_hint(), "FREE" if profiles.next_spin_cost() == LuckySpin.FREE else "", func() -> void:
		if not profiles.can_spin():
			ScreenKit.toast(_host, "That is all the spins for today" if profiles.spins_left() == 0 else "An extra spin costs %d gems" % LuckySpin.EXTRA_GEMS, "dice")
			return
		var wheel := SpinWheel.new()
		wheel.closed.connect(func() -> void: App.router.reload())
		_host.add_child(wheel)
	)
	var missions := profiles.missions()
	var ready := missions.filter(func(m: Array) -> bool: return m[1] >= m[0].target and not m[2]).size()
	var left := 0
	for m: Array in missions:
		if not m[2]:
			left += m[0].coins
	_row("check", Palette.BRAND, "Daily missions", ("%d ready to claim" % ready) if ready > 0 else ("%s coins still to earn today" % WalletPill.short(left)) if left > 0 else "All done for today", "%d READY" % ready if ready > 0 else "", func() -> void:
		var sheet := MissionsSheet.new()
		sheet.closed.connect(func() -> void: App.router.reload())
		_host.add_child(sheet)
	)
	_row("play", Palette.LUDO_BLUE, "Beat the computer", "+%d coins a win, up to %d wins a day" % [OfflineReward.WIN_COINS, OfflineReward.PAID_PER_DAY], "", func() -> void:
		App.router.go(App.MATCH, {"mode": "computer", "quick": true})
	)
	if on_free_cup.is_valid():
		_row("crown", Palette.GOLD.darkened(0.15), "Play a free cup", "Village Green costs nothing to enter", "", on_free_cup)
	_row("gem", Palette.BLUE, "Gems to coins", "%d coins for every gem, from %d gems" % [GemExchange.RATE, GemExchange.BUNDLES[0]], "", func() -> void:
		_host.add_child(_exchange_sheet())
	)
	_row("star", Palette.LUDO_RED, "Royal Pass", "Coins on every tier, gems on every 5th", "", func() -> void: App.router.go(App.PASS))
	_row("trophy", Color("#6b4fa0"), "Weekly league", "Climb a division for its prize", "", func() -> void: App.router.go(App.TOURNAMENT))


func _spin_hint() -> String:
	var profiles := App.profiles
	match profiles.next_spin_cost():
		LuckySpin.FREE:
			return "Today's first spin is free · %d a day" % LuckySpin.PER_DAY
		LuckySpin.CLUB:
			return "%d left today · free for Club members" % profiles.spins_left()
		LuckySpin.AD:
			return "%d left today · paid by an ad" % profiles.spins_left()
		LuckySpin.GEMS:
			return "%d left today · %d gems a spin" % [profiles.spins_left(), LuckySpin.EXTRA_GEMS]
	return "All %d spins used · back tomorrow" % LuckySpin.PER_DAY


## The three gem bundles; each converts at once.
func _exchange_sheet() -> Sheet:
	var sheet := Sheet.new("Gems to coins")
	sheet.add(Kit.body("One way: %d coins for every gem." % GemExchange.RATE, 20, Palette.SUBTLE, true))
	for gems: int in GemExchange.BUNDLES:
		var button := CtaButton.new("%d gems → %s coins" % [gems, CurrencyChip.format(gems * GemExchange.RATE)], "primary", true, 84)
		button.set_enabled(App.profiles.profile.gems >= gems)
		button.pressed.connect(func() -> void:
			if App.profiles.convert_gems(gems):
				App.feedback.reward()
				ScreenKit.toast(_host, "+%s coins" % CurrencyChip.format(gems * GemExchange.RATE), "coin")
				sheet.close()
		)
		sheet.add(button)
	return sheet


## A way to earn: tapping it closes the sheet, then runs `action`.
func _row(glyph: String, fill: Color, heading: String, hint: String, tag: String, action: Callable) -> void:
	var trailing: Control = ScreenKit.tag(tag, Palette.GOLD, Palette.ON_GOLD, 13) if tag != "" else null
	var row := Kit.row(glyph, fill, heading, hint, trailing)
	row.pressed.connect(func() -> void:
		App.feedback.tap()
		close()
		action.call()
	)
	add(row)

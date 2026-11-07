class_name WalletMapper
## Turns the server's answers into the player's Profile: wallet_json (coins,
## gems, XP, streak dates, piggy bank, club, record, owned items) and
## get_rewards (missions, today's spins and ads, the season pass). The server is
## the authority for everything it sends; what it doesn't know (equipped
## cosmetics, cups, the name) is kept from the phone.


## A copy of `profile` with the wallet applied; `uid` is the signed-in user.
static func apply_wallet(profile: Profile, wallet: Dictionary, uid: String) -> Profile:
	var next := profile.copy()
	next.uid = uid
	next.coins = _int(wallet, "coins", next.coins)
	next.gems = _int(wallet, "gems", next.gems)
	next.xp = _int(wallet, "xp", next.xp)
	next.games = _int(wallet, "games", next.games)
	next.wins = _int(wallet, "wins", next.wins)
	next.win_streak = _int(wallet, "streak", next.win_streak)
	next.best_streak = _int(wallet, "bestStreak", next.best_streak)
	next.piggy_coins = _int(wallet, "piggyCoins", next.piggy_coins)
	next.gift_day = _day(wallet, "lastGift")
	next.gift_streak = _int(wallet, "giftStreak", 0)
	next.rescue_day = _day(wallet, "lastRescue")
	next.spin_day = _day(wallet, "lastSpin")
	next.spin_streak = _int(wallet, "spinStreak", 0)
	next.club_until = _day(wallet, "clubUntil")
	# Items the server owns for the player are added; the store catalogues are
	# not aligned yet (spec section 11), so items only this app sells are kept.
	var owned: Variant = wallet.get("owned", [])
	if owned is Array:
		for id in owned:
			if id is String and Cosmetics.is_known(id) and not next.owned.has(id):
				next.owned.append(id)
	return next


## A copy of `profile` with get_rewards applied for `day` (today, UTC).
static func apply_rewards(profile: Profile, rewards: Dictionary, uid: String, day: int) -> Profile:
	var wallet: Variant = rewards.get("wallet", {})
	var next := apply_wallet(profile, wallet if wallet is Dictionary else {}, uid)
	var missions: Variant = rewards.get("missions", [])
	if missions is Array:
		next.missions_day = day
		next.mission_progress = {}
		next.missions_claimed.clear()
		for m in missions:
			if m is Dictionary and m.get("id", "") is String:
				next.mission_progress[m.id] = _int(m, "progress", 0)
				if m.get("claimed", false) == true:
					next.missions_claimed.append(m.id)
	if next.counts_day != day:
		next.counts_day = day
		next.counts = {}
	next.counts["spins"] = _int(rewards, "spinsToday", 0)
	var ads: Variant = rewards.get("ads", {})
	if ads is Dictionary:
		for kind in ads:
			next.counts["ad:" + str(kind)] = _int(ads, kind, 0)
	var season: Variant = rewards.get("season", {})
	if season is Dictionary:
		next.season = _int(season, "number", next.season)
		next.pass_xp = mini(RoyalPass.MAX_XP, _int(season, "xp", 0))
		next.royal = season.get("premium", false) == true
		next.claimed_free = _tiers(season.get("freeClaimed", []))
		next.claimed_royal = _tiers(season.get("premiumClaimed", []))
	return next


static func _int(data: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = data.get(key)
	return int(value) if value is int or value is float else fallback


## A server date or timestamp as a day number (-1 when absent).
static func _day(data: Dictionary, key: String) -> int:
	var value: Variant = data.get(key)
	return UtcDay.day_of(value) if value is String else -1


static func _tiers(values: Variant) -> Array[int]:
	var out: Array[int] = []
	if values is Array:
		for value in values:
			if (value is int or value is float) and int(value) >= 1 and int(value) <= RoyalPass.TIERS and not out.has(int(value)):
				out.append(int(value))
	return out

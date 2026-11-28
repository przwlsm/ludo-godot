extends Node
## Composition root (autoload "App"). The only place that picks concrete classes:
## which screens exist, where progress is saved, which puzzles ship, which
## board theme and piece family are on offer. Swap one here and nothing else
## changes.

const TITLE := "title"
const STORY := "story"
const VILLAGE := "village"
const DISTRICT := "district"
const PUZZLE := "puzzle"
const DAILY := "daily"
const MARKET := "market"
const JOURNAL := "journal"
const TUTORIAL := "tutorial"
const ACCOUNT := "account"
const FRIENDS := "friends"
const ZEN := "zen"

## Screens by name -> script path (spec §10). Adding a screen is one line here.
const SCREENS := {
	TITLE: "res://src/presentation/screens/title_screen.gd",
	STORY: "res://src/presentation/screens/story_screen.gd",
	VILLAGE: "res://src/presentation/screens/village_screen.gd",
	DISTRICT: "res://src/presentation/screens/district_map_screen.gd",
	PUZZLE: "res://src/presentation/screens/puzzle_screen.gd",
	DAILY: "res://src/presentation/screens/daily_screen.gd",
	MARKET: "res://src/presentation/screens/market_screen.gd",
	JOURNAL: "res://src/presentation/screens/journal_screen.gd",
	TUTORIAL: "res://src/presentation/screens/tutorial_screen.gd",
	ACCOUNT: "res://src/presentation/screens/account_screen.gd",
	FRIENDS: "res://src/presentation/screens/friends_screen.gd",
	ZEN: "res://src/presentation/screens/zen_screen.gd",
}

## The screen shown at start-up.
const START := TITLE
const POOL := "village"
const DAILY_POOL := "daily"

## Bottom navigation: [screen name, icon, label]. A tab whose screen isn't in
## SCREENS yet shows as "coming soon".
const TABS := [
	[VILLAGE, "home", "Village"],
	[DAILY, "calendar", "Daily"],
	[MARKET, "shop", "Market"],
	[JOURNAL, "book", "Journal"],
]

## Paintings for the title and the Village scene (swap for the Figma art).
const TITLE_ART := "res://assets/bg3.png"
const VILLAGE_ART := "res://assets/bg3.png"
## The background music (rendered by tools/render_music.gd).
const MUSIC := "res://assets/audio/music/village_loop.wav"
const MUSIC_DB := -14.0
## Softer while a puzzle is open, so it never pulls focus from thinking.
const MUSIC_PUZZLE_DB := -19.0
## Where a shared invite or challenge sends a friend who doesn't have the game.
## The referrer carries the invite code for Play's Install Referrer later.
const STORE_URL := "https://play.google.com/store/apps/details?id=com.gamestudio.mosswick"

var router := SceneRouter.new(SCREENS)
var store: KeyValueStore
var clock: Clock
var preferences: Preferences
var economy: EconomyRules
## Rewarded ads: AdMob once its plugin is set up; a demo in debug builds.
var ads: RewardedAds
var ad_rewards: AdRewards
var gift_box: GiftBox
var week_gifts: WeekGifts
## Weekend Garden: shaped-board puzzles on Saturdays and Sundays.
var weekend: WeekendEvent
var _shapes: Array[BoardShape] = []
## Local notifications: an Android plugin once added; none until then.
var reminders: Reminders
var daily_reminder: DailyReminder
var wallet: Wallet
var progress: Progress
var campaign: Campaign
var hints: HintService
var daily_lamp: DailyLamp
var daily: DailyPuzzles
var restoration: Restoration
var billing: Billing
var sounds: SoundBoard
var music: MusicLoop
var account: Account
var invites: Invites
var achievements: Achievements
var techniques: Techniques
var zen: ZenGarden
var daily_friends: DailyFriends
## Mirrors achievements to Google Play Games once that is set up.
var achievement_sync := AchievementSync.new()

## The save keys an account backs up (never the session itself).
const BACKUP_KEYS := ["progress", "wallet", "restoration", "daily", "daily_lamp", "preferences", "profile", "achievements", "techniques", "gift_box", "week_gifts", "weekend"]

var _board_themes: Array = []
var _piece_sets: Array = []
var _districts: Array[DistrictInfo] = []
var _products: Array[ProductInfo] = []
var _lessons: Array[Lesson] = []
var _achievement_list: Array[Dictionary] = []
var _bank: PuzzleBank
var _campaigns := {}  # pool -> Campaign


var _server: SupabaseClient
var _gateway: AccountGateway


func _init() -> void:
	store = FileStore.new()
	clock = SystemClock.new()
	economy = EconomyRules.from_dict(Catalog.read_json("res://data/economy.json"))
	_achievement_list = Achievements.list_from(Catalog.read_json("res://data/achievements.json"))
	_bank = FilePuzzleBank.new()
	billing = OfflineBilling.new()
	zen = ZenGarden.new(SecureRandom.new())
	ads = DemoRewardedAds.new() if OS.is_debug_build() else RewardedAds.new()
	_shapes = BoardShape.list_from(Catalog.read_json("res://data/shapes.json"))
	reminders = Reminders.new()
	# Accounts: Supabase when res://supabase.cfg names a project, else offline.
	var server := SupabaseSettings.load_active()
	_gateway = AccountGateway.new()
	if not server.is_empty():
		_server = SupabaseClient.new(server.url, server.anon_key)
		_gateway = SupabaseAccount.new(_server, SupabaseSession.new(_server, store, clock))
	_build_services()
	account = Account.new(_gateway, store, clock, PackedStringArray(BACKUP_KEYS), _summary)
	_board_themes = Catalog.load_folder("res://data/board_themes", BoardTheme.from_dict)
	# The default theme leads the Settings picker; the rest stay alphabetical.
	_board_themes.sort_custom(func(a: BoardTheme, b: BoardTheme) -> bool:
		return a.name == Preferences.DEFAULTS["board_theme"] and b.name != a.name)
	_piece_sets = Catalog.load_folder("res://data/piece_sets", PieceSet.from_dict)
	_districts = DistrictInfo.list_from(Catalog.read_json("res://data/districts.json"))
	_products = ProductInfo.list_from(Catalog.read_json("res://data/store.json"))
	_lessons = Lesson.list_from(Catalog.read_json("res://data/tutorial.json"))
	sounds = SoundBoard.new(MossSounds.build_all, func() -> bool: return preferences.flag("sound"))
	music = MusicLoop.new(MUSIC, func() -> bool: return preferences.flag("music"), MUSIC_DB)
	UiFeedback.use(MossFeedback.new(preferences, sounds))


## The services that read the save. Built again after a cloud restore, so
## every one re-reads (and re-validates) its key.
func _build_services() -> void:
	preferences = Preferences.new(store)
	wallet = Wallet.new(store, economy.start_lamps)
	progress = Progress.new(store)
	gift_box = GiftBox.new(store, wallet, SecureRandom.new(), economy)
	ad_rewards = AdRewards.new(ads, wallet, store, clock, economy, gift_box)
	week_gifts = WeekGifts.new(store, clock, wallet, economy)
	campaign = Campaign.new(POOL, _bank, progress, wallet, economy)
	campaign.gift_box = gift_box
	_campaigns = {POOL: campaign}
	daily = DailyPuzzles.new(store, clock, wallet, economy, _bank, DAILY_POOL, int(Time.get_time_zone_from_system().get("bias", 0)))
	daily.gift_box = gift_box
	daily.refresh()
	weekend = WeekendEvent.new(store, daily.today, progress, wallet, economy, _shapes, _bank.level_count(WeekendEvent.POOL))
	daily_reminder = DailyReminder.new(reminders, preferences, daily)
	daily.changed.connect(daily_reminder.refresh)
	daily_reminder.refresh()
	restoration = Restoration.new(store, wallet, Building.list_from(Catalog.read_json("res://data/buildings.json")))
	var strategies: Array[HintStrategy] = [MistakeHint.new(), DeductionHint.new(HumanSolver.standard()), RevealHint.new()]
	hints = HintService.new(strategies, wallet)
	daily_lamp = DailyLamp.new(store, clock, wallet, economy.lamps_per_day)
	daily_lamp.claim()
	invites = Invites.new(_gateway, store, clock, wallet)
	daily_friends = DailyFriends.new(_gateway, store)
	techniques = Techniques.new(store, clock)
	achievements = Achievements.new(_achievement_list, store, clock, achievement_sync, _metrics)
	# Anything that moves a number an achievement watches checks them again.
	for source: Object in [progress, restoration, daily, invites]:
		source.changed.connect(_check_achievements)
	techniques.learned.connect(func(_id: String) -> void: _check_achievements())
	preferences.changed.connect(_on_preference)


func _ready() -> void:
	add_child(sounds)
	add_child(music)
	if _server != null:
		add_child(_server)
	router.screen_changed.connect(func(screen_name: String) -> void:
		music.set_level(MUSIC_PUZZLE_DB if screen_name == PUZZLE else MUSIC_DB)
		account.back_up_if_changed())
	account.restored.connect(_on_restored)
	# After every sign-in and backup: use a waiting friend code, collect lamps.
	account.changed.connect(func() -> void:
		invites.on_account()
		daily_friends.send_waiting())
	account.start()


func _notification(what: int) -> void:
	# Leaving the app is a good moment to back up.
	if what == NOTIFICATION_APPLICATION_PAUSED and account != null:
		account.back_up_if_changed()


func _on_preference(key: String) -> void:
	if key == "music" and music != null:
		music.follow()
	if key == "reminders":
		daily_reminder.refresh()


## A cloud save came down: rebuild the services from it and start fresh.
func _on_restored() -> void:
	_build_services()
	UiFeedback.use(MossFeedback.new(preferences, sounds))
	music.follow()
	router.go(VILLAGE)


func _check_achievements() -> void:
	achievements.check()


## The numbers achievements watch.
func _metrics() -> Dictionary:
	return {
		"solved": progress.total_solved(),
		"perfect": progress.perfect_count(),
		"three_star": progress.three_star_count(),
		"streak": daily.streak(),
		"restored": restoration.restored_count(),
		"techniques": techniques.learned_count(),
		"friends": int(invites.info.get("friends", 0)),
	}


## The outfit pandas wear in a district: the player's chosen one if it is
## unlocked, else the district's own.
func outfit_for(district_id: String) -> String:
	var chosen := preferences.text("outfit")
	return chosen if chosen != "" and achievements.outfits().has(chosen) else district_id


## How far this phone's player has got, to compare with a cloud save.
func _summary() -> Dictionary:
	var solved := 0
	for pool: String in _pools():
		solved += progress.solved_count(pool)
	return {"solved": solved, "acorns": wallet.acorns}


func _pools() -> Array[String]:
	var pools: Array[String] = [POOL]
	for info in _districts:
		if info.pool != "" and not pools.has(info.pool):
			pools.append(info.pool)
	return pools


## The chosen board theme, else the first that loaded, else the built-in one.
func board_theme() -> BoardTheme:
	var wanted := preferences.text("board_theme")
	for theme: BoardTheme in _board_themes:
		if theme.name == wanted:
			return theme
	for theme: BoardTheme in _board_themes:
		if theme.name == Preferences.DEFAULTS["board_theme"]:
			return theme
	return _board_themes[0] if not _board_themes.is_empty() else BoardTheme.fallback()


func board_themes() -> Array:
	return _board_themes


## The chosen piece family (red pandas by default). Null only if no set loads.
func piece_set() -> PieceSet:
	var wanted := preferences.text("piece_set")
	for pieces: PieceSet in _piece_sets:
		if pieces.id == wanted:
			return pieces
	return _piece_sets[0] if not _piece_sets.is_empty() else null


func piece_sets() -> Array:
	return _piece_sets


## The districts shown on the Village screen, in order.
func districts() -> Array[DistrictInfo]:
	return _districts


func products() -> Array[ProductInfo]:
	return _products


func lessons() -> Array[Lesson]:
	return _lessons


## Opens a puzzle, with the tutorial first for a player who hasn't had it.
func play(params := {}) -> void:
	if not preferences.flag("tutorial_done") and not _lessons.is_empty():
		router.go(TUTORIAL, {"then": params})
	else:
		router.go(PUZZLE, params)


## Barnaby's welcome: acorns once, for finishing the tutorial. Returns how
## many were given (0 when already given). The flag rides in the backed-up
## preferences, so a restore can't hand it out twice.
func tutorial_gift() -> int:
	if preferences.flag("tutorial_gift") or economy.tutorial_gift <= 0:
		return 0
	preferences.set_value("tutorial_gift", true)
	wallet.earn_acorns(economy.tutorial_gift)
	return economy.tutorial_gift


## Opens a friend's challenge (tutorial first for a new player). False when
## its level doesn't exist here. The sender's invite code is kept for later.
func play_challenge(challenge: Challenge) -> bool:
	if challenge == null or challenge_puzzle(challenge) == null:
		return false
	invites.remember(challenge.inviter)
	invites.on_account()
	play({"challenge": challenge})
	return true


## The puzzle a challenge names, or null. Any level may be played this way;
## a challenge pays nothing and records no progress.
func challenge_puzzle(challenge: Challenge) -> Puzzle:
	if challenge.is_daily():
		return daily.puzzle_for(challenge.level) if challenge.level <= daily.today() + 1 else null
	var pool_campaign := campaign_for(challenge.pool)
	return pool_campaign.puzzle(challenge.level) if pool_campaign.pool == challenge.pool else null


## Stepping stones for a level, in a district whose twist is "stones"; else none.
func stones_for(pool: String, level: int) -> PackedInt32Array:
	var info := district_of_pool(pool)
	if info == null or info.twist != "stones":
		return PackedInt32Array()
	var found := campaign_for(pool).puzzle(level)
	return Stones.pick(found, Stones.seed_of(pool, level)) if found != null else PackedInt32Array()


## The Play Store link for a shared invite or challenge.
func store_link(invite_code := "") -> String:
	if invite_code == "":
		return STORE_URL
	return STORE_URL + "&referrer=" + ("utm_source=invite&utm_content=" + invite_code).uri_encode()


## The campaign of a district's pool. Only pools named in districts.json
## exist; anything else gets the Village campaign.
func campaign_for(pool: String) -> Campaign:
	if _campaigns.has(pool):
		return _campaigns[pool]
	if pool == WeekendEvent.POOL:
		var shaped := Campaign.new(pool, _bank, progress, wallet, economy)
		shaped.gift_box = gift_box
		_campaigns[pool] = shaped
		return shaped
	for info in _districts:
		if info.pool == pool and pool != "":
			var made := Campaign.new(pool, _bank, progress, wallet, economy)
			made.gift_box = gift_box
			_campaigns[pool] = made
			return made
	return campaign


## Open when its pool has levels and it is the Village or its building is restored.
func is_district_open(info: DistrictInfo) -> bool:
	if info == null or info.pool == "" or campaign_for(info.pool).level_count() == 0:
		return false
	return info.pool == POOL or restoration.opens_district(info.id)


## The district that plays a pool, or null.
func district_of_pool(pool: String) -> DistrictInfo:
	for info in _districts:
		if info.pool == pool:
			return info
	return null


func find_district(id: String) -> DistrictInfo:
	for info in _districts:
		if info.id == id:
			return info
	return null

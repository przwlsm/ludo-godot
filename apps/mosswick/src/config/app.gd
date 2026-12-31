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
const THEMES := "themes"
const WELCOME := "welcome"
const JOURNEY := "journey"
const TROPHIES := "trophies"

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
	THEMES: "res://src/presentation/screens/themes_screen.gd",
	WELCOME: "res://src/presentation/screens/welcome_screen.gd",
	JOURNEY: "res://src/presentation/screens/journey_screen.gd",
	TROPHIES: "res://src/presentation/screens/trophy_screen.gd",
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

## Something the player tried didn't work: the root screen shows it in a
## popup (ProblemPopup). `text` is always plain words.
signal problem(title: String, text: String)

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
var journeys: Journeys
var campaign: Campaign
var hints: HintService
var daily_lamp: DailyLamp
var perks: VillagePerks
## Buildings restored by a solve, waiting for their celebration in the Village.
var restored_waiting: Array[Building] = []
var daily: DailyPuzzles
var restoration: Restoration
var billing: Billing
## What purchases gave: lamps, and unlocks such as premium board themes.
var entitlements: Entitlements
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

## Testing: premium board themes are free in debug builds (never in release).
const FREE_THEMES_IN_DEBUG := true

## The save keys an account backs up (never the session itself).
const BACKUP_KEYS := ["progress", "wallet", "restoration", "daily", "daily_lamp", "preferences", "profile", "achievements", "techniques", "gift_box", "week_gifts", "weekend", "journeys"]

## The player chose to start offline this session (no connection): the
## welcome asks again on the next launch.
var welcome_later := false

var _content := GameContent.new()
var _achievement_list: Array[Dictionary] = []
var _bank: PuzzleBank
var _campaigns := {}  # pool -> Campaign

const BACKUP_EVERY_MS := 60_000
var _last_backup_try := -1
var _server: SupabaseClient
var _gateway: AccountGateway


func _init() -> void:
	store = FileStore.new()
	clock = SystemClock.new()
	economy = EconomyRules.from_dict(Catalog.read_json("res://data/economy.json"))
	_achievement_list = Achievements.list_from(Catalog.read_json("res://data/achievements.json"))
	_bank = FilePuzzleBank.new()
	# A demo store in debug builds so purchases can be tried; release builds
	# sell nothing until the Google Play Billing plugin is added.
	billing = DemoBilling.new() if OS.is_debug_build() else OfflineBilling.new()
	billing.failed.connect(_on_purchase_failed)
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
	_earn_keeper_title()
	_content.load_all()
	campaign.area_name = _area_name(POOL)  # the districts weren't read when it was made
	journeys.set_areas(_journey_areas())
	sounds = SoundBoard.new(MossSounds.build_all, func() -> bool: return preferences.flag("sound"))
	music = MusicLoop.new(MUSIC, func() -> bool: return preferences.flag("music"), MUSIC_DB)
	UiFeedback.use(MossFeedback.new(preferences, sounds))


## The services that read the save. Built again after a cloud restore, so
## every one re-reads (and re-validates) its key.
func _build_services() -> void:
	preferences = Preferences.new(store)
	wallet = Wallet.new(store, economy.start_lamps)
	progress = Progress.new(store)
	journeys = Journeys.new(store, progress, wallet, economy.journey_acorns)
	gift_box = GiftBox.new(store, wallet, SecureRandom.new(), economy)
	ad_rewards = AdRewards.new(ads, wallet, store, clock, economy, gift_box)
	week_gifts = WeekGifts.new(store, clock, wallet, economy)
	if entitlements != null:
		entitlements.detach()
	entitlements = Entitlements.new(store, wallet, billing, Entitlements.catalogue_from(Catalog.read_json("res://data/store.json")))
	campaign = _make_area(POOL, _area_name(POOL))
	_campaigns = {POOL: campaign}
	daily = DailyPuzzles.new(store, clock, wallet, economy, _bank, DAILY_POOL, int(Time.get_time_zone_from_system().get("bias", 0)))
	daily.gift_box = gift_box
	daily.refresh()
	weekend = WeekendEvent.new(store, daily.today, progress, wallet, economy, _shapes, _bank.level_count(WeekendEvent.POOL))
	daily_reminder = DailyReminder.new(reminders, preferences, daily)
	daily.changed.connect(daily_reminder.refresh)
	daily_reminder.refresh()
	var village := Catalog.read_json("res://data/buildings.json")
	var complete: Variant = village.get("complete")
	restoration = Restoration.new(store, wallet, Building.list_from(village), complete if complete is Dictionary else {})
	restoration.solved_in = _village_chapter_solved
	restoration.restored_now.connect(func(building: Building) -> void: restored_waiting.append(building))
	progress.changed.connect(_sync_village)
	perks = VillagePerks.new(restoration, store)
	campaign.perks = perks
	daily.perks = perks
	restoration.sync()  # chapters finished before (or in a backup) restore their buildings
	restoration.pay_gifts()  # buildings restored before their gifts existed
	daily.grant_weekly_freeze()
	restoration.changed.connect(_earn_keeper_title)
	_earn_keeper_title()
	var strategies: Array[HintStrategy] = [MistakeHint.new(), DeductionHint.new(HumanSolver.standard()), RevealHint.new()]
	hints = HintService.new(strategies, wallet)
	daily_lamp = DailyLamp.new(store, clock, wallet, economy.lamps_per_day)
	daily_lamp.extra_acorns = perks.amount.bind("daily_acorns")
	daily_lamp.claim()
	invites = Invites.new(_gateway, store, clock, wallet)
	daily_friends = DailyFriends.new(_gateway, store)
	techniques = Techniques.new(store, clock)
	achievements = Achievements.new(_achievement_list, store, clock, achievement_sync, _metrics)
	# Anything that moves a number an achievement watches checks them again.
	for source: Object in [progress, restoration, daily, invites]:
		source.changed.connect(_check_achievements)
	techniques.learned.connect(func(_id: String) -> void: _check_achievements())
	# Badges added in an update unlock at once for what the player has done.
	_check_achievements()
	preferences.changed.connect(_on_preference)
	# Last: making the areas' campaigns needs the perks above.
	journeys.set_areas(_journey_areas())


func _ready() -> void:
	add_child(sounds)
	add_child(music)
	if _server != null:
		add_child(_server)
	router.screen_changed.connect(func(screen_name: String) -> void:
		music.set_level(MUSIC_PUZZLE_DB if screen_name == PUZZLE else MUSIC_DB)
		_back_up_soon())
	account.restored.connect(_on_restored)
	# After every sign-in and backup: use a waiting friend code, collect lamps.
	account.changed.connect(func() -> void:
		invites.on_account()
		daily_friends.send_waiting())
	account.start()


## Runs `work` on a worker thread; `await App.run_task(work)` resumes when it
## is done. The wait lives here (App is never freed), so a task is always
## waited on even if the screen that asked for it closes meanwhile. `work`
## must not touch nodes. `urgent` work (a hint the player is waiting for) goes
## ahead of background work such as growing a Zen puzzle.
func run_task(work: Callable, urgent := false) -> void:
	var task := WorkerThreadPool.add_task(work, urgent)
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)


## Backs up after play, at most once a minute: building the snapshot reads
## and hashes the whole save, too much to do on every screen change.
func _back_up_soon() -> void:
	var now := Time.get_ticks_msec()
	if _last_backup_try >= 0 and now - _last_backup_try < BACKUP_EVERY_MS:
		return
	_last_backup_try = now
	account.back_up_if_changed()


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


## A failed server call the player asked for: a popup with plain words.
## `title` defaults to "No connection" or "That didn't work".
func report(reply: NetReply, title := "") -> void:
	if reply == null or reply.ok():
		return
	var heading := title
	if heading == "":
		heading = "No connection" if reply.status == NetReply.UNAVAILABLE else "That didn't work"
	problem.emit(heading, reply.message if reply.message != "" else ServerMessage.GENERIC)


## A problem that isn't a server reply (an ad that didn't play...).
func report_text(title: String, text: String) -> void:
	problem.emit(title, text)


func report_ad_failed() -> void:
	report_text("The video didn't play", "Nothing was used up. Check your connection and try again in a moment.")


## A purchase that didn't go through. Cancelling it yourself isn't a problem.
func _on_purchase_failed(_product_id: String, reason: String) -> void:
	if reason.to_lower().contains("cancel"):
		return
	report_text("Purchase didn't go through", "Nothing was charged. Please check your connection and try again.")


## Where the big PLAY goes: the first area, in map order, that is open and
## still has a level to solve (the Village, then Observatory Hill, then
## Lantern Garden). When every area is done, the Village again.
func main_pool() -> String:
	for info in _content.districts:
		if is_district_open(info) and progress.solved_count(info.pool) < campaign_for(info.pool).level_count():
			return info.pool
	return POOL


## The areas a journey goes through, in map order.
func journey_pools() -> PackedStringArray:
	var pools := PackedStringArray()
	for info in _content.districts:
		if info.pool != "":
			pools.append(info.pool)
	return pools


## [[pool, level count], ...] for Journeys (empty before the districts are read).
func _journey_areas() -> Array:
	var areas := []
	for pool in journey_pools():
		areas.append([pool, campaign_for(pool).level_count()])
	return areas


## An area's name ("Mosswick Village"), or "" before the districts are read.
func _area_name(pool: String) -> String:
	var info := district_of_pool(pool)
	return info.name if info != null else ""


## Village puzzles solved in building `index`'s chapter.
func _village_chapter_solved(index: int) -> int:
	var solved := 0
	var first := index * Restoration.PUZZLES_EACH
	for level in range(first, first + Restoration.PUZZLES_EACH):
		if progress.is_solved(POOL, level):
			solved += 1
	return solved


## A solve may have finished a building's chapter: restore it.
func _sync_village() -> void:
	restoration.sync()


## Every building restored: the player is a Village Keeper.
func _earn_keeper_title() -> void:
	if restoration.is_complete() and account != null:
		account.earn_title("village_keeper")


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
		"lantern_garden": progress.solved_count("lantern_garden"),
		"districts": _content.districts.filter(func(info: DistrictInfo) -> bool: return info.pool != "" and progress.solved_count(info.pool) > 0).size(),
		"outfits": achievements.outfits().size() if achievements != null else 0,
	}


## Notes a finished puzzle for the badges that watch how it was solved.
func note_solve(seconds: int, puzzle: Puzzle, is_daily: bool) -> void:
	var par := economy.par_seconds(puzzle.size, puzzle.band, puzzle.k) if puzzle != null else 0
	var month: int = DailyPuzzles.date_of(daily.today()).get("month", 0)
	achievements.record_solve(seconds, par, month, is_daily)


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
	for info in _content.districts:
		if info.pool != "" and not pools.has(info.pool):
			pools.append(info.pool)
	return pools


## Free themes always; a premium theme once its purchase is owned (a
## preference naming one that isn't owned falls back to the default). While
## testing, debug builds unlock them all; a release build always needs the
## purchase. Set FREE_THEMES_IN_DEBUG to false to test buying in debug.
func can_use_theme(theme: BoardTheme) -> bool:
	if theme.product == "" or entitlements.owns(theme.product):
		return true
	return FREE_THEMES_IN_DEBUG and OS.is_debug_build()


## The shelf price of a product ("" when the catalogue doesn't list it).
func price_of(product_id: String) -> String:
	return _content.price_of(product_id)


## The chosen board theme, else the default, else the first that loaded,
## else the built-in one.
func board_theme() -> BoardTheme:
	return _content.board_theme(preferences.text("board_theme"), can_use_theme)


## First launch (or still a guest): the welcome asks for a username, an avatar
## and an email before play. Not when accounts aren't set up in this build.
func needs_welcome() -> bool:
	return account.configured() and not account.signed_in() and not welcome_later


func board_themes() -> Array:
	return _content.board_themes


## The themes on the shelf, in order (GameContent.theme_shelf).
func theme_shelf() -> Array:
	return _content.theme_shelf()


## The chosen piece family (red pandas by default). Null only if no set loads.
func piece_set() -> PieceSet:
	return _content.piece_set(preferences.text("piece_set"))


func piece_sets() -> Array:
	return _content.piece_sets


## The districts shown on the Village screen, in order.
func districts() -> Array[DistrictInfo]:
	return _content.districts


## The Market's products. One marked "soon" (what it grants isn't built yet)
## shows only in debug builds, so a release never sells something that does
## nothing.
func products() -> Array[ProductInfo]:
	if OS.is_debug_build():
		return _content.products
	return _content.products.filter(func(info: ProductInfo) -> bool: return not info.soon)


func lessons() -> Array[Lesson]:
	return _content.lessons


## Opens a puzzle, with the tutorial first for a player who hasn't had it.
func play(params := {}) -> void:
	if params.is_empty():
		params = {"pool": main_pool()}
	if not preferences.flag("tutorial_done") and not _content.lessons.is_empty():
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
		_campaigns[pool] = _make_campaign(pool)
		return _campaigns[pool]
	var info := district_of_pool(pool) if pool != "" else null
	if info == null:
		return campaign
	_campaigns[pool] = _make_area(pool, info.name)
	return _campaigns[pool]


func _make_campaign(pool: String) -> Campaign:
	var made := Campaign.new(pool, _bank, progress, wallet, economy)
	made.gift_box = gift_box
	made.perks = perks
	return made


## An area of the journey: finishing it pays lamps, and later journeys turn
## its boards.
func _make_area(pool: String, area_name: String) -> Campaign:
	var made := _make_campaign(pool)
	made.area_lamps = economy.area_lamps
	made.area_name = area_name
	made.journey_turn = journeys.turn
	return made


## Open when its pool has levels and it is the Village or its building is restored.
func is_district_open(info: DistrictInfo) -> bool:
	if info == null or info.pool == "" or campaign_for(info.pool).level_count() == 0:
		return false
	return info.pool == POOL or restoration.opens_district(info.id)


## The district that plays a pool, or null.
func district_of_pool(pool: String) -> DistrictInfo:
	return _content.district_of_pool(pool)


func find_district(id: String) -> DistrictInfo:
	return _content.find_district(id)

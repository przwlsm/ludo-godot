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

var router := SceneRouter.new(SCREENS)
var store: KeyValueStore
var clock: Clock
var preferences: Preferences
var economy: EconomyRules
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

## The save keys an account backs up (never the session itself).
const BACKUP_KEYS := ["progress", "wallet", "restoration", "daily", "daily_lamp", "preferences", "profile"]

var _board_themes: Array = []
var _piece_sets: Array = []
var _districts: Array[DistrictInfo] = []
var _products: Array[ProductInfo] = []
var _lessons: Array[Lesson] = []
var _bank: PuzzleBank
var _campaigns := {}  # pool -> Campaign


var _server: SupabaseClient


func _init() -> void:
	store = FileStore.new()
	clock = SystemClock.new()
	economy = EconomyRules.from_dict(Catalog.read_json("res://data/economy.json"))
	_bank = FilePuzzleBank.new()
	billing = OfflineBilling.new()
	_build_services()
	# Accounts: Supabase when res://supabase.cfg names a project, else offline.
	var server := SupabaseSettings.load_active()
	var gateway := AccountGateway.new()
	if not server.is_empty():
		_server = SupabaseClient.new(server.url, server.anon_key)
		gateway = SupabaseAccount.new(_server, SupabaseSession.new(_server, store, clock))
	account = Account.new(gateway, store, clock, PackedStringArray(BACKUP_KEYS), _summary)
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
	campaign = Campaign.new(POOL, _bank, progress, wallet, economy)
	_campaigns = {POOL: campaign}
	daily = DailyPuzzles.new(store, clock, wallet, economy, _bank, DAILY_POOL, int(Time.get_time_zone_from_system().get("bias", 0)))
	daily.refresh()
	restoration = Restoration.new(store, wallet, Building.list_from(Catalog.read_json("res://data/buildings.json")))
	var strategies: Array[HintStrategy] = [MistakeHint.new(), DeductionHint.new(HumanSolver.standard()), RevealHint.new()]
	hints = HintService.new(strategies, wallet)
	daily_lamp = DailyLamp.new(store, clock, wallet, economy.lamps_per_day)
	daily_lamp.claim()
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
	account.start()


func _notification(what: int) -> void:
	# Leaving the app is a good moment to back up.
	if what == NOTIFICATION_APPLICATION_PAUSED and account != null:
		account.back_up_if_changed()


func _on_preference(key: String) -> void:
	if key == "music" and music != null:
		music.follow()


## A cloud save came down: rebuild the services from it and start fresh.
func _on_restored() -> void:
	_build_services()
	UiFeedback.use(MossFeedback.new(preferences, sounds))
	music.follow()
	router.go(VILLAGE)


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


## The campaign of a district's pool. Only pools named in districts.json
## exist; anything else gets the Village campaign.
func campaign_for(pool: String) -> Campaign:
	if _campaigns.has(pool):
		return _campaigns[pool]
	for info in _districts:
		if info.pool == pool and pool != "":
			var made := Campaign.new(pool, _bank, progress, wallet, economy)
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

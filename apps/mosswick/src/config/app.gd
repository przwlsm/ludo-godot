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

var _board_themes: Array = []
var _piece_sets: Array = []
var _districts: Array[DistrictInfo] = []
var _products: Array[ProductInfo] = []


func _init() -> void:
	store = FileStore.new()
	clock = SystemClock.new()
	economy = EconomyRules.from_dict(Catalog.read_json("res://data/economy.json"))
	preferences = Preferences.new(store)
	wallet = Wallet.new(store, economy.start_lamps)
	progress = Progress.new(store)
	var bank := FilePuzzleBank.new()
	campaign = Campaign.new(POOL, bank, progress, wallet, economy)
	daily = DailyPuzzles.new(store, clock, wallet, economy, bank, DAILY_POOL, int(Time.get_time_zone_from_system().get("bias", 0)))
	daily.refresh()
	restoration = Restoration.new(store, wallet, Building.list_from(Catalog.read_json("res://data/buildings.json")))
	billing = OfflineBilling.new()
	var strategies: Array[HintStrategy] = [MistakeHint.new(), DeductionHint.new(HumanSolver.standard()), RevealHint.new()]
	hints = HintService.new(strategies, wallet)
	daily_lamp = DailyLamp.new(store, clock, wallet, economy.lamps_per_day)
	daily_lamp.claim()
	_board_themes = Catalog.load_folder("res://data/board_themes", BoardTheme.from_dict)
	# The default theme leads the Settings picker; the rest stay alphabetical.
	_board_themes.sort_custom(func(a: BoardTheme, b: BoardTheme) -> bool:
		return a.name == Preferences.DEFAULTS["board_theme"] and b.name != a.name)
	_piece_sets = Catalog.load_folder("res://data/piece_sets", PieceSet.from_dict)
	_districts = DistrictInfo.list_from(Catalog.read_json("res://data/districts.json"))
	_products = ProductInfo.list_from(Catalog.read_json("res://data/store.json"))
	UiFeedback.use(MossFeedback.new(preferences))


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


func find_district(id: String) -> DistrictInfo:
	for info in _districts:
		if info.id == id:
			return info
	return null

extends Node
## Composition root (autoload "App"). The only place that picks concrete classes:
## which screens exist, which random source rolls the dice, which AI plays, where
## progress is saved. Swap an implementation here and nothing else changes.

const WELCOME := "welcome"
const HOME := "home"
## The table finder: Play Online, Vs Computer and Play with Friends.
const MATCH := "match"
const GAME := "game"
const CUPS := "cups"
const BRACKET := "bracket"
## The Royal Road arena map.
const ROAD := "road"
const FRIENDS := "friends"
const STORE := "store"
const ATELIER := "atelier"
const VAULT := "vault"
const PROFILE := "profile"
const COLLECTION := "collection"
const THRONE := "throne"
const SETTINGS := "settings"
const PASS := "pass"
const TOURNAMENT := "tournament"

const SCREENS := {
	WELCOME: "res://src/presentation/screens/welcome_screen.gd",
	HOME: "res://src/presentation/screens/home_screen.gd",
	MATCH: "res://src/presentation/screens/match_screen.gd",
	GAME: "res://src/presentation/screens/game_screen.gd",
	CUPS: "res://src/presentation/screens/cups_screen.gd",
	BRACKET: "res://src/presentation/screens/cup_bracket_screen.gd",
	ROAD: "res://src/presentation/screens/road_screen.gd",
	FRIENDS: "res://src/presentation/screens/friends_screen.gd",
	STORE: "res://src/presentation/screens/store_screen.gd",
	ATELIER: "res://src/presentation/screens/atelier_screen.gd",
	VAULT: "res://src/presentation/screens/vault_screen.gd",
	PROFILE: "res://src/presentation/screens/profile_screen.gd",
	COLLECTION: "res://src/presentation/screens/collection_screen.gd",
	THRONE: "res://src/presentation/screens/throne_screen.gd",
	SETTINGS: "res://src/presentation/screens/settings_screen.gd",
	PASS: "res://src/presentation/screens/royal_pass_screen.gd",
	TOURNAMENT: "res://src/presentation/screens/tournament_screen.gd",
}

var router := SceneRouter.new(SCREENS)
var preferences: Preferences
var profiles: ProfileService
var cups: CupService
var tournament: TournamentService
var feedback: GameFeedback
var music: MusicPlayer
var friends: FriendDirectory
## Guest or member, and the server wallet (offline when no server is set).
var account: AccountService

var _http: SupabaseHttp


func _init() -> void:
	var store := FileStore.new()
	var clock := SystemClock.new()
	preferences = Preferences.new(store)
	profiles = ProfileService.new(store, clock, SecureRandom.new())
	cups = CupService.new(store, profiles, SecureRandom.new())
	tournament = TournamentService.new(store, clock, profiles)
	feedback = GameFeedback.new(preferences)
	music = MusicPlayer.new(preferences)
	friends = LocalFriendDirectory.new(store)
	var auth := AuthGateway.new()
	var wallet := WalletGateway.new()
	var server := ServerConfig.load_active()
	if not server.is_empty():
		_http = SupabaseHttp.new(server.url, server.anon_key)
		auth = SupabaseAuth.new(_http, store, clock)
		wallet = SupabaseWallet.new(_http, auth, clock)
	account = AccountService.new(auth, wallet, profiles)
	UiFeedback.use(AppUiFeedback.new(feedback, preferences))
	Palette.use_scheme(scheme())


func _ready() -> void:
	add_child(feedback)
	add_child(music)
	router.screen_changed.connect(music.follow_screen)
	if _http != null:
		add_child(_http)
	account.start()


## The colour scheme to show: the player's choice, or the phone's own setting.
func scheme() -> String:
	match preferences.appearance():
		"day":
			return Palette.DAY
		"night":
			return Palette.NIGHT
	if DisplayServer.is_dark_mode_supported():
		return Palette.NIGHT if DisplayServer.is_dark_mode() else Palette.DAY
	return Palette.NIGHT


func new_session(setup: MatchSetup) -> GameSession:
	var colors := PlayerColors.seat_colors(setup.players)
	var state := GameEngine.create_game(colors, setup.teams, setup.variant)
	var controllers := {}
	for i in colors.size():
		var human := i == 0 or not setup.vs_computer
		controllers[colors[i]] = HumanController.new() if human else AIController.new(_strategy(setup.difficulty))
	return GameSession.new(state, controllers, SecureRandom.new())


## Plays for the person when they turn on Auto in a match.
func assist_strategy() -> MoveStrategy:
	return HeuristicMoveStrategy.new()


func _strategy(difficulty: String) -> MoveStrategy:
	if difficulty == MatchSetup.EASY:
		return RandomMoveStrategy.new(SecureRandom.new())
	return HeuristicMoveStrategy.new()

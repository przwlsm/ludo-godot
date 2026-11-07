class_name SupabaseWallet
extends WalletGateway
## Adapter: the server wallet over Supabase RPC, one call per server function
## (docs/game-spec.md). Answers are mapped onto the Profile by WalletMapper.
## Like the reference client, a Postgres error code (P0001 and friends) is a
## refusal under a game rule; anything else means the server is unavailable.

const WALLET := "wallet"
const REWARDS := "rewards"

var _http: SupabaseHttp
var _auth: AuthGateway
var _clock: Clock


func _init(http: SupabaseHttp, auth: AuthGateway, clock: Clock) -> void:
	_http = http
	_auth = auth
	_clock = clock


func get_wallet(profile: Profile) -> ServerReply:
	return await _call(profile, "get_wallet", {}, WALLET)


func get_rewards(profile: Profile) -> ServerReply:
	return await _call(profile, "get_rewards", {}, REWARDS)


func claim_daily_gift(profile: Profile) -> ServerReply:
	return await _call(profile, "claim_daily_gift", {}, WALLET)


func claim_rescue(profile: Profile) -> ServerReply:
	return await _call(profile, "claim_rescue", {}, WALLET)


func spin_daily(profile: Profile) -> ServerReply:
	var answer: Variant = await _rpc("spin_daily", {})
	if answer is ServerReply:
		return answer
	var body: Dictionary = answer
	var reward: Dictionary = body.get("reward", {})
	var wallet: Dictionary = body.get("wallet", {})
	var next := WalletMapper.apply_wallet(profile, wallet, _uid())
	if next.counts_day != _day():
		next.counts_day = _day()
		next.counts = {}
	next.counts["spins"] = int(body.get("spinsToday", 0))
	return ServerReply.success(next, {
		"slot": int(reward.get("slot", 0)), "kind": str(reward.get("kind", "")),
		"amount": int(reward.get("amount", 0)), "streak_bonus": int(reward.get("streakBonus", 0)),
	})


func claim_mission(profile: Profile, mission_id: String) -> ServerReply:
	return await _call(profile, "claim_mission", {"p_mission_id": mission_id}, REWARDS)


func buy_season_premium(profile: Profile) -> ServerReply:
	return await _call(profile, "buy_season_premium", {}, REWARDS)


func claim_season_tier(profile: Profile, tier: int, premium: bool) -> ServerReply:
	return await _call(profile, "claim_season_tier", {"p_tier": tier, "p_premium": premium}, REWARDS)


func convert_gems(profile: Profile, gems: int) -> ServerReply:
	return await _call(profile, "convert_gems", {"p_gems": gems}, WALLET)


func purchase_item(profile: Profile, item_id: String, expected_price: int) -> ServerReply:
	return await _call(profile, "purchase_item", {"p_item_id": item_id, "p_expected_price": expected_price}, WALLET)


func award_match(profile: Profile, match_id: String, won: bool, eligible: bool, stats: MatchStats) -> ServerReply:
	return await _call(profile, "award_match", {
		"p_match_id": match_id, "p_won": won, "p_eligible": eligible,
		"p_sixes": stats.sixes, "p_captures": stats.captures, "p_home": stats.coins_home,
	}, WALLET)


func claim_vault(profile: Profile, coins: int) -> ServerReply:
	return await _call(profile, "claim_vault", {"p_coins": coins}, WALLET)


func claim_ad_reward(profile: Profile, kind: String) -> ServerReply:
	return await _call(profile, "claim_ad_reward", {"p_kind": kind}, WALLET)


## Calls `fn` and maps its answer (a wallet or a rewards bundle) onto `profile`.
func _call(profile: Profile, fn: String, args: Dictionary, shape: String) -> ServerReply:
	var answer: Variant = await _rpc(fn, args)
	if answer is ServerReply:
		return answer
	var body: Dictionary = answer
	if shape == REWARDS:
		return ServerReply.success(WalletMapper.apply_rewards(profile, body, _uid(), _day()))
	return ServerReply.success(WalletMapper.apply_wallet(profile, body, _uid()))


## The answer's JSON object, or a ServerReply when the call did not work.
func _rpc(fn: String, args: Dictionary) -> Variant:
	var token: String = await _auth.access_token()
	if token == "":
		return ServerReply.refused("Sign in to use your wallet.")
	var answer: Dictionary = await _http.send(HTTPClient.METHOD_POST, "/rest/v1/rpc/" + fn, args, token)
	return classify(answer)


func _uid() -> String:
	return str(_auth.user().get("id", ""))


func _day() -> int:
	return _clock.now_unix() / 86400


## The body when the call worked (a JSON object), else the ServerReply for it.
static func classify(answer: Dictionary) -> Variant:
	var status: int = answer.get("status", 0)
	var body: Variant = answer.get("body")
	if status >= 200 and status < 300 and body is Dictionary:
		return body
	if body is Dictionary:
		var code := str(body.get("code", ""))
		var message := str(body.get("message", ""))
		var declined := RegEx.create_from_string("^[0-9A-Z]{5}$").search(code) != null and not code.begins_with("PGRST")
		if declined:
			return ServerReply.refused(message if message != "" else "The server said no.")
		if status == 401:
			return ServerReply.refused("Please sign in again.")
	return ServerReply.unavailable()

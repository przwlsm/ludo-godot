class_name ProfileService
extends RefCounted
## The player's progress: loads it, applies Progression rules, saves after every
## change and tells screens through `changed`. Seasons follow the calendar month
## (UTC); the lucky spin and daily missions follow the UTC day.

signal changed(profile: Profile)

const KEY := "profile"
const SECONDS_PER_DAY := 86400
## Season 1 is January 2026.
const FIRST_SEASON_YEAR := 2026

var profile: Profile

var _store: KeyValueStore
var _clock: Clock
var _random: RandomProvider


## `random` picks lucky-spin slots; tests that never spin may leave it out.
func _init(store: KeyValueStore, clock: Clock, random: RandomProvider = null) -> void:
	_store = store
	_clock = clock
	_random = random
	profile = Profile.from_dict(store.load_dict(KEY))
	var current := Progression.start_season(profile, season())
	if current != profile:
		_commit(current)


func season() -> int:
	var date := Time.get_date_dict_from_unix_time(_clock.now_unix())
	return (date.year - FIRST_SEASON_YEAR) * 12 + date.month


func day() -> int:
	return _clock.now_unix() / SECONDS_PER_DAY


## Whole days left in this season, counting today.
func season_days_left() -> int:
	var date := Time.get_date_dict_from_unix_time(_clock.now_unix())
	var next := {"year": date.year + (1 if date.month == 12 else 0), "month": date.month % 12 + 1, "day": 1}
	var ends := Time.get_unix_time_from_datetime_dict(next)
	return maxi(1, ceili(float(ends - _clock.now_unix()) / SECONDS_PER_DAY))


## Pays `color` for a finished match and returns what it earned.
func record_match(state: GameState, color: String, stats: MatchStats) -> MatchReward:
	var reward := Progression.match_reward(placement_of(state, color), state.player_count(), stats)
	var counts := Missions.match_counts(reward.won(), stats, state.player_count(), GameVariant.variant_of(state))
	_commit(Missions.record(Progression.apply_match(profile, reward), day(), counts))
	return reward


## 1 for the winner (and their partner in a team game), then finishing order.
static func placement_of(state: GameState, color: String) -> int:
	if color == state.winner or (state.winner != "" and state.partner_of(state.winner) == color):
		return 1
	return GameVariant.standings(state).find(color) + 1


func claim_tier(tier: int, royal: bool) -> Reward:
	var next := Progression.claim_tier(profile, tier, royal)
	if next == null:
		return null
	_commit(next)
	return RoyalPass.reward(tier, royal)


func unlock_royal() -> bool:
	return _try(Progression.unlock_royal(profile))


func buy_tier() -> bool:
	return _try(Progression.buy_tier(profile))


func buy(item_id: String) -> bool:
	return _try(Progression.buy(profile, item_id))


func equip(item_id: String) -> bool:
	return _try(Progression.equip(profile, item_id))


func rename(new_name: String) -> void:
	_commit(Progression.rename(profile, new_name))


func claimable_count() -> int:
	return Progression.claimable(profile).size()


func daily_available() -> bool:
	return Progression.daily_available(profile, day())


## The streak the next spin would reach.
func next_daily_streak() -> int:
	return Progression.daily_streak_on(profile, day())


## Seconds until tomorrow's spin and missions (UTC midnight).
func seconds_to_reset() -> int:
	return (day() + 1) * SECONDS_PER_DAY - _clock.now_unix()


## Spins today's wheel. Returns the slot it lands on, or -1 if already spun.
func spin() -> int:
	var slot := LuckySpin.pick(_random)
	if not _try(LuckySpin.spin(profile, day(), slot)):
		return -1
	return slot


## Today's missions with their progress: [mission, done, claimed] each.
func missions() -> Array:
	var out := []
	for mission: Dictionary in Missions.for_day(day()):
		out.append([mission, Missions.progress(profile, day(), mission.id), Missions.claimed(profile, day(), mission.id)])
	return out


func claim_mission(id: String) -> bool:
	return _try(Missions.claim(profile, day(), id))


## Applies a rule from another feature (a cup entry, a tournament prize):
## `change` takes the current Profile and returns the new one, or null to
## refuse. Returns whether it was applied.
func update(change: Callable) -> bool:
	return _try(change.call(profile))


func _try(next: Profile) -> bool:
	if next == null:
		return false
	_commit(next)
	return true


func _commit(next: Profile) -> void:
	profile = next
	_store.save_dict(KEY, profile.to_dict())
	changed.emit(profile)

class_name ProfileService
extends RefCounted
## The player's wallet and progress, and the one door screens use to change
## them: loads the profile, applies the rules (docs/game-spec.md), saves after
## every change and tells screens through `changed`. Each action mirrors one
## server function (claim_daily_gift, spin_daily, award_match, ...), so a
## Supabase-backed service can take this one's place without screens changing.
## Seasons follow the calendar month (UTC); daily things follow the UTC day.

signal changed(profile: Profile)

const KEY := "profile"
const SECONDS_PER_DAY := 86400
## Season 1 is January 2026.
const FIRST_SEASON_YEAR := 2026

var profile: Profile

var _store: KeyValueStore
var _clock: Clock
var _random: RandomProvider
var _guest := false


## `random` picks lucky-spin slots and a new player's id; tests that never spin
## may leave it out.
func _init(store: KeyValueStore, clock: Clock, random: RandomProvider = null) -> void:
	_store = store
	_clock = clock
	_random = random
	profile = Profile.from_dict(store.load_dict(KEY))
	var current := Progression.start_season(profile, season())
	if current.uid == "" and _random != null:
		current = current.copy()
		current.uid = _new_uid()
	if current != profile:
		_commit(current)


# ---------- time ----------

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


## Seconds until tomorrow's gift, spins and missions (UTC midnight).
func seconds_to_reset() -> int:
	return (day() + 1) * SECONDS_PER_DAY - _clock.now_unix()


# ---------- account ----------

## Guests have no wallet (spec section 0): their winnings go to the Guest
## Vault. Set by AccountService; with no server the phone's player is a member.
func is_member() -> bool:
	return not _guest


func set_guest(guest: bool) -> void:
	if guest != _guest:
		_guest = guest
		changed.emit(profile)


func is_club() -> bool:
	return profile.is_club(day())


## {level, into, need} from total XP.
func level() -> Dictionary:
	return Leveling.info(profile.xp)


# ---------- matches ----------

## Pays `color` for a finished offline match and returns what was actually paid.
## `eligible` is a game against the computer (pass and play is not).
func record_match(state: GameState, color: String, stats: MatchStats, eligible := true) -> MatchReward:
	var won := placement_of(state, color) == 1
	var settled := OfflineReward.settle(profile, day(), won, eligible, stats, is_member())
	_commit(settled[0])
	return settled[1]


## 1 for the winner (and their partner in a team game), then finishing order.
static func placement_of(state: GameState, color: String) -> int:
	if color == state.winner or (state.winner != "" and state.partner_of(state.winner) == color):
		return 1
	return GameVariant.standings(state).find(color) + 1


# ---------- season pass ----------

## Claims a tier; returns what it paid (empty when it can't be claimed).
func claim_tier(tier: int, royal: bool) -> Array[Reward]:
	if not _try(Progression.claim_tier(profile, tier, royal)):
		return [] as Array[Reward]
	return RoyalPass.rewards(tier, royal)


func unlock_royal() -> bool:
	return _try(Progression.unlock_royal(profile))


func claimable_count() -> int:
	return Progression.claimable(profile).size()


# ---------- store ----------

func buy(item_id: String) -> bool:
	return _try(Progression.buy(profile, item_id))


func equip(item_id: String) -> bool:
	return _try(Progression.equip(profile, item_id))


func rename(new_name: String) -> void:
	_commit(Progression.rename(profile, new_name))


func convert_gems(gems: int) -> bool:
	return _try(GemExchange.convert(profile, gems))


# ---------- daily rewards ----------

func gift_available() -> bool:
	return is_member() and DailyGift.available(profile, day())


## The calendar day (1 to 7) today's gift pays, or would pay.
func gift_calendar_day() -> int:
	return DailyGift.calendar_day(profile, day()) if gift_available() else (profile.gift_streak - 1) % DailyGift.CALENDAR.size() + 1


## Claims today's gift; returns {coins, gems} paid, or {} if it was claimed.
func claim_gift() -> Dictionary:
	if not gift_available():
		return {}
	var paid := DailyGift.reward(DailyGift.calendar_day(profile, day()), is_club())
	_try(DailyGift.claim(profile, day()))
	return paid


func can_rescue() -> bool:
	return is_member() and Rescue.can_claim(profile, day())


func rescue() -> bool:
	return can_rescue() and _try(Rescue.claim(profile, day()))


func spins_left() -> int:
	return LuckySpin.spins_left(profile, day())


## How the next spin is paid for (LuckySpin.FREE, CLUB, AD, GEMS or NONE).
func next_spin_cost() -> String:
	return LuckySpin.next_cost(profile, day())


func can_spin() -> bool:
	return is_member() and LuckySpin.can_spin(profile, day())


## The streak the day's first spin reaches (or reached, once spun).
func spin_streak() -> int:
	return LuckySpin.streak_on(profile, day()) if LuckySpin.spins_used(profile, day()) == 0 else profile.spin_streak


## Spins the wheel. Returns the slot it lands on, or -1 if no spin is allowed.
func spin() -> int:
	if not can_spin():
		return -1
	var slot := LuckySpin.pick(_random)
	return slot if _try(LuckySpin.spin(profile, day(), slot)) else -1


## Pays a watched rewarded ad of `kind` (AdRewards).
func claim_ad(kind: String) -> bool:
	return is_member() and _try(AdRewards.claim(profile, day(), kind))


## Today's missions with their progress: [mission, done, claimed] each.
func missions() -> Array:
	var out := []
	for mission: Dictionary in Missions.for_day(profile.uid, day()):
		out.append([mission, Missions.progress(profile, day(), mission.id), Missions.claimed(profile, day(), mission.id)])
	return out


func claim_mission(id: String) -> bool:
	return is_member() and _try(Missions.claim(profile, day(), id))


# ---------- other features ----------

## Takes the profile as the server has it (AccountService.sync).
func adopt(next: Profile) -> void:
	_commit(next)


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


## A random version-4 UUID, as the server's ids look.
func _new_uid() -> String:
	var hex := ""
	for i in 32:
		var digit := _random.next_int(0, 15)
		if i == 12:
			digit = 4
		elif i == 16:
			digit = 8 + digit % 4
		hex += "%x" % digit
	return "%s-%s-%s-%s-%s" % [hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4), hex.substr(16, 4), hex.substr(20)]

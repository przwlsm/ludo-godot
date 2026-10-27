class_name TournamentService
extends RefCounted
## The weekly tournament: counts the player's matches, rolls the week over on
## Mondays (UTC), and pays last week's prize into the profile.

signal changed

const KEY := "tournament"
const SECONDS_PER_WEEK := 7 * 86400
## 1970-01-01 was a Thursday; shifting by four days makes weeks start on Monday.
const MONDAY_SHIFT := 4 * 86400

var state: TournamentState

var _store: KeyValueStore
var _clock: Clock
var _profiles: ProfileService


func _init(store: KeyValueStore, clock: Clock, profiles: ProfileService) -> void:
	_store = store
	_clock = clock
	_profiles = profiles
	state = TournamentState.from_dict(store.load_dict(KEY))
	if state.week == 0:
		state.week = week()
	_commit(WeeklyTournament.settle(state, week()))


func week() -> int:
	return (_clock.now_unix() + MONDAY_SHIFT) / SECONDS_PER_WEEK


## How far through the week it is, 0 to 1.
func progress() -> float:
	var start := week() * SECONDS_PER_WEEK - MONDAY_SHIFT
	return clampf(float(_clock.now_unix() - start) / SECONDS_PER_WEEK, 0.0, 1.0)


func days_left() -> int:
	return maxi(1, ceili((1.0 - progress()) * 7.0))


func standings() -> Array:
	_roll()
	return WeeklyTournament.standings(state, progress())


func rank() -> int:
	_roll()
	return WeeklyTournament.rank(state, progress())


func record_match(won: bool) -> void:
	_roll()
	_commit(WeeklyTournament.record_match(state, won))


## Pays last week's prize. Returns what it paid (empty if nothing was due).
func claim() -> Array[Reward]:
	var claimed := WeeklyTournament.claim(state)
	var paid: Array[Reward] = []
	if claimed.is_empty():
		return paid
	paid = claimed[1]
	_profiles.update(func(p: Profile) -> Profile:
		var next := p
		for reward in paid:
			next = Progression.grant(next, reward)
		return next
	)
	_commit(claimed[0])
	return paid


func _roll() -> void:
	if state.week != week():
		_commit(WeeklyTournament.settle(state, week()))


func _commit(next: TournamentState) -> void:
	var moved := next != state
	state = next
	_store.save_dict(KEY, state.to_dict())
	if moved:
		changed.emit()

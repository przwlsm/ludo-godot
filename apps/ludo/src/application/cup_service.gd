class_name CupService
extends RefCounted
## The player's Royal Road cup: entering a hall, reporting each game, paying
## the finish. One cup at a time, saved so it survives closing the app.

signal changed

const KEY := "cup"

var bracket: CupBracket

var _store: KeyValueStore
var _profiles: ProfileService
var _random: RandomProvider


func _init(store: KeyValueStore, profiles: ProfileService, random: RandomProvider) -> void:
	_store = store
	_profiles = profiles
	_random = random
	bracket = CupBracket.from_dict(store.load_dict(KEY))


func active() -> bool:
	return bracket != null


## Pays the entry and seats three rivals. False without the coins, or while
## another cup is still running.
func enter(hall_id: String) -> bool:
	if bracket != null and bracket.stage() != CupBracket.DONE:
		return false
	if not _profiles.update(func(p: Profile) -> Profile: return CupRules.pay_entry(p, hall_id)):
		return false
	var pool: Array = BotNames.ALL.duplicate()
	var rivals: Array[String] = []
	while rivals.size() < Cups.PLAYERS - 1:
		var name: String = pool.pop_at(_random.next_int(0, pool.size() - 1))
		rivals.append(name)
	_save(CupRules.open(hall_id, rivals))
	return true


## Reports the player's game in the current round and pays a finished cup.
func report(won: bool) -> void:
	if bracket == null:
		return
	var next: CupBracket = null
	match bracket.stage():
		CupBracket.SEMI:
			next = CupRules.report_semi(bracket, won, _random)
		CupBracket.FINAL:
			next = CupRules.report_final(bracket, won)
	if next == null:
		return
	var settled := CupRules.award(_profiles.profile, next)
	if not settled.is_empty():
		_profiles.update(func(_p: Profile) -> Profile: return settled[0])
		next = settled[1]
	_save(next)


## The rival in the player's current game: seat 1 in the semi-final, the other
## semi-final's winner in the final.
func rival_name() -> String:
	if bracket == null:
		return "Rival"
	var seat := 1 if bracket.stage() == CupBracket.SEMI else maxi(1, bracket.semi_winners[1])
	return bracket.names[seat]


## What the finished cup paid, for the result screen.
func payout() -> Array[Reward]:
	var out: Array[Reward] = []
	if bracket != null:
		out = CupRules.payout(bracket)
	return out


## Clears a finished cup so a new one can start.
func leave() -> void:
	bracket = null
	_store.save_dict(KEY, {})
	changed.emit()


func _save(next: CupBracket) -> void:
	bracket = next
	_store.save_dict(KEY, next.to_dict())
	changed.emit()

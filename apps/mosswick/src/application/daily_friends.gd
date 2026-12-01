class_name DailyFriends
extends RefCounted
## Daily times among friends: your time on the daily puzzle goes to the
## server (the first solve of the day counts) and you see your friends'
## times on the same puzzle. A time that couldn't be sent waits on the phone
## and goes with the next try. Everything from the server is checked.

const KEY := "daily_friends"
const MAX_ROWS := 50
const MIN_SECONDS := 5
const MAX_SECONDS := 86400

var _gateway: AccountGateway
var _store: KeyValueStore
var _waiting := {}  # {"day": int, "seconds": int} or {}


func _init(gateway: AccountGateway, store: KeyValueStore) -> void:
	_gateway = gateway
	_store = store
	var saved := store.load_dict(KEY)
	var day := SafeRead.int_in(saved, "day", -1, -1, 1_000_000)
	var seconds := SafeRead.int_in(saved, "seconds", 0, 0, MAX_SECONDS)
	if day >= 0 and seconds >= MIN_SECONDS:
		_waiting = {"day": day, "seconds": seconds}


func available() -> bool:
	return _gateway.configured() and not _gateway.user().is_empty()


## Sends today's time (keeping it to send later if that fails).
func post(day: int, seconds: int) -> void:
	seconds = clampi(seconds, MIN_SECONDS, MAX_SECONDS)
	_waiting = {"day": day, "seconds": seconds}
	_store.save_dict(KEY, _waiting)
	await send_waiting()


## Sends a time that is still waiting, if any.
func send_waiting() -> void:
	if _waiting.is_empty() or not available():
		return
	var reply := await _gateway.post_daily_time(_waiting.day, _waiting.seconds)
	if reply.status != NetReply.UNAVAILABLE:
		_waiting = {}
		_store.save_dict(KEY, _waiting)


## Times on `day`, fastest first: data {"friends": int, "times": [{"name",
## "avatar", "seconds", "me"}]}.
func board(day: int) -> NetReply:
	if not available():
		return NetReply.refused("Sign in to see your friends' times.")
	await send_waiting()
	var reply := await _gateway.friends_daily(day)
	if not reply.ok() or not reply.data is Dictionary:
		return reply
	var rows: Array = []
	var times: Variant = reply.data.get("times")
	if times is Array:
		for row: Variant in times:
			if rows.size() >= MAX_ROWS:
				break
			if row is Dictionary:
				var seconds := SafeRead.int_in(row, "seconds", 0, 0, MAX_SECONDS)
				if seconds >= MIN_SECONDS:
					rows.append({
						"name": Account.clean_name(SafeRead.text(row, "name", "", 64)),
						"avatar": SafeRead.one_of(row, "avatar", Account.AVATARS, Account.AVATARS[0]),
						"seconds": seconds,
						"me": SafeRead.bool_of(row, "me", false),
						"title": SafeRead.one_of(row, "title", [""] + Account.TITLES.keys(), ""),
					})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.seconds < b.seconds)
	return NetReply.success({"friends": SafeRead.int_in(reply.data, "friends", 0, 0, 10_000), "times": rows})


## This week's league (Monday to Sunday): most daily puzzles solved first,
## then the least total time. data {"friends": int, "rows": [{"name",
## "avatar", "days", "seconds", "me"}]}, every row checked.
func week_board(day: int) -> NetReply:
	if not available():
		return NetReply.refused("Sign in to join your friends' league.")
	await send_waiting()
	var reply := await _gateway.friends_week(day)
	if not reply.ok() or not reply.data is Dictionary:
		return reply
	var rows: Array = []
	var listed: Variant = reply.data.get("rows")
	if listed is Array:
		for row: Variant in listed:
			if rows.size() >= MAX_ROWS:
				break
			if row is Dictionary:
				var days := SafeRead.int_in(row, "days", 0, 0, 7)
				if days > 0:
					rows.append({
						"name": Account.clean_name(SafeRead.text(row, "name", "", 64)),
						"avatar": SafeRead.one_of(row, "avatar", Account.AVATARS, Account.AVATARS[0]),
						"days": days,
						"seconds": SafeRead.int_in(row, "seconds", 0, 0, MAX_SECONDS * 7),
						"me": SafeRead.bool_of(row, "me", false),
						"title": SafeRead.one_of(row, "title", [""] + Account.TITLES.keys(), ""),
					})
	rows.sort_custom(rank_before)
	return NetReply.success({"friends": SafeRead.int_in(reply.data, "friends", 0, 0, 10_000), "rows": rows})


## League order: more days first, then less total time.
static func rank_before(a: Dictionary, b: Dictionary) -> bool:
	if a.days != b.days:
		return a.days > b.days
	return a.seconds < b.seconds

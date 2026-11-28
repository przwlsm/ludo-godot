extends MossTestSuite
## The friends league: this week's daily puzzles among friends.


class FakeGateway:
	extends AccountGateway
	var rows: Variant = []

	func configured() -> bool:
		return true

	func user() -> Dictionary:
		return {"id": "user-0001", "email": "keeper@example.com"}

	func friends_week(_day: int) -> NetReply:
		return NetReply.success({"friends": 2, "rows": rows})


func test_the_league_ranks_days_then_time() -> void:
	var gateway := FakeGateway.new()
	gateway.rows = [
		{"name": "Fern", "avatar": "woods", "days": 3, "seconds": 400, "me": false},
		{"name": "Me", "avatar": "village", "days": 4, "seconds": 900, "me": true},
		{"name": "Ember", "avatar": "dragon_roost", "days": 3, "seconds": 250, "me": false},
	]
	var reply: NetReply = await DailyFriends.new(gateway, MemoryStore.new()).week_board(20000)
	expect_true(reply.ok())
	var names := []
	for row: Dictionary in reply.data.rows:
		names.append(row.name)
	expect_eq(names, ["Me", "Ember", "Fern"])


func test_league_rows_are_checked() -> void:
	var gateway := FakeGateway.new()
	gateway.rows = [
		{"name": "Ma\u202Eple", "avatar": "space_ship", "days": 99, "seconds": -5, "me": "yes"},
		{"name": "Nobody", "days": 0, "seconds": 10},
		"junk",
	]
	var reply: NetReply = await DailyFriends.new(gateway, MemoryStore.new()).week_board(20000)
	expect_eq(reply.data.rows.size(), 1, "rows with no days and junk are dropped")
	var row: Dictionary = reply.data.rows[0]
	expect_eq(row.name, "Maple")
	expect_eq(row.avatar, Account.AVATARS[0])
	expect_eq(row.days, 7)
	expect_eq(row.seconds, 0)
	expect_false(row.me)


func test_guests_have_no_league() -> void:
	var reply: NetReply = await DailyFriends.new(AccountGateway.new(), MemoryStore.new()).week_board(20000)
	expect_eq(reply.status, NetReply.REFUSED)

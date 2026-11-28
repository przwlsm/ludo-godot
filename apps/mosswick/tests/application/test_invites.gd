extends MossTestSuite


## The server in memory: one player, the codes, and lamps waiting.
class FakeGateway:
	extends AccountGateway
	var who := {}
	var redeemed: Array[String] = []
	var answer := {"result": "joined", "paid": false}
	var waiting: Array = []
	var offline := false
	var invite := {"code": "K7P2QX", "friends": 3, "waiting": 1, "max_friends": 20, "inviter_lamps": 20, "friend_lamps": 20, "solves_needed": 5, "joined": false, "joined_paid": false, "can_join": true}

	func configured() -> bool:
		return true

	func user() -> Dictionary:
		return who

	func my_invite() -> NetReply:
		return NetReply.success(invite)

	func redeem_invite(code: String) -> NetReply:
		if offline:
			return NetReply.unavailable()
		redeemed.append(code)
		return NetReply.success(answer)

	func collect_gifts() -> NetReply:
		var gifts := waiting
		waiting = []
		return NetReply.success({"lamps": 999, "gifts": gifts})


var _clock := FixedClock.new(1_000_000)


func _invites(gateway: FakeGateway, store := MemoryStore.new(), wallet: Wallet = null) -> Invites:
	return Invites.new(gateway, store, _clock, wallet if wallet != null else Wallet.new(store, 0))


func test_codes_are_found_in_what_players_type_or_paste() -> void:
	expect_eq(Invites.find_code("k7p2qx"), "K7P2QX")
	expect_eq(Invites.find_code(" K7P-2QX "), "K7P2QX")
	expect_eq(Invites.find_code("Come play Mosswick! Use my invite code K7P2QX: solve 5 levels..."), "K7P2QX")
	for bad in ["", "K7P2Q", "K7P2QXX", "K0P2QX", "I1O0AB", "Please play this", "code PLEASE1"]:
		expect_eq(Invites.find_code(bad), "", bad)


func test_a_guest_code_waits_for_an_account() -> void:
	var gateway := FakeGateway.new()
	var store := MemoryStore.new()
	var invites := _invites(gateway, store)
	var reply: NetReply = await invites.enter("k7p2qx")
	expect_true(reply.ok() and reply.data.get("pending", false))
	expect_eq(gateway.redeemed.size(), 0, "nothing is sent for a guest")
	var later := _invites(gateway, store)
	expect_eq(later.pending_code(), "K7P2QX", "the code survives a restart")
	gateway.who = {"id": "friend-1", "email": "f@example.com"}
	await later.on_account()
	expect_eq(Array(gateway.redeemed), ["K7P2QX"])
	expect_eq(later.pending_code(), "")


func test_an_offline_redeem_keeps_the_code_waiting() -> void:
	var gateway := FakeGateway.new()
	gateway.who = {"id": "friend-1"}
	gateway.offline = true
	var invites := _invites(gateway)
	invites.remember("K7P2QX")
	await invites.on_account()
	expect_eq(invites.pending_code(), "K7P2QX")


func test_server_refusals_become_plain_words() -> void:
	var gateway := FakeGateway.new()
	gateway.who = {"id": "friend-1"}
	gateway.answer = {"result": "full"}
	var reply: NetReply = await _invites(gateway).enter("K7P2QX")
	expect_false(reply.ok())
	expect_true(reply.message.contains("invited all the friends"))
	gateway.answer = {"result": "something new"}
	reply = await _invites(gateway).enter("ABCDEF")
	expect_true(reply.message.begins_with("Nobody has that code"), "an unknown answer reads as an unknown code")
	gateway.answer = {"result": "slow"}
	reply = await _invites(gateway).enter("ABCDEF")
	expect_true(reply.message.contains("wrong codes today"), "too many guesses says so")


func test_collected_lamps_reach_the_wallet_once() -> void:
	var gateway := FakeGateway.new()
	gateway.who = {"id": "inviter"}
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var invites := _invites(gateway, store, wallet)
	var got := []
	invites.gifted.connect(func(gifts: Array) -> void: got.append_array(gifts))
	gateway.waiting = [{"amount": 20, "reason": "friend_joined", "friend": "Maple"}, {"amount": 20, "reason": "friend_joined", "friend": "Fern\n"}]
	var reply: NetReply = await invites.collect()
	expect_eq(reply.data.lamps, 40, "the gifts count, not the server's total")
	expect_eq(wallet.lamps, 40)
	expect_eq(got.size(), 2)
	expect_eq(got[1].friend, "Fern")
	await invites.collect()
	expect_eq(wallet.lamps, 40, "nothing is paid twice")
	expect_eq(invites.take_unseen().size(), 2)
	expect_eq(invites.take_unseen().size(), 0, "shown once")


func test_bad_gifts_are_dropped() -> void:
	var gateway := FakeGateway.new()
	gateway.who = {"id": "inviter"}
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	gateway.waiting = [{"amount": 1_000_000, "reason": "friend_joined"}, {"amount": -5, "reason": "friend_joined"}, {"amount": 20, "reason": "free_money"}, "junk", {"amount": 7, "reason": "joined_with_code"}]
	await _invites(gateway, store, wallet).collect()
	expect_eq(wallet.lamps, 1000 + 7, "amounts are capped, odd entries skipped")


func test_one_welcome_gift_per_phone() -> void:
	var gateway := FakeGateway.new()
	gateway.who = {"id": "friend-1"}
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var invites := _invites(gateway, store, wallet)
	gateway.waiting = [{"amount": 20, "reason": "joined_with_code", "friend": "Maple"}]
	await invites.collect()
	expect_eq(wallet.lamps, 20)
	# A second account on the same phone joins with another code.
	gateway.who = {"id": "friend-2"}
	gateway.waiting = [{"amount": 20, "reason": "joined_with_code", "friend": "Maple"}, {"amount": 20, "reason": "friend_joined", "friend": "Fern"}]
	await _invites(gateway, store, wallet).collect()
	expect_eq(wallet.lamps, 40, "only the friend_joined gift is added")


func test_background_collects_are_spaced_out() -> void:
	var gateway := FakeGateway.new()
	gateway.who = {"id": "inviter"}
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var invites := _invites(gateway, store, wallet)
	await invites.on_account()
	gateway.waiting = [{"amount": 20, "reason": "friend_joined"}]
	await invites.on_account()
	expect_eq(wallet.lamps, 0, "too soon after the last check")
	_clock.unix += Invites.COLLECT_EVERY
	await invites.on_account()
	expect_eq(wallet.lamps, 20)


func test_my_invite_is_checked() -> void:
	var gateway := FakeGateway.new()
	gateway.who = {"id": "inviter"}
	gateway.invite = {"code": "bad code", "friends": -4, "max_friends": 99999, "inviter_lamps": "lots"}
	var invites := _invites(gateway)
	await invites.refresh()
	expect_eq(invites.my_code(), "")
	expect_eq(invites.info.friends, 0)
	expect_eq(invites.rules(), {"inviter_lamps": 20, "friend_lamps": 20, "max_friends": 1000, "solves_needed": 5})


func test_offline_build_has_no_invites() -> void:
	var invites := Invites.new(AccountGateway.new(), MemoryStore.new(), _clock, Wallet.new(MemoryStore.new(), 0))
	expect_eq((await invites.enter("K7P2QX")).status, NetReply.UNAVAILABLE)


func test_challenge_codes_round_trip() -> void:
	var challenge := Challenge.new("village", 42, 161, "K7P2QX")
	expect_eq(challenge.code(), "V43-161-K7P2QX")
	var back := Challenge.parse("I solved level 43... enter v43-161-k7p2qx\nhttps://play.google.com/...")
	expect_true(back != null)
	expect_eq([back.pool, back.level, back.seconds, back.inviter], ["village", 42, 161, "K7P2QX"])
	var daily := Challenge.parse("D20417-95")
	expect_eq([daily.pool, daily.level, daily.seconds, daily.inviter], ["daily", 20417, 95, ""])
	expect_eq(Challenge.new("observatory", 0, 30).code(), "O1-30")
	expect_eq(Challenge.new("woods", 0, 30).code(), "", "a pool without a letter can't be shared")


func test_bad_challenge_codes_are_refused() -> void:
	for bad in ["", "V0-30", "V12-0", "X12-30", "V12", "V12-9999999", "AV12-30", "K7P2QX"]:
		expect_true(Challenge.parse(bad) == null, bad)


func test_times_read_like_a_clock() -> void:
	expect_eq(Challenge.time_text(161), "2:41")
	expect_eq(Challenge.time_text(5), "0:05")
	expect_eq(Challenge.time_text(3723), "1:02:03")

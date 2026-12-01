extends SceneTree
## Live check of accounts against the Supabase project in supabase.cfg:
##   npm run smoke --workspace mosswick
## Makes a throwaway account from an email alone (no email is sent: the
## address is @example.com and sign-up sends none), backs a save up, checks
## that the server won't call it verified or let the app write that itself,
## then deletes the account. Uses a store in memory, never the real save.
## Code sign-in and Verify need a real inbox, so they are tested by hand.

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := SupabaseSettings.load_active()
	if settings.is_empty():
		print("smoke: no project in supabase.cfg")
		quit(1)
		return
	var client := SupabaseClient.new(settings.url, settings.anon_key)
	root.add_child(client)
	var store := MemoryStore.new()
	var clock := SystemClock.new()
	var session := SupabaseSession.new(client, store, clock)
	var gateway := SupabaseAccount.new(client, session)
	store.save_dict("progress", {"village": [1, 1, 1]})
	var summary := func() -> Dictionary: return {"solved": 3, "acorns": 40}
	var account := Account.new(gateway, store, clock, PackedStringArray(["progress"]), summary)
	var email := "mosswick-smoke-%d@example.com" % (Time.get_unix_time_from_system() * 1000.0)
	print("smoke: %s (%s)" % [settings.url, email])

	var username := "smoke_%d" % (int(Time.get_unix_time_from_system()) % 1_000_000_000)
	var reply: NetReply = await account.create_account(email, username)
	_expect(reply.ok(), "sign up with an email alone: " + reply.message)
	_expect(account.signed_in(), "signed in at once, no email to confirm")
	if not account.signed_in():
		_finish()
		return
	_expect(not account.email_verified(), "a new account is not verified")

	var cloud: NetReply = await gateway.load_save()
	# JSON brings numbers back as floats, so compare the JSON text.
	var progress: Variant = cloud.data.save.keys.get("progress") if cloud.ok() and cloud.data is Dictionary else null
	_expect(JSON.stringify(progress) == JSON.stringify({"village": [1.0, 1.0, 1.0]}), "the village was backed up: %s" % JSON.stringify(progress))
	var profile: NetReply = await gateway.load_profile()
	_expect(profile.ok() and profile.data is Dictionary and profile.data.name == username, "the profile was stored")

	var confirm: NetReply = await gateway.confirm_email()
	_expect(confirm.ok() and confirm.data.verified == false, "a sign-up login can't verify the email")
	var status: NetReply = await gateway.email_verified()
	_expect(status.ok() and status.data.verified == false, "still not verified on the server")

	var token: String = await session.access_token()
	var forged: Dictionary = await client.send(HTTPClient.METHOD_POST, "/rest/v1/email_checks", {"user_id": session.user().id}, token)
	_expect(forged.status >= 400, "the app can't write 'verified' itself (HTTP %d)" % forged.status)
	status = await gateway.email_verified()
	_expect(status.ok() and status.data.verified == false, "still not verified after the forged write")

	var disguised: Dictionary = await client.send(HTTPClient.METHOD_POST, "/rest/v1/profiles?on_conflict=user_id", {"user_id": session.user().id, "display_name": "Ma\u202Eple"}, token, PackedStringArray(["Prefer: resolution=merge-duplicates,return=minimal"]))
	_expect(disguised.status >= 400, "a name with a hidden direction mark is refused (HTTP %d)" % disguised.status)

	var last: NetReply = null
	for i in 21:
		last = await gateway.add_friend("Z%sQX" % ("%03d" % (i + 300)).replace("0", "A").replace("1", "B"))
	_expect(last != null and last.ok() and last.data.get("result") == "slow", "wrong codes stop after 20 a day: %s" % (last.data if last != null else null))

	var today := int(Time.get_unix_time_from_system()) / 86400
	var posted: NetReply = await gateway.post_daily_time(today, 125)
	_expect(posted.ok(), "a daily time is posted")
	var league: NetReply = await DailyFriends.new(gateway, MemoryStore.new()).week_board(today)
	var mine: Array = league.data.rows.filter(func(row: Dictionary) -> bool: return row.me) if league.ok() else []
	_expect(mine.size() == 1 and mine[0].days == 1 and mine[0].seconds == 125, "the weekly league shows this week's solve: %s" % (league.data if league.ok() else league.message))

	var again: NetReply = await SupabaseAccount.new(client, SupabaseSession.new(client, MemoryStore.new(), clock)).sign_up(email, "Someone Else")
	_expect(again.message == Account.EMAIL_TAKEN, "a taken email is refused: " + again.message)

	var deleted: NetReply = await account.delete_account()
	_expect(deleted.ok(), "the account deletes itself: " + deleted.message)
	_expect(not account.signed_in(), "signed out after deleting")
	_finish()


func _expect(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failed += 1


func _finish() -> void:
	print("smoke: %s" % ("all good" if _failed == 0 else "%d failed" % _failed))
	quit(1 if _failed > 0 else 0)

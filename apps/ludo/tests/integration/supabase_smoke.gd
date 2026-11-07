extends SceneTree
## Live check against the server named in supabase.cfg (run on demand, not in
## `test`: it needs the network):
##   npm run smoke --workspace ludo
## Starts a guest session, checks the server refuses a guest's wallet (members
## only), and signs out. With SMOKE_EMAIL and SMOKE_PASSWORD set it also signs
## in as that member and reads their wallet and rewards. It only reads: nothing
## is claimed or spent. Sessions are kept in memory, never in the saved game.

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String, detail := "") -> void:
	print("%s  %s%s" % ["PASS" if ok else "FAIL", what, "  (%s)" % detail if detail != "" else ""])
	if not ok:
		_failed += 1


func _run() -> void:
	var server := ServerConfig.load_active()
	if server.is_empty():
		print("No server in supabase.cfg (or environment=\"offline\"): nothing to check.")
		quit(1)
		return
	print("Server: %s environment" % server.environment)
	var http := SupabaseHttp.new(server.url, server.anon_key)
	root.add_child(http)
	var clock := SystemClock.new()

	var policy: Dictionary = await http.send(HTTPClient.METHOD_POST, "/rest/v1/rpc/get_app_version_policy", {"p_platform": "android"})
	_check(policy.status == 200, "the server answers", "version policy %s" % str(policy.body))

	var auth := SupabaseAuth.new(http, MemoryStore.new(), clock)
	var guest: ServerReply = await auth.sign_in_guest()
	_check(guest.ok() and auth.user().get("guest", false), "a guest session starts", guest.message)
	if guest.ok():
		var wallet := SupabaseWallet.new(http, auth, clock)
		var refused: ServerReply = await wallet.get_wallet(Profile.new())
		_check(refused.status == ServerReply.REFUSED, "a guest has no server wallet", refused.message)
		await auth.sign_out()
		_check(auth.user().is_empty(), "the guest signs out")

	var email := OS.get_environment("SMOKE_EMAIL")
	var password := OS.get_environment("SMOKE_PASSWORD")
	if email != "" and password != "":
		var member_auth := SupabaseAuth.new(http, MemoryStore.new(), clock)
		var profiles := ProfileService.new(MemoryStore.new(), clock)
		var account := AccountService.new(member_auth, SupabaseWallet.new(http, member_auth, clock), profiles)
		var signed: ServerReply = await account.sign_in(email, password)
		_check(signed.ok() and account.is_member(), "the member signs in", signed.message)
		if signed.ok():
			var synced: ServerReply = await account.sync()
			var p := profiles.profile
			_check(synced.ok(), "the member's wallet and rewards sync", synced.message)
			print("      coins %d · gems %d · level %d · spins today %d · missions %s" % [
				p.coins, p.gems, Leveling.level_of(p.xp), LuckySpin.spins_used(p, profiles.day()),
				", ".join(profiles.missions().map(func(m: Array) -> String: return "%s %d/%d" % [m[0].id, m[1], m[0].target]))])
			await account.sign_out()
	else:
		print("SKIP  member checks (set SMOKE_EMAIL and SMOKE_PASSWORD to run them)")
	print("%s" % ("All checks passed." if _failed == 0 else "%d check(s) failed." % _failed))
	quit(1 if _failed > 0 else 0)

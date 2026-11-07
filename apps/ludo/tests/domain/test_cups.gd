extends LudoTestSuite


func _bracket() -> CupBracket:
	var rivals: Array[String] = ["A", "B", "C"]
	return CupRules.open("knight", rivals)


func test_entry_needs_the_coins() -> void:
	var p := Profile.new()
	p.coins = 999
	expect_null(CupRules.pay_entry(p, "knight"))
	p.coins = 1000
	expect_eq(CupRules.pay_entry(p, "knight").coins, 0)
	expect_eq(CupRules.pay_entry(Profile.new(), "village").coins, Profile.START_COINS, "village is free")


func test_winning_both_games_makes_a_champion() -> void:
	var b := CupRules.report_semi(_bracket(), true, SequenceRandom.new([3] as Array[int]))
	expect_eq(b.stage(), CupBracket.FINAL)
	expect_eq(b.finalists(), [0, 3] as Array[int])
	b = CupRules.report_final(b, true)
	expect_eq(b.placement(), 1)
	var paid := CupRules.award(Profile.new(), b)
	var profile: Profile = paid[0]
	expect_eq(profile.coins, Profile.START_COINS + 3000)
	expect_eq(profile.gems, Profile.START_GEMS + 3)
	expect_eq(profile.thrones.get("knight", 0), 1)
	expect_true(CupRules.award(profile, paid[1]).is_empty(), "paid once")


func test_losing_the_final_is_runner_up_and_gets_the_entry_back() -> void:
	var b := CupRules.report_semi(_bracket(), true, SequenceRandom.new([2] as Array[int]))
	b = CupRules.report_final(b, false)
	expect_eq(b.placement(), 2)
	expect_eq(b.final_winner, 2)
	var rewards := CupRules.payout(b)
	expect_eq(rewards.size(), 1)
	expect_eq(rewards[0].amount, 1000)


func test_losing_the_semi_ends_the_cup_with_no_prize() -> void:
	var b := CupRules.report_semi(_bracket(), false, SequenceRandom.new([3, 0] as Array[int]))
	expect_eq(b.stage(), CupBracket.DONE)
	expect_eq(b.placement(), 3)
	expect_eq(b.final_winner, 1, "the final is decided between the semi winners")
	expect_true(CupRules.payout(b).is_empty())
	expect_null(CupRules.report_final(b, true), "no final to play")


func test_a_bracket_survives_saving() -> void:
	var b := CupRules.report_semi(_bracket(), true, SequenceRandom.new([2] as Array[int]))
	var back := CupBracket.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	expect_eq(back.to_dict(), b.to_dict())
	expect_null(CupBracket.from_dict({"hall": "nowhere", "names": ["a", "b", "c", "d"], "semis": [-1, -1]}))

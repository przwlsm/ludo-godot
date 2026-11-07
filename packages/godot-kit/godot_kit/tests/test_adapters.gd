extends TestSuite


func test_memory_store_returns_copies() -> void:
	var store := MemoryStore.new()
	var saved := {"coins": 5}
	store.save_dict("wallet", saved)
	saved.coins = 99
	expect_eq(store.load_dict("wallet"), {"coins": 5}, "a later change to the saved dictionary must not leak in")
	var loaded := store.load_dict("wallet")
	loaded.coins = 1
	expect_eq(store.load_dict("wallet").coins, 5, "changing a loaded dictionary must not change the store")


func test_memory_store_missing_key_is_empty() -> void:
	expect_eq(MemoryStore.new().load_dict("nothing"), {})


func test_sequence_random_repeats_and_clamps() -> void:
	var random := SequenceRandom.new([1, 6, 9])
	expect_eq(random.next_int(1, 6), 1)
	expect_eq(random.next_int(1, 6), 6)
	expect_eq(random.next_int(1, 6), 6, "9 is clamped to the range")
	expect_eq(random.next_int(1, 6), 1, "the sequence starts again")


func test_secure_random_stays_in_range() -> void:
	var random := SecureRandom.new()
	for i in 200:
		var value := random.next_int(1, 6)
		expect_true(value >= 1 and value <= 6, "got %d" % value)


func test_fixed_clock() -> void:
	var clock := FixedClock.new(1_700_000_000)
	expect_eq(clock.now_unix(), 1_700_000_000)
	clock.unix += 60
	expect_eq(clock.now_unix(), 1_700_000_060)

extends LudoTestSuite


func test_entry_squares_are_thirteen_apart() -> void:
	expect_eq(LudoBoard.entry_square("RED"), 0)
	expect_eq(LudoBoard.entry_square("GREEN"), 13)
	expect_eq(LudoBoard.entry_square("YELLOW"), 26)
	expect_eq(LudoBoard.entry_square("BLUE"), 39)


func test_progress_one_is_the_entry_square() -> void:
	expect_eq(LudoBoard.track_square("GREEN", 1), 13)
	expect_eq(LudoBoard.track_square("BLUE", 14), 0, "Blue wraps around the track")


func test_yard_home_column_and_finish_have_no_track_square() -> void:
	expect_eq(LudoBoard.track_square("RED", 0), -1)
	expect_eq(LudoBoard.track_square("RED", 52), -1)
	expect_eq(LudoBoard.track_square("RED", 57), -1)


func test_home_column_steps() -> void:
	expect_eq(LudoBoard.home_step(51), 0)
	expect_eq(LudoBoard.home_step(52), 1)
	expect_eq(LudoBoard.home_step(56), 5)
	expect_eq(LudoBoard.home_step(57), 0)


func test_safe_squares_are_entries_and_stars() -> void:
	expect_true(LudoBoard.is_safe_square(0))
	expect_true(LudoBoard.is_safe_square(8))
	expect_true(LudoBoard.is_safe_square(13))
	expect_true(LudoBoard.is_safe_square(21))
	expect_false(LudoBoard.is_safe_square(5))


func test_bigger_tables_have_longer_tracks() -> void:
	expect_eq(LudoBoard.track_length(6), 78)
	expect_eq(LudoBoard.finish_progress(6), 83)
	expect_eq(LudoBoard.finish_progress(4), 57)


func test_drawing_track_has_one_cell_per_square() -> void:
	var cells := BoardLayout.track()
	expect_eq(cells.size(), LudoBoard.TRACK_LENGTH)
	var unique := {}
	for cell in cells:
		unique[cell] = true
	expect_eq(unique.size(), LudoBoard.TRACK_LENGTH, "no cell repeats")
	expect_eq(cells[LudoBoard.entry_square("GREEN")], Vector2i(8, 1))

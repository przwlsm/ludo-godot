extends Node
## Renders the real BoardView in one board theme, mid-game (a few pieces and
## leaves), and saves a PNG of each size, for judging a theme:
##   godot --path . --resolution 720x1000 tools/capture_boards.tscn -- <output folder> [theme name] [patterns] [sizes]
## Theme "" is the default; sizes like "6,7,8" (default "5,7,10"). Sizes the
## Village campaign has come from it; others (10×10) are generated here. It
## changes no save.

const SEED := 7

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	var wanted: String = args[1] if args.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(_out)
	var board_theme: BoardTheme = App.board_theme()
	for candidate: BoardTheme in App.board_themes():
		if candidate.name == wanted:
			board_theme = candidate
	var sizes: PackedStringArray = (args[3] if args.size() > 3 else "5,7,10").split(",")
	var puzzles := []
	for text in sizes:
		var n := text.to_int()
		puzzles.append(["b%d" % n, _puzzle_of_size(n)])
	var page := ColorRect.new()
	page.color = Palette.PAGE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	for entry: Array in puzzles:
		var puzzle: Puzzle = entry[1]
		if puzzle == null:
			print("no puzzle for ", entry[0])
			continue
		var board := BoardView.new()
		board.position = Vector2(32, 24)
		board.size = Vector2(656, 680)
		page.add_child(board)
		board.setup(puzzle, board_theme, App.piece_set(), "village")
		board.set_patterns(args.size() > 2 and args[2] == "patterns")
		var changes := {}
		var pieces := puzzle.solution.slice(0, 3)
		for cell in pieces:
			changes[cell] = CellState.PIECE
			for other in puzzle.neighbours(cell):
				if not puzzle.is_solution_cell(other):
					changes[other] = CellState.MARK
		var next := BoardState.new(puzzle).with_cells(changes)
		board.show_state(next, PackedInt32Array(changes.keys()))
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		# Crop to the tray: canvas units -> window pixels through the stretch transform.
		var image := get_viewport().get_texture().get_image()
		var area := get_viewport().get_final_transform() * Rect2(board.position, board.size)
		var crop := Rect2i(area).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		image.get_region(crop).save_png(_out.path_join("%s.png" % entry[0]))
		print("saved ", entry[0], " ", puzzle.size, "x", puzzle.size)
		board.queue_free()
	get_tree().quit()


## The first Village level of this size, or a generated one.
func _puzzle_of_size(n: int) -> Puzzle:
	for level in App.campaign.level_count():
		var found := App.campaign.puzzle(level)
		if found != null and found.size == n:
			return found
	return PuzzleGenerator.new(SeededRandom.new(SEED), DifficultyGrader.new(HumanSolver.standard())).generate(n, 1, 3, 80)

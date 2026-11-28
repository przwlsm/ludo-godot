extends Node
## Saves a PNG of each shaped board (one Weekend Garden puzzle per shape, a
## few pieces placed) with the Village's Weekend Garden card under it, for
## reviewing them without a phone:
##   godot --path . --resolution 720x1560 tools/capture_shapes.tscn -- <output folder>
## Draws the board directly and never plays, so the save records nothing.

const LEVELS := {"heart": 0, "diamond": 3, "leaf": 6, "mosscap": 9}

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	for shape_id: String in LEVELS:
		var puzzle := App.campaign_for(WeekendEvent.POOL).puzzle(LEVELS[shape_id])
		var page := ColorRect.new()
		page.color = Palette.PAGE
		page.size = Vector2(720, 1560)
		add_child(page)
		var board := BoardView.new()
		board.position = Vector2(20, 60)
		board.size = Vector2(680, 720)
		page.add_child(board)
		board.setup(puzzle, App.board_theme(), App.piece_set(), "village")
		await _wait(0.4)
		var placed := puzzle.solution.slice(0, 3)
		var changes := {}
		for cell in placed:
			changes[cell] = CellState.PIECE
		board.show_state(board.state.with_cells(changes), placed)
		var card := WeekendCard.new()
		card.position = Vector2(30, 830)
		card.size = Vector2(660, 0)
		page.add_child(card)
		await _wait(1.0)
		await _shot("shape-%s" % shape_id)
		page.queue_free()
		await _wait(0.1)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)

extends Node
## Saves PNGs of the Friends screen, the lamps-from-friends card, the
## Challenge button on a solved level, a challenge result and the Village
## banner, for reviewing them without a phone:
##   godot --path . --resolution 720x1560 tools/capture_friends.tscn -- <output folder>
## A signed-in player is faked in memory; nothing is sent anywhere.


## A signed-in player with a code, three friends joined and two gifts waiting.
class FakeGateway:
	extends AccountGateway
	var gifts := [{"amount": 20, "reason": "friend_joined", "friend": "Maple"}, {"amount": 20, "reason": "friend_joined", "friend": "Fern"}]

	func configured() -> bool:
		return true

	func user() -> Dictionary:
		return {"id": "capture", "email": "keeper@example.com"}

	func my_invite() -> NetReply:
		return NetReply.success({"code": "K7P2QX", "friends": 3, "waiting": 1, "max_friends": 20, "inviter_lamps": 20, "friend_lamps": 20, "solves_needed": 5, "joined": false, "joined_paid": false, "can_join": false})

	func collect_gifts() -> NetReply:
		var out := gifts
		gifts = []
		return NetReply.success({"gifts": out})


var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	for flag in ["guide_seen", "tutorial_done", "onboarded"]:
		App.preferences.set_value(flag, true)
	App.invites = Invites.new(FakeGateway.new(), MemoryStore.new(), App.clock, App.wallet)
	await _wait(1.0)
	App.router.go(App.VILLAGE)
	await _wait(1.4)
	await _shot("friends-0-village")
	App.router.go(App.FRIENDS)
	await _wait(1.6)
	await _shot("friends-1-gifts")
	App.router._current._frame.close_sheet()
	await _wait(0.8)
	await _shot("friends-2-screen")
	App.router._current._frame.scroll.scroll_vertical = 2000
	await _wait(0.5)
	await _shot("friends-3-screen-lower")
	App.router.go(App.PUZZLE, {"level": 2})
	await _wait(1.2)
	var screen: Control = App.router._current
	screen._open_sheet(SolvedPanel.new(SolveReport.new(25, 0, true), false, "Level 3 cleared!", screen._subtitle(), "NEXT LEVEL"), false)
	await _wait(1.6)
	await _shot("friends-4-solved")
	App.router.go(App.PUZZLE, {"challenge": Challenge.new("village", 2, 95, "K7P2QX")})
	await _wait(1.2)
	await _shot("friends-5-challenge")
	App.router._current._show_challenge_result(81)
	await _wait(1.6)
	await _shot("friends-6-challenge-won")
	App.router._current._show_out_of_lamps()
	await _wait(1.2)
	await _shot("friends-7-out-of-lamps")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))

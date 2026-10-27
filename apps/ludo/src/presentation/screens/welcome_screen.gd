extends Control
## The first screen: the Royal Road mark, the 3D board floating over the
## emerald, "Every roll starts a story.", and the way in. Create Account asks
## for the player's name; Continue as Guest goes straight in. Sign in waits
## for online accounts.


func _ready() -> void:
	add_child(EmeraldBackdrop.new(Vector2(0.5, 0.28)))
	var column := Kit.page(self, 30, 34)
	column.add_theme_constant_override("separation", 14)

	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 14)
	brand.add_child(Kit.tile("R", Palette.GOLD, 62, Palette.ON_GOLD))
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", -2)
	names.add_child(Kit.caps("Royal Road", Palette.EMERALD_TEXT, 22))
	names.add_child(Kit.caps("Ludo, elevated.", Palette.EMERALD_MUTED, 13))
	brand.add_child(names)
	column.add_child(brand)

	# The board, floating and turning a touch.
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(stage)
	var board := TextureRect.new()
	board.texture = Art.texture("iso_hero_board")
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(board)
	stage.resized.connect(func() -> void: board.pivot_offset = board.size / 2.0)
	if not App.preferences.get_flag("reduced_motion"):
		var bob := board.create_tween().set_loops()
		bob.tween_property(board, "position:y", -14.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob.tween_property(board, "position:y", 0.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var sway := board.create_tween().set_loops()
		sway.tween_property(board, "rotation", 0.035, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		sway.tween_property(board, "rotation", -0.02, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var headline := Kit.title("Every roll\nstarts a story.", 64, Palette.EMERALD_TEXT)
	column.add_child(headline)
	column.add_child(Kit.body("Play fair. Play together. Rule the board.", 24, Palette.EMERALD_MUTED))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	column.add_child(gap)

	var create := CtaButton.new("Create account", "primary", true, 96)
	create.pressed.connect(func() -> void:
		Sheet.name_entry(self, "What should we call you?", "Start playing", func(name: String) -> void:
			App.profiles.rename(name)
			_enter()
		)
	)
	column.add_child(create)
	var guest := CtaButton.new("Continue as guest", "ghost", false, 92)
	guest.pressed.connect(_enter)
	column.add_child(guest)

	var member := HBoxContainer.new()
	member.alignment = BoxContainer.ALIGNMENT_CENTER
	member.add_theme_constant_override("separation", 6)
	member.add_child(Kit.body("Already a member?", 21, Palette.EMERALD_MUTED))
	var sign_in := UiTheme.label("Sign in", 21, Palette.GOLD, 700)
	sign_in.mouse_filter = Control.MOUSE_FILTER_STOP
	sign_in.gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
			App.feedback.tap()
			ScreenKit.toast(self, "Accounts arrive with online play", "person")
	)
	member.add_child(sign_in)
	column.add_child(member)
	Kit.reveal([brand, stage, headline, create, guest, member])


func _enter() -> void:
	App.preferences.set_flag("onboarded", true)
	App.feedback.reward()
	App.router.go(App.HOME)


func go_back() -> void:
	get_tree().quit()

extends TestSuite


## On screen and off again, like a real page, so its listener is removed.
func _show_and_free(scroll: ScrollContainer) -> void:
	(Engine.get_main_loop() as SceneTree).root.add_child(scroll)
	scroll.free()


func test_content_passes_touches_to_the_scroller() -> void:
	var scroll := ScrollContainer.new()
	var column := VBoxContainer.new()
	scroll.add_child(column)
	var card := PanelContainer.new()
	column.add_child(card)
	var button := Button.new()
	card.add_child(button)
	var label := Label.new()
	column.add_child(label)
	TouchScroll.enable(scroll)
	expect_eq(card.mouse_filter, Control.MOUSE_FILTER_PASS, "a card lets a swipe through")
	expect_eq(button.mouse_filter, Control.MOUSE_FILTER_PASS, "so does a button")
	expect_eq(label.mouse_filter, Control.MOUSE_FILTER_IGNORE, "controls that ignore touches stay that way")
	expect_eq(scroll.scroll_deadzone, TouchScroll.DEADZONE, "small jitter stays a tap")
	_show_and_free(scroll)


func test_a_drag_lets_go_of_a_held_button_without_pressing_it() -> void:
	var scroll := ScrollContainer.new()
	var button := Button.new()
	scroll.add_child(button)
	TouchScroll.enable(scroll)
	var presses := [0]
	button.pressed.connect(func() -> void: presses[0] += 1)
	button.button_pressed = false
	TouchScroll._release_buttons(scroll)
	expect_false(button.disabled, "the button stays usable")
	expect_eq(presses[0], 0)
	_show_and_free(scroll)

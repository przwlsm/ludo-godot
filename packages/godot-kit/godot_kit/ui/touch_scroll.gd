class_name TouchScroll
## Makes a ScrollContainer scroll with a finger swipe that starts anywhere on
## its content, cards and buttons included.
##
## Godot's buttons, panels and drawn controls stop touches by default, so a
## swipe that begins on one never reaches the scroller, and only the bare
## margins scroll. `enable` switches everything under the scroller (now and
## added later) from STOP to PASS: taps still reach the control first, then
## travel on to the scroller, which starts a drag once the finger moves past
## the deadzone. When a drag starts, any button held down is let go without
## firing, so a swipe never opens what it started on.
##
## A control with its own tap handling (a custom `_gui_input`) should forget
## its pending tap on NOTIFICATION_SCROLL_BEGIN, which Godot sends to every
## control under the scroller when a drag starts.

## How far a finger moves, in pixels, before a touch becomes a scroll. Small
## jitter during a tap stays a tap.
const DEADZONE := 18


static func enable(scroll: ScrollContainer, deadzone := DEADZONE) -> void:
	scroll.scroll_deadzone = deadzone
	_pass_all(scroll)
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	# Held by id, not by reference, so a scroller freed without ever leaving
	# the tree is noticed and its listener removed.
	var id := scroll.get_instance_id()
	var listener := []
	var on_added := func(node: Node) -> void:
		var owner_scroll := instance_from_id(id) as ScrollContainer
		if owner_scroll == null:
			tree.node_added.disconnect(listener[0])
			listener.clear()  # breaks the listener -> array -> listener loop
		elif node is Control and owner_scroll.is_ancestor_of(node):
			_pass(node)
	listener.append(on_added)
	tree.node_added.connect(on_added)
	scroll.tree_exiting.connect(func() -> void:
		if not listener.is_empty() and tree.node_added.is_connected(listener[0]):
			tree.node_added.disconnect(listener[0])
		listener.clear()
	, CONNECT_ONE_SHOT)
	scroll.scroll_started.connect(_release_buttons.bind(scroll))


static func _pass_all(root: Node) -> void:
	for child in root.get_children():
		if child is Control:
			_pass(child)
		_pass_all(child)


static func _pass(control: Control) -> void:
	if control.mouse_filter == Control.MOUSE_FILTER_STOP:
		control.mouse_filter = Control.MOUSE_FILTER_PASS


## Lets go of buttons held down when the drag began, without a press. Godot
## does this too on recent versions; doing it here keeps it certain and also
## springs the button's own press animation back (button_up).
static func _release_buttons(scroll: ScrollContainer) -> void:
	var stack: Array[Node] = [scroll]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		var button := node as BaseButton
		if button == null or button.disabled or button.toggle_mode:
			continue
		var mode := button.get_draw_mode()
		if mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED:
			button.disabled = true  # clears the pending press
			button.disabled = false
			button.button_up.emit()

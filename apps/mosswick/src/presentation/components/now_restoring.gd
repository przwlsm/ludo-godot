class_name NowRestoring
extends PanelContainer
## "Every puzzle clears the moss": the building being restored as a wide
## living picture, how many puzzles are left, and Play. When puzzles were
## solved since the player last saw it, that much moss falls off on arrival.

signal play_pressed

## Puzzles solved when each building was last shown (this session).
static var _seen := {}

var _art: BuildingArt
var _meter: Meter
var _goal: Dictionary


## `goal`: Restoration.goal().
func _init(goal: Dictionary) -> void:
	_goal = goal
	add_theme_stylebox_override("panel", Card.glass_inset(14))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var before := mini(_seen.get(goal.id, goal.solved), goal.solved)
	_art = BuildingArt.new(goal.id, 0, _life(before), 1.0 - float(before) / goal.needed, true)
	_art.custom_minimum_size = Vector2(0, 330)
	column.add_child(_art)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 4)
	row.add_child(texts)
	texts.add_child(UiTheme.label("NOW RESTORING", Fonts.TINY - 2, Palette.GOLD_TRIM, false, 800))
	var title := UiTheme.label(goal.name, Fonts.BODY, Palette.NIGHT_INK, true, 700)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(title)
	var left: int = goal.needed - goal.solved
	texts.add_child(UiTheme.label("%d more puzzle%s to go" % [left, "" if left == 1 else "s"], Fonts.TINY, Palette.NIGHT_SOFT, false, 700))
	var play := CandyButton.new("Play", Tones.FOREST, "play", 88)
	play.font_size = Fonts.BODY - 2
	play.custom_minimum_size.x = 190
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func() -> void: play_pressed.emit())
	row.add_child(play)
	_meter = Meter.new(float(before) / goal.needed, Palette.LEAF, Color(1, 1, 1, 0.1), 16)
	column.add_child(_meter)
	accessibility_name = "Now restoring %s: %d of %d puzzles solved" % [goal.name, goal.solved, goal.needed]


func _ready() -> void:
	var before: int = _seen.get(_goal.id, _goal.solved)
	_seen[_goal.id] = _goal.solved
	if before >= _goal.solved:
		return
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		return
	UiFeedback.play("leaf", -6.0)
	_meter.set_ratio(float(_goal.solved) / _goal.needed)
	create_tween().tween_property(_art, "life", _life(_goal.solved), 0.8)
	_art.shed_to(1.0 - float(_goal.solved) / _goal.needed)


## Colour comes back a little with each puzzle; the rest at the restoring.
func _life(solved: int) -> float:
	return 0.45 * float(solved) / _goal.needed

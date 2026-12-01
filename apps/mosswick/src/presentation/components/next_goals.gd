class_name NextGoals
extends VBoxContainer
## What the next puzzles lead to, under a result: the building whose moss
## they clear (a bar of its chapter, or "restored!" when this solve finished
## it), and the mystery gift (pips filling towards it, or the gift that just
## opened, which an ad can double). Data in; the ad offer goes out as a
## signal.

signal double_gift_pressed

var _meter: Meter
var _goal_text: Label
var _goal := {}
var _gift_text: Label
var _gift_button: CandyButton
var _gift := {}


## `goal`: {"name", "solved", "needed"} (Restoration.goal()), plus
## "restored": true when this solve restored it. `report`: the solve, for the
## gift. `can_double_gift`: offer the ad.
func _init(goal: Dictionary, report: SolveReport, can_double_gift: bool) -> void:
	add_theme_constant_override("separation", 14)
	_goal = goal
	if not goal.is_empty():
		add_child(_goal_card())
	if report.gift_every > 0:
		add_child(_gift_card(report, can_double_gift))


## An ad doubled the gift: show the new amount.
func gift_doubled(extra: int) -> void:
	if _gift_button != null:
		_gift_button.hide()
	if _gift_text != null and extra > 0:
		_gift_text.text = _amount_text(_gift.kind, int(_gift.amount) + extra) + " (doubled!)"


## The ad couldn't play: let the player try again.
func gift_ad_failed() -> void:
	if _gift_button != null:
		_gift_button.disabled = false


func _goal_card() -> PanelContainer:
	var card := Card.panel(Card.warm(18))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	row.add_child(IconView.new("sprout", Palette.FOREST, 40))
	_goal_text = UiTheme.label(_goal_line(), Fonts.SMALL, Palette.INK, false, 700)
	_goal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_goal_text)
	_meter = Meter.new(0.0, Palette.FOREST, Palette.CARD_LINE, 16.0)
	column.add_child(_meter)
	ready.connect(func() -> void: _meter.set_ratio(_ratio()), CONNECT_ONE_SHOT)
	return card


func _gift_card(report: SolveReport, can_double: bool) -> PanelContainer:
	var card := Card.panel(Card.warm(18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var chest := IconView.new("chest", Palette.HONEY_DARK, 52)
	row.add_child(chest)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	var caption := UiTheme.label("MYSTERY GIFT", Fonts.TINY, Palette.ACCENT, false, 800)
	caption.add_theme_font_override("font", Fonts.caps(800, 3))
	column.add_child(caption)
	_gift = report.gift
	if not _gift.is_empty():
		_gift_text = UiTheme.label(_amount_text(_gift.kind, int(_gift.amount)) + "!", Fonts.BODY, Palette.FOREST, true, 700)
		column.add_child(_gift_text)
		if can_double:
			_gift_button = CandyButton.new("Watch ad: double it", Tones.HONEY, "play", 72)
			_gift_button.font_size = Fonts.SMALL
			_gift_button.pressed.connect(func() -> void:
				_gift_button.disabled = true
				double_gift_pressed.emit())
			column.add_child(_gift_button)
		ready.connect(func() -> void: _bounce(chest), CONNECT_ONE_SHOT)
		return card
	var pips := PipRow.new(report.gift_every, report.gift_count, Palette.HONEY, Palette.CARD_LINE, 28.0)
	column.add_child(pips)
	var left := report.gift_every - report.gift_count
	column.add_child(UiTheme.label("Opens in %d more new solve%s" % [left, "" if left == 1 else "s"], Fonts.TINY, Palette.INK_SOFT, false, 700))
	ready.connect(func() -> void: pips.pop_last(0.9), CONNECT_ONE_SHOT)
	return card


func _bounce(node: Control) -> void:
	if UiFeedback.reduced_motion():
		return
	node.pivot_offset = node.size / 2.0
	var tween := node.create_tween()
	tween.tween_interval(0.9)
	tween.tween_property(node, "scale", Vector2(1.35, 1.35), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(UiFeedback.reward)


func _ratio() -> float:
	return clampf(float(_goal.get("solved", 0)) / maxf(1.0, float(_goal.get("needed", 1))), 0.0, 1.0)


func _goal_line() -> String:
	if _goal.get("restored", false):
		return "%s is restored! See it in the village." % _goal.name
	var left := int(_goal.get("needed", 0)) - int(_goal.get("solved", 0))
	return "Clearing the moss on %s: %d more puzzle%s to restore it." % [_goal.name, left, "" if left == 1 else "s"]


static func _amount_text(kind: String, amount: int) -> String:
	if kind == "lamps":
		return "+%d hint lamp%s" % [amount, "" if amount == 1 else "s"]
	return "+%d acorns" % amount

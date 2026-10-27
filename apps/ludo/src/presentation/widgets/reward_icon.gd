class_name RewardIcon
extends Control
## Art for a reward: a coin pile, a gem, or a preview of the board or dice it
## unlocks. Also draws cosmetic previews for the Locker.

var reward: Reward:
	set(value):
		reward = value
		queue_redraw()


func _init(p_reward: Reward = null, p_size := 96.0) -> void:
	reward = p_reward
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if reward == null:
		return
	var side := minf(size.x, size.y)
	var rect := Rect2((size - Vector2(side, side)) / 2.0, Vector2(side, side))
	match reward.kind:
		Reward.COINS:
			var unit := rect.size.x * 0.56
			for offset in [Vector2(0.06, 0.34), Vector2(0.38, 0.38), Vector2(0.22, 0.1)]:
				Icon.paint(self, "coin", Rect2(rect.position + offset * rect.size.x, Vector2(unit, unit)))
		Reward.GEMS:
			Icon.paint(self, "gem", rect.grow(-rect.size.x * 0.08))
		Reward.ITEM:
			if Cosmetics.kind_of(reward.item_id) == Cosmetics.BOARD:
				paint_board(self, rect.grow(-rect.size.x * 0.06), reward.item_id)
			else:
				paint_dice(self, rect.grow(-rect.size.x * 0.12), reward.item_id)


## A tiny Ludo board in a theme's colours.
static func paint_board(ci: CanvasItem, rect: Rect2, board_id: String) -> void:
	var s := rect.size.x
	Smooth.rounded_rect(ci, rect, s * 0.14, BoardThemes.frame(board_id))
	var inner := rect.grow(-s * 0.06)
	Smooth.rounded_rect(ci, inner, s * 0.09, BoardThemes.tile(board_id))
	var u := inner.size.x / 15.0
	var corners := {"RED": Vector2(0, 0), "GREEN": Vector2(9, 0), "YELLOW": Vector2(9, 9), "BLUE": Vector2(0, 9)}
	for color: String in corners:
		var origin: Vector2 = inner.position + corners[color] * u
		Smooth.rounded_rect(ci, Rect2(origin, Vector2(6, 6) * u).grow(-u * 0.2), u * 1.2, BoardThemes.seat(board_id, color))
		Smooth.rounded_rect(ci, Rect2(origin + Vector2(1.4, 1.4) * u, Vector2(3.2, 3.2) * u), u * 0.8, BoardThemes.tile(board_id))
	var center := inner.position + Vector2(7.5, 7.5) * u
	var tips := {"RED": [Vector2(6, 6), Vector2(6, 9)], "GREEN": [Vector2(6, 6), Vector2(9, 6)], "YELLOW": [Vector2(9, 6), Vector2(9, 9)], "BLUE": [Vector2(6, 9), Vector2(9, 9)]}
	for color: String in tips:
		var pair: Array = tips[color]
		Smooth.polygon(ci, PackedVector2Array([inner.position + pair[0] * u, inner.position + pair[1] * u, center]), BoardThemes.seat(board_id, color))
	Smooth.rounded_rect(ci, Rect2(rect.position + Vector2(s * 0.1, s * 0.05), Vector2(s * 0.8, s * 0.08)), s * 0.04, Color(1, 1, 1, 0.18))


## A dice face in a skin's colours, five up.
static func paint_dice(ci: CanvasItem, rect: Rect2, dice_id: String) -> void:
	var s := rect.size.x
	var face := DiceSkins.face(dice_id)
	Textures.draw_at(ci, Textures.soft(), rect.get_center() + Vector2(0, s * 0.12), Vector2(s * 0.6, s * 0.3), Color(0, 0, 0, 0.35))
	Smooth.rounded_rect(ci, rect, s * 0.22, face.darkened(0.25))
	Smooth.rounded_rect(ci, Rect2(rect.position, Vector2(s, s * 0.93)), s * 0.22, face)
	Smooth.rounded_rect(ci, Rect2(rect.position + Vector2(s * 0.12, s * 0.06), Vector2(s * 0.76, s * 0.14)), s * 0.07, Color(1, 1, 1, 0.22))
	for spot in [Vector2(0.27, 0.27), Vector2(0.73, 0.27), Vector2(0.5, 0.48), Vector2(0.27, 0.69), Vector2(0.73, 0.69)]:
		Smooth.circle(ci, rect.position + spot * s, s * 0.085, DiceSkins.pip(dice_id))

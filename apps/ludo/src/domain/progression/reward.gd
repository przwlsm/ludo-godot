class_name Reward
extends RefCounted
## One thing a player receives: coins, gems, Royal Pass XP, or a cosmetic item.

const COINS := "coins"
const GEMS := "gems"
const XP := "xp"
const ITEM := "item"

var kind: String
var amount: int
var item_id: String


func _init(p_kind: String, p_amount := 0, p_item_id := "") -> void:
	kind = p_kind
	amount = p_amount
	item_id = p_item_id


static func coins(value: int) -> Reward:
	return Reward.new(COINS, value)


static func gems(value: int) -> Reward:
	return Reward.new(GEMS, value)


static func xp(value: int) -> Reward:
	return Reward.new(XP, value)


static func item(id: String) -> Reward:
	return Reward.new(ITEM, 1, id)

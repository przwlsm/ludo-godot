class_name GiftCard
extends BottomCard
## A new look has come. It stays theirs whether they open it now or later.

signal wanted


func _init(gift: Gift, look: Dictionary) -> void:
	super("A gift for you")
	var flower := DayFlower.new()
	flower.colour = SafeRead.color(look, "body", Color.WHITE).lightened(0.12)
	flower.custom_minimum_size.y = 128.0
	flower.open = 0.0
	rows.add_child(flower)
	flower.ready.connect(func() -> void:
		flower.create_tween().tween_property(flower, "open", 1.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	add_text(gift.title, 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_text("%d days of calm. Thank you for coming back." % gift.days, 15, ToyTheme.FAINT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_button("Try it now", func() -> void: wanted.emit())
	add_button("Later", func() -> void: closed.emit())

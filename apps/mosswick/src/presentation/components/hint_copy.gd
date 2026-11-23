class_name HintCopy
## Barnaby's words for a hint (spec §4): a short chip, one sentence saying what
## is forced, and one saying why. The highlight on the board does the pointing,
## so the text can say "this row" instead of coordinates.


static func chip(hint: Hint) -> String:
	match hint.kind:
		Hint.MISTAKE:
			return "Oops, a slip!"
		Hint.REVEAL:
			return "Here's one"
	match hint.reason:
		"neighbours":
			return "Give them room"
		"full_unit":
			return "All full!"
		"last_space":
			return "Only one place!"
		"confined":
			return "Squeezed in"
		"would_empty":
			return "Think ahead"
		"pigeonhole":
			return "Clever counting"
		"chain":
			return "Try it and see"
	return "A gentle hint"


static func title(hint: Hint, k: int, noun: String, plural: String) -> String:
	var unit := _unit(hint, 0)
	match hint.kind:
		Hint.MISTAKE:
			return "Some tiles don't fit the solution."
		Hint.REVEAL:
			return "A %s belongs here." % noun
	match hint.reason:
		"neighbours":
			return "Nothing can sit next to a %s." % noun
		"full_unit":
			return "This %s already has its %s." % [unit, noun if k == 1 else "%d %s" % [k, plural]]
		"last_space":
			return "This %s has just %s left." % [unit, "one spot" if hint.place.size() == 1 else "%d spots" % hint.place.size()]
		"confined":
			return "This %s only fits in this %s." % [unit, _unit(hint, 1)]
		"would_empty":
			return "A %s here would leave this %s no room." % [noun, unit]
		"pigeonhole":
			var groups := hint.focus.size() / 2
			return "These %d %s fit only in these %d %s." % [groups, _plural(_unit(hint, 0)), groups, _plural(_unit(hint, groups))]
		"chain":
			return "A %s here leads to a dead end." % noun
	return "Look closely at the glowing tiles."


static func detail(hint: Hint, noun: String, plural: String) -> String:
	match hint.kind:
		Hint.MISTAKE:
			return "I've circled them. Show me clears them so you can carry on."
		Hint.REVEAL:
			return "Show me places it for you."
	match hint.reason:
		"neighbours":
			return "%s never touch, not even corner to corner, so these tiles get leaves." % plural.capitalize()
		"full_unit":
			return "So the rest of it can only hold leaves."
		"last_space":
			return "So its %s has to go there." % (noun if hint.place.size() == 1 else plural)
		"confined":
			return "So the rest of that %s can't hold a %s." % [_unit(hint, 1), noun]
		"would_empty":
			return "So this tile gets a leaf."
		"pigeonhole":
			return "They use up those lines, so every other tile there gets a leaf."
		"chain":
			return "Follow it a few steps and a line runs out of room. So this tile gets a leaf."
	return ""


static func _unit(hint: Hint, i: int) -> String:
	if i >= hint.focus.size():
		return "area"
	match hint.focus[i].kind:
		PuzzleUnit.ROW:
			return "row"
		PuzzleUnit.COLUMN:
			return "column"
	return "patch"


static func _plural(word: String) -> String:
	return "patches" if word == "patch" else word + "s"

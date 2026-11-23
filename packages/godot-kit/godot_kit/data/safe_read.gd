class_name SafeRead
## Typed, range-checked reads from dictionaries that came from outside the code
## (save files, JSON data). A save edited by hand or corrupted on disk can hold
## any type; these return the fallback instead of crashing or letting a bad
## value through. JSON numbers arrive as floats, so whole floats count as ints.


static func int_in(data: Dictionary, key: String, fallback: int, min_value: int, max_value: int) -> int:
	var value: Variant = data.get(key)
	if value is int:
		return clampi(value, min_value, max_value)
	# Clamp as a float first: int() of a float beyond 64 bits wraps around.
	if value is float and is_finite(value) and value == floorf(value):
		return int(clampf(value, min_value, max_value))
	return fallback


static func float_in(data: Dictionary, key: String, fallback: float, min_value: float, max_value: float) -> float:
	var value: Variant = data.get(key)
	if not (value is float or value is int) or not is_finite(float(value)):
		return fallback
	return clampf(float(value), min_value, max_value)


static func bool_of(data: Dictionary, key: String, fallback: bool) -> bool:
	var value: Variant = data.get(key)
	return value if value is bool else fallback


## A string from `allowed`, or the fallback.
static func one_of(data: Dictionary, key: String, allowed: Array, fallback: String) -> String:
	var value: Variant = data.get(key)
	return value if value is String and allowed.has(value) else fallback


## A string no longer than `max_length`, or the fallback.
static func text(data: Dictionary, key: String, fallback: String, max_length := 256) -> String:
	var value: Variant = data.get(key)
	return value if value is String and value.length() <= max_length else fallback


## A colour written as "#RRGGBB" (or any form Color.html accepts), or the fallback.
static func color(data: Dictionary, key: String, fallback: Color) -> Color:
	var value: Variant = data.get(key)
	return Color.html(value) if value is String and Color.html_is_valid(value) else fallback


## Whole numbers in [min_value, max_value] from an array, dropping anything else,
## at most `max_items` of them.
static func int_list(data: Dictionary, key: String, min_value: int, max_value: int, max_items := 10_000) -> PackedInt32Array:
	var out := PackedInt32Array()
	var value: Variant = data.get(key)
	if not value is Array:
		return out
	for item: Variant in value:
		if out.size() >= max_items:
			break
		var whole: bool = item is int or (item is float and is_finite(item) and item == floorf(item))
		if whole and item >= min_value and item <= max_value:
			out.append(int(item))
	return out

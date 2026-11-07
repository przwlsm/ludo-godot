class_name UtcDay
## Day numbers (days since 1970-01-01 UTC) as calendar dates, in plain
## arithmetic so the rules stay free of the engine clock.


## "YYYY-MM-DD" for a day number (the civil-from-days algorithm).
static func date_string(day: int) -> String:
	var z := day + 719468
	var era := (z if z >= 0 else z - 146096) / 146097
	var doe := z - era * 146097
	var yoe := (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
	var doy := doe - (365 * yoe + yoe / 4 - yoe / 100)
	var mp := (5 * doy + 2) / 153
	var d := doy - (153 * mp + 2) / 5 + 1
	var m := mp + 3 if mp < 10 else mp - 9
	var y := yoe + era * 400 + (1 if m <= 2 else 0)
	return "%04d-%02d-%02d" % [y, m, d]


## The day number of "YYYY-MM-DD" (anything after the date, such as a time, is
## ignored), or -1 when the text is not a date (the days-from-civil algorithm).
static func day_of(text: String) -> int:
	var parts := text.left(10).split("-")
	if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return -1
	var y := parts[0].to_int()
	var m := parts[1].to_int()
	var d := parts[2].to_int()
	if m < 1 or m > 12 or d < 1 or d > 31:
		return -1
	y -= 1 if m <= 2 else 0
	var era := (y if y >= 0 else y - 399) / 400
	var yoe := y - era * 400
	var doy := (153 * (m + (-3 if m > 2 else 9)) + 2) / 5 + d - 1
	var doe := yoe * 365 + yoe / 4 - yoe / 100 + doy
	return era * 146097 + doe - 719468

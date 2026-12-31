class_name LevelMode
extends PaidMode
## A level of a district's campaign. Lantern Garden levels start with
## stepping stones. Finishing an area celebrates it and points to the next.

var _pool: String
var _level: int
var _campaign: Campaign


## Only an open district plays; anything else falls back to the Village.
## A `level` below 0 means the next one to solve.
func _init(pool: String, level: int) -> void:
	_pool = pool if App.is_district_open(App.district_of_pool(pool)) else App.POOL
	_campaign = App.campaign_for(_pool)
	_level = clampi(level, 0, maxi(0, _campaign.level_count() - 1)) if level >= 0 else _campaign.current_level()
	puzzle = _campaign.puzzle(_level)


func title() -> String:
	return "Level %d" % (_level + 1)


func district_id() -> String:
	return _district_of(_pool)


func stones() -> PackedInt32Array:
	return App.stones_for(_pool, _level)


func opening() -> String:
	if stones().is_empty():
		return super()
	App.preferences.set_value("stones_seen", true)
	return "Stepping stones: no %s can sit on a stone." % App.piece_set().noun


func leave() -> void:
	if _pool != App.POOL:
		App.router.go(App.DISTRICT, {"district": district_id()})
	else:
		super()


func _describe(grid: String) -> String:
	var district := App.district_of_pool(_pool)
	var place := district.name.trim_prefix("Mosswick ") if district != null else "Village"
	return "%s · Ch. %d · %s" % [place, _campaign.chapter_of(_level), grid]


func _complete() -> SolveReport:
	return _campaign.complete(_level, _perfect, _seconds)


func _send_challenge() -> String:
	return _share(_pool, _level, _seconds, _place_of(_pool))


func _panel() -> SolvedPanel:
	if _report.area_done != "":
		return _area_panel()
	var next_label := "" if _campaign.is_last(_level) else "NEXT LEVEL"
	var panel := SolvedPanel.new(_report, _perfect, "Level %d cleared!" % (_level + 1), subtitle(), next_label)
	panel.next_pressed.connect(func() -> void: App.router.go(App.PUZZLE, {"level": _level + 1, "pool": _pool}))
	return panel


## The whole area is done: celebrate it and point to the next one, or to the
## journey's badge when every area is.
func _area_panel() -> SolvedPanel:
	var next_pool := App.main_pool()
	var next_info := App.district_of_pool(next_pool)
	if next_pool == _pool or App.journeys.all_solved():
		next_info = null
	var finale := App.journeys.can_finish()
	var next_label := ""
	if finale:
		next_label = "SEE YOUR BADGE"
	elif next_info != null:
		next_label = "NEXT: %s" % next_info.name.to_upper()
	var panel := SolvedPanel.new(_report, _perfect, "%s complete!" % _report.area_done, _area_note(next_info), next_label)
	panel.next_pressed.connect(func() -> void:
		if finale:
			App.router.go(App.JOURNEY)
		elif next_info != null:
			App.router.go(App.DISTRICT, {"district": next_info.id}))
	UiFeedback.win()
	return panel


## Under an area's "complete!": the lamps it paid and where to go next.
func _area_note(next_info: DistrictInfo) -> String:
	var paid := "+%d hint lamps for finishing it" % _report.area_lamps if _report.area_lamps > 0 else "Every level solved"
	if App.journeys.can_finish():
		return "%s. That's every area: your journey is complete!" % paid
	return "%s. Next: %s is open!" % [paid, next_info.name] if next_info != null else "%s. You've finished every area!" % paid

extends Control
## Cups: the Royal Road. Every hall is its own cup and its own card, in its
## own colours with its own throne turning on a lit stage and its own values
## (entry, prize, gems, runner-up). There is no order: play any cup you can
## afford. Swipe between them, or tap a hall in the row above. Then the
## Weekly League and the arena map.

var _pager: Pager
var _strip: HallStrip
var _cards: Array[HallCard] = []


func _ready() -> void:
	var column := ScreenKit.tab_page(self, App.CUPS)
	column.add_child(Kit.header("Royal Road", "avatar", func() -> void: App.router.go(App.PROFILE), func() -> void: App.router.go(App.ROAD)))
	var content := ScreenKit.scroller(column, 16)
	var states := []
	for hall: Dictionary in Cups.HALLS:
		states.append(_state(hall))
	_strip = HallStrip.new(states)
	content.add_child(_strip)
	_pager = Pager.new()
	content.add_child(_pager)
	var first := _first_hall()
	for hall: Dictionary in Cups.HALLS:
		var busy: bool = _busy() and App.cups.bracket.hall_id == hall.id
		var id: String = hall.id
		var card := HallCard.new(hall, _state(hall), busy, _busy() and not busy, func() -> void: _act(id))
		_cards.append(card)
		_pager.add_page(card)
	var won := App.profiles.profile.thrones.size()
	var progress := Kit.body("%d of %d thrones claimed · swipe to see every hall" % [won, Cups.HALLS.size()], 17, Palette.SUBTLE)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(progress)
	var league := _league_card()
	content.add_child(league)
	var map := Kit.row("flag", Palette.BRAND, "Royal Road map", "See every hall on the island")
	map.pressed.connect(func() -> void: App.router.go(App.ROAD))
	content.add_child(map)
	_strip.picked.connect(func(index: int) -> void: _pager.show_page(index))
	_pager.page_changed.connect(func(index: int) -> void:
		_show_around(index)
		App.feedback.tap()
	)
	var start := Cups.HALLS.find(Cups.hall(first))
	_pager.show_page(start, false)
	_show_around(start)
	Kit.reveal([_strip, _pager, progress, league, map])


func go_back() -> void:
	App.router.go(App.HOME)


func _busy() -> bool:
	return App.cups.active() and App.cups.bracket.stage() != CupBracket.DONE


func _state(hall: Dictionary) -> String:
	var profile := App.profiles.profile
	if profile.thrones.get(hall.id, 0) > 0:
		return "won"
	return "open" if profile.coins >= hall.entry else "locked"


## The card to open on: the cup in progress, else a cup not yet won that the
## player can afford, else one not yet won.
func _first_hall() -> String:
	if _busy():
		return App.cups.bracket.hall_id
	for hall: Dictionary in Cups.HALLS:
		if _state(hall) == "open":
			return hall.id
	for hall: Dictionary in Cups.HALLS:
		if _state(hall) != "won":
			return hall.id
	return Cups.HALLS[Cups.HALLS.size() - 1].id


## The card in view turns its throne; its neighbours hold theirs still, ready
## for a swipe; the rest let theirs go.
func _show_around(index: int) -> void:
	_strip.select(index)
	for i in _cards.size():
		var gap := absi(i - index)
		_cards[i].set_showing(HallCard.Showing.LIVE if gap == 0 else (HallCard.Showing.STILL if gap == 1 else HallCard.Showing.NONE))


func _act(hall_id: String) -> void:
	if _busy():
		App.router.go(App.BRACKET)
		return
	if App.cups.active() and App.cups.bracket.stage() == CupBracket.DONE:
		App.cups.leave()
	if App.cups.enter(hall_id):
		App.feedback.reward()
		App.router.go(App.BRACKET)
	else:
		ScreenKit.toast(self, "Not enough coins for this cup", "coin")


# ---------- the league ----------

func _league_card() -> Control:
	var state := App.tournament.state
	var tint := Color(WeeklyTournament.DIVISION_COLORS[state.division])
	var card := CardButton.new(Color("#3b2a5e"), 22, Color("#241a3c"), 30, 0.0)
	card.pressed.connect(func() -> void: App.router.go(App.TOURNAMENT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	row.add_child(Kit.tile("trophy", tint.darkened(0.15), 84))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	texts.add_child(Kit.caps("Weekly league · %s" % WeeklyTournament.division_name(state.division), tint.lightened(0.2), 13))
	texts.add_child(UiTheme.label("Rank #%d · %d pts" % [App.tournament.rank(), state.points], UiTheme.BODY - 2, Color.WHITE, 700))
	texts.add_child(Kit.bar(App.tournament.progress(), tint, 8, Color(1, 1, 1, 0.12)))
	texts.add_child(Kit.body("Ends in %d days" % App.tournament.days_left(), 17, Color(1, 1, 1, 0.6)))
	var next := Icon.new("next", 28, Color(1, 1, 1, 0.7))
	next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(next)
	return card

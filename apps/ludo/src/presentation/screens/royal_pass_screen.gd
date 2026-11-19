extends Control
## The Royal Pass tab: a navy banner with the season, tier and XP and the one
## gold action (Unlock Royal), then the road of 30 tiers with a free reward on
## the left (white) and a Royal reward on the right (pale gold). Ready rewards
## carry a gold border; claiming one pops it with sparks, a chime and a buzz.
## Every tier pays coins, and every 5th gems too (RoyalPass, spec section 7).

const ROW_HEIGHT := 148.0

var _scroll: ScrollContainer
var _list: VBoxContainer
var _hero_tier: Label
var _hero_xp: Label
var _hero_bar: SmoothBar
var _unlock: PressButton
var _royal_badge: Control
var _claim_all: PressButton
var _cells := {}  # "tier:royal" -> CardButton
var _nodes := {}  # tier -> Control


func _ready() -> void:
	var column := HubFrame.page(self, App.PASS)
	column.add_child(Royal.section("Royal Pass", "Season %d" % App.profiles.season(), Palette.GOLD_DIM, "military_tech", Callable(), UiTheme.LABEL_LG))

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	column.add_child(_scroll)
	ScreenKit.pass_drags(_scroll)
	_list = Kit.vbox(0)
	var margin := Kit.pad(_list, 4, 4, 4, 4)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(margin)

	var hero := _build_hero()
	_list.add_child(hero)
	_list.add_child(_gap(16))
	_list.add_child(_actions())
	_list.add_child(_gap(20))
	_list.add_child(_track_header())
	for tier in range(1, RoyalPass.TIERS + 1):
		_list.add_child(_tier_row(tier))
	Motion.rise_in([hero], 0.0)

	App.profiles.changed.connect(_on_changed)
	_refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	_scroll_to_current()


func go_back() -> void:
	App.router.go(App.HOME)


func _on_changed(_profile: Profile) -> void:
	_refresh()


func _refresh() -> void:
	var profile := App.profiles.profile
	var tier := RoyalPass.tier_reached(profile.pass_xp)
	_hero_tier.text = "Tier %d" % tier
	var into := RoyalPass.xp_into_tier(profile.pass_xp)
	_hero_xp.text = "Pass complete!" if tier >= RoyalPass.TIERS else "%d / %d XP to tier %d" % [into, RoyalPass.TIER_XP, tier + 1]
	_hero_bar.animate_to(float(into) / RoyalPass.TIER_XP, 0.6)
	_unlock.visible = not profile.royal
	_royal_badge.visible = profile.royal
	_unlock.set_enabled(profile.gems >= RoyalPass.ROYAL_GEMS)
	_unlock.set_label("Unlock Royal · %d gems" % RoyalPass.ROYAL_GEMS if profile.gems >= RoyalPass.ROYAL_GEMS else "Need %d gems for Royal" % RoyalPass.ROYAL_GEMS)
	var ready := App.profiles.claimable_count()
	_claim_all.set_enabled(ready > 0)
	_claim_all.set_label("Claim all (%d)" % ready if ready > 0 else "Nothing to claim")
	for key: String in _cells:
		var parts := key.split(":")
		_paint_cell(_cells[key], int(parts[0]), parts[1] == "1")
	for t: int in _nodes:
		_nodes[t].queue_redraw()


func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


# ---------- banner ----------

func _build_hero() -> Control:
	var card := CardButton.new(Palette.NAVY_HERO_TOP, 26, Palette.NAVY_HERO_BOTTOM)
	card.enabled = false
	var column := Kit.vbox(12, true)
	card.add_child(column)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(texts)
	var tags := Kit.hbox(8)
	tags.add_child(ScreenKit.tag("SEASON %d" % App.profiles.season(), Color(1, 1, 1, 0.14), Palette.GOLD_LIGHT))
	tags.add_child(ScreenKit.tag("%d DAYS LEFT" % App.profiles.season_days_left(), Color(1, 1, 1, 0.14), Palette.ON_NAVY))
	texts.add_child(tags)
	_hero_tier = UiTheme.display_label("", UiTheme.DISPLAY, Palette.GOLD_LIGHT, 900)
	texts.add_child(_hero_tier)
	_royal_badge = ScreenKit.tag("ROYAL TRACK ACTIVE", Palette.GOLD, Palette.ON_GOLD)
	texts.add_child(_royal_badge)
	top.add_child(Icon.new("crown", 120))

	_hero_bar = SmoothBar.new(0.0, Palette.GOLD, 20, Color(1, 1, 1, 0.16))
	column.add_child(_hero_bar)
	_hero_xp = UiTheme.label("", UiTheme.CAPTION, Palette.ON_NAVY_MUTED)
	column.add_child(_hero_xp)
	var hint := UiTheme.label("Earn XP from every match (40 a win), missions and the lucky spin.", UiTheme.CAPTION, Palette.ON_NAVY_MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	_unlock = PressButton.new("", "primary", "gem", 88, UiTheme.BODY)
	_unlock.pressed.connect(_on_unlock)
	column.add_child(_unlock)
	return card


func _actions() -> Control:
	var row := Kit.hbox(14)
	_claim_all = PressButton.new("Claim all", "secondary", "gift", 80, UiTheme.LABEL)
	_claim_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_claim_all.pressed.connect(_on_claim_all)
	row.add_child(_claim_all)
	return row


func _on_unlock() -> void:
	if not App.profiles.unlock_royal():
		return
	App.feedback.reward()
	var at := _unlock.get_global_rect().get_center() - global_position
	Sparkle.burst(self, at, Palette.GOLD, 40, 70)
	ScreenKit.toast(self, "Royal track unlocked", "crown")


func _on_claim_all() -> void:
	var claimed := 0
	for pair in Progression.claimable(App.profiles.profile):
		if not App.profiles.claim_tier(pair[0], pair[1]).is_empty():
			claimed += 1
			_celebrate(_cells.get("%d:%d" % [pair[0], 1 if pair[1] else 0]), claimed * 0.05)
	if claimed > 0:
		App.feedback.reward()
		ScreenKit.toast(self, "%d rewards claimed" % claimed, "gift")


# ---------- the road ----------

func _track_header() -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 50)
	var free := UiTheme.page_label("FREE", UiTheme.CAPTION)
	free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	free.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(free)
	var middle := Control.new()
	middle.custom_minimum_size = Vector2(88, 0)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(middle)
	var royal := UiTheme.page_label("ROYAL", UiTheme.CAPTION, 800, Palette.GOLD_LIGHT)
	royal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	royal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(royal)
	return row


func _tier_row(tier: int) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	row.add_theme_constant_override("separation", 0)
	row.add_child(_cell(tier, false))
	var node := Control.new()
	node.custom_minimum_size = Vector2(88, ROW_HEIGHT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.draw.connect(_draw_node.bind(node, tier))
	_nodes[tier] = node
	row.add_child(node)
	row.add_child(_cell(tier, true))
	return row


func _draw_node(node: Control, tier: int) -> void:
	var reached := RoyalPass.tier_reached(App.profiles.profile.pass_xp)
	var c := node.size / 2.0
	var done := tier <= reached
	# The road: gold up to the tier reached, then a faint track.
	var dim := Color(Palette.NAVY_RIM, 0.35)
	node.draw_line(Vector2(c.x, 0), Vector2(c.x, c.y), Palette.GOLD if done else dim, 10.0, true)
	node.draw_line(Vector2(c.x, c.y), Vector2(c.x, node.size.y), Palette.GOLD if tier < reached else dim, 10.0, true)
	Smooth.circle(node, c + Vector2(0, 4), 29, Palette.GOLD_DEEP if done else Palette.LIP)
	Smooth.circle(node, c, 29, Palette.GOLD if done else Palette.SURFACE)
	ScreenKit.centered_text(node, str(tier), c, 28, Palette.ON_GOLD if done else Palette.SUBTLE)


func _cell(tier: int, royal: bool) -> CardButton:
	# Royal cards are gold-tinted: deep bronze into the dark surface.
	var card := CardButton.new(Color("#3a2c0c") if royal else Palette.SURFACE, 12, Color("#241c0a") if royal else Color.TRANSPARENT)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, ROW_HEIGHT - 20)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.pressed.connect(_on_cell_pressed.bind(tier, royal))
	_cells["%d:%d" % [tier, 1 if royal else 0]] = card
	return card


func _paint_cell(card: CardButton, tier: int, royal: bool) -> void:
	var profile := App.profiles.profile
	for child in card.get_children():
		if child.has_meta("content"):
			child.queue_free()
	var rewards := RoyalPass.rewards(tier, royal)
	var claimed := profile.claimed_royal.has(tier) if royal else profile.claimed_free.has(tier)
	var ready := Progression.can_claim(profile, tier, royal)
	var locked := royal and not profile.royal
	var reached := tier <= RoyalPass.tier_reached(profile.pass_xp)

	var row := HBoxContainer.new()
	row.set_meta("content", true)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	# A tier with gems shows the gems; the rest show their coins.
	var art := RewardIcon.new(rewards[rewards.size() - 1], 80)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var title := UiTheme.label(_rewards_title(rewards), UiTheme.CAPTION, Palette.TEXT, 700)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title)
	if ready:
		texts.add_child(ScreenKit.tag("CLAIM", Palette.GOLD, Palette.ON_GOLD, 18))
	elif claimed:
		var done := Kit.hbox(4)
		done.add_child(Icon.new("check", 24, Palette.GREEN))
		done.add_child(UiTheme.label("Claimed", 18, Palette.GREEN, 700))
		texts.add_child(done)
	elif locked:
		var lock := Icon.new("lock", 26, Palette.SUBTLE)
		lock.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		texts.add_child(lock)

	card.modulate = Color(1, 1, 1, 0.6) if (claimed or not reached) else Color.WHITE
	card.highlight(Palette.GOLD if ready else (Color(Palette.GOLD, 0.5) if royal else Color.TRANSPARENT), 3.0 if ready else 2.0)


## "230 coins" or "230 coins + 15 gems".
func _rewards_title(rewards: Array[Reward]) -> String:
	var parts: Array[String] = []
	for reward in rewards:
		parts.append("%s %s" % [CurrencyChip.format(reward.amount), "gems" if reward.kind == Reward.GEMS else "coins"])
	return " + ".join(parts)


func _on_cell_pressed(tier: int, royal: bool) -> void:
	var profile := App.profiles.profile
	if royal and not profile.royal:
		ScreenKit.toast(self, "Unlock Royal to claim this", "lock")
		return
	if tier > RoyalPass.tier_reached(profile.pass_xp):
		ScreenKit.toast(self, "Reach tier %d to claim" % tier, "star")
		return
	var card: CardButton = _cells["%d:%d" % [tier, 1 if royal else 0]]
	var rewards := App.profiles.claim_tier(tier, royal)
	if rewards.is_empty():
		return
	App.feedback.reward()
	_celebrate(card, 0.0)
	ScreenKit.toast(self, "+" + _rewards_title(rewards), "gift")


func _celebrate(card: Control, delay: float) -> void:
	if card == null:
		return
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	Sparkle.burst(self, card.get_global_rect().get_center() - global_position, Palette.GOLD, 26, 46)
	Motion.pop(card, 1.05)


func _scroll_to_current() -> void:
	var tier := clampi(RoyalPass.tier_reached(App.profiles.profile.pass_xp), 1, RoyalPass.TIERS)
	var node: Control = _nodes.get(tier)
	# Early in the season the banner and the current tier fit on screen together.
	if node == null or tier <= 3:
		return
	var target := node.get_global_rect().position.y - _list.get_global_rect().position.y - ROW_HEIGHT * 1.2
	var tween := create_tween()
	tween.tween_property(_scroll, "scroll_vertical", int(target), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

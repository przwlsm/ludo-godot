class_name SolveOffers
## Adds what follows a paid solve to its result panel: the next goals, and
## the ads that double the mystery gift or the acorns. A reward is paid by
## App.ad_rewards even if the panel closes during the ad.


static func add_to(panel: SolvedPanel, report: SolveReport, goal: Dictionary) -> void:
	var goals := NextGoals.new(goal, report, App.ad_rewards.can_double_gift(report.gift))
	goals.double_gift_pressed.connect(func() -> void:
		var extra: int = await App.ad_rewards.watch_to_double_gift(report.gift)
		if not is_instance_valid(goals):
			return
		if extra > 0:
			goals.gift_doubled(extra)
		else:
			goals.gift_ad_failed()
			App.report_ad_failed())
	panel.add_extra(goals)
	if not App.ad_rewards.can_double(report):
		return
	panel.offer_double()
	panel.double_pressed.connect(func() -> void:
		var extra: int = await App.ad_rewards.watch_to_double(report)
		if not is_instance_valid(panel):
			return
		if extra > 0:
			panel.show_doubled(extra)
		else:
			panel.double_failed()
			App.report_ad_failed())

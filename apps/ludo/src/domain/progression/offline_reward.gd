class_name OfflineReward
## What an offline match pays (spec section 4, server award_match).
##
## - Members, against the computer: a win pays 50 coins and 40 XP, a loss 15 XP.
## - Pass and play is not eligible: 10 XP and no coins.
## - At most 25 wins a UTC day pay coins; after that a win still counts and pays
##   XP, but no coins.
## - Guests have no wallet: an eligible win puts 50 coins in the Guest Vault,
##   under the same daily cap. Pass and play pays guests nothing (fixes a gap in
##   the reference build).
##
## Every result counts the game and the win streak and fills missions, with the
## match's sixes, captures and coins home clamped so one game can't finish a
## mission alone.

const WIN_COINS := 50
const WIN_XP := 40
const LOSS_XP := 15
const INELIGIBLE_XP := 10
const PAID_PER_DAY := 25
const MAX_SIXES := 8
const MAX_CAPTURES := 6
const MAX_HOME := 4


## Returns [new profile, MatchReward]. `eligible` is a game against the
## computer; `member` is false for a guest.
static func settle(profile: Profile, day: int, won: bool, eligible: bool, stats: MatchStats, member := true) -> Array:
	var under_cap := profile.count_on(day, "paid") < PAID_PER_DAY
	var pays := eligible and won
	var next := profile.copy()
	next.games += 1
	if won:
		next.wins += 1
		next.win_streak += 1
		next.best_streak = maxi(next.best_streak, next.win_streak)
	else:
		next.win_streak = 0
	var reward := MatchReward.new(won)
	reward.capped = pays and not under_cap
	if pays and under_cap:
		next.bump(day, "paid")
		if member:
			next.coins += WIN_COINS
			reward.coins = WIN_COINS
		else:
			next = GuestVault.deposit(next, WIN_COINS)
			reward.vault = WIN_COINS
	if member:
		reward.xp = (WIN_XP if won else LOSS_XP) if eligible else INELIGIBLE_XP
		next = Progression.grant_xp(next, reward.xp)
	var events := {
		Missions.GAME: 1,
		Missions.WIN_BOT: 1 if pays else 0,
		Missions.SIX: clampi(stats.sixes, 0, MAX_SIXES),
		Missions.CAPTURE: clampi(stats.captures, 0, MAX_CAPTURES),
		Missions.HOME: clampi(stats.coins_home, 0, MAX_HOME),
	}
	return [Missions.record(next, day, events), reward]

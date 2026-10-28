class_name Sportsbook
extends RefCounted
## The sportsbook's matches and bets, on their own: no money, guests or UI here.
## Main owns one, feeds it the time (`tick`) and reacts to its signals: it moves
## the money, shows the cards and tells the guests. Randomness comes from `rng`,
## so a test can seed it.
##
## Each day has a few matches between random teams. A team's strength gives the
## expected goals of both sides; those give the chances of a home win, a draw and
## an away win (Poisson). The odds pay `rtp` of the fair ones, so the casino's
## margin is priced in, but each result depends on the goals.

signal match_started(m: Match)
signal goal_scored(m: Match, side: int)
## A match is over: `wins` are the winning bets, each with `payout` set.
signal match_finished(m: Match, wins: Array[Bet])
## Time for one more fan to come for match `m` (see fans_for).
signal fan_due(m: Match)

const TEAMS := ["LIONS", "EAGLES", "SHARKS", "BULLS", "WOLVES", "HAWKS", "BEARS", "PANTHERS",
	"DRAGONS", "COMETS", "TITANS", "ROCKETS"]
## Game hours are short (a day is Main.DAY_LENGTH seconds), so a match takes a few
## of them and betting opens early enough for fans to walk in from the street.
const MATCH_HOURS := [12.0, 16.5, 21.0]
const MATCH_LENGTH := 2.5  # game hours for the 90 minutes
const BETTING_OPENS := 3.5  # hours before kick-off
const FANS_UNTIL := 1.5  # hours before kick-off the last fan comes
const FANS := Vector2i(3, 6)  # fans per match, plus fans_for()'s bonus
const MAX_FANS := 12
const MIN_ODDS := 1.05
enum Outcome { HOME, DRAW, AWAY }


class Match:
	var home := ""
	var away := ""
	var start := 0.0  # hour of kick-off
	var lam: Array[float] = [1.0, 1.0]  # expected goals of each side
	var p: Array[float] = [0.0, 0.0, 0.0]  # chance of each Outcome
	var state := "open"  # "open", "live", "done"
	var goals: Array[int] = [0, 0]
	var minute := 0.0
	var staked: Array[int] = [0, 0, 0]  # bet on each outcome
	var liability: Array[int] = [0, 0, 0]  # paid out if that outcome comes
	var bets: Array[Bet] = []
	var fans_left := -1  # -1: not decided yet (the betting window hasn't opened)
	var next_fan := 0.0

	func outcome() -> int:
		return Outcome.HOME if goals[0] > goals[1] else Outcome.DRAW if goals[0] == goals[1] else Outcome.AWAY

	func total_staked() -> int:
		return staked[0] + staked[1] + staked[2]

	## What the casino keeps (negative: loses) if `result` comes, for the bets so far.
	func casino_result(result: int) -> int:
		return total_staked() - liability[result]

	func pick_name(pick: int) -> String:
		return [home, String(TranslationServer.translate("OUTCOME_DRAW")), away][pick]


class Bet:
	var guest: Variant  # who bet (a Visitor; may be gone by the end)
	var counter: Variant  # where (a Placeable; may be sold by the end)
	var pick := 0
	var stake := 0
	var odds := 1.0
	var payout := 0  # set when it wins


var matches: Array[Match] = []
var rng := RandomNumberGenerator.new()


## Today's matches; those that would have started by `now` are skipped (a
## sportsbook opened during the day).
func plan(now: float) -> void:
	matches.clear()
	var teams: Array = TEAMS.duplicate()
	for i in range(teams.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = teams[i]
		teams[i] = teams[j]
		teams[j] = t
	for k in MATCH_HOURS.size():
		var start: float = MATCH_HOURS[k]
		if start <= now:
			continue
		var m := Match.new()
		m.home = teams[k * 2]
		m.away = teams[k * 2 + 1]
		m.start = start
		var home := rng.randf_range(0.6, 1.6)
		var away := rng.randf_range(0.6, 1.6)
		m.lam = [clampf(1.45 * home / away, 0.3, 3.5), clampf(1.15 * away / home, 0.25, 3.0)]
		m.p = chances(m.lam)
		matches.append(m)


func clear() -> void:
	matches.clear()


## Chances of a home win, a draw and an away win when each side scores goals
## (Poisson) at its rate.
static func chances(lam: Array[float]) -> Array[float]:
	var home: Array[float] = []
	var away: Array[float] = []
	var fact := 1.0
	for g in 10:
		if g > 0:
			fact *= g
		home.append(exp(-lam[0]) * pow(lam[0], g) / fact)
		away.append(exp(-lam[1]) * pow(lam[1], g) / fact)
	var p: Array[float] = [0.0, 0.0, 0.0]
	for i in 10:
		for j in 10:
			p[Outcome.HOME if i > j else Outcome.DRAW if i == j else Outcome.AWAY] += home[i] * away[j]
	var total := p[0] + p[1] + p[2]
	return [p[0] / total, p[1] / total, p[2] / total]


## Odds for the three outcomes: the fair ones times the payout rate `rtp`.
static func odds(m: Match, rtp: float) -> Array[float]:
	var out: Array[float] = []
	for i in 3:
		out.append(maxf(MIN_ODDS, snappedf(rtp / m.p[i], 0.05)))
	return out


## The match guests can bet on at hour `now`: the next one whose betting window is open.
func open_match(now: float) -> Match:
	for m in matches:
		if m.state == "open" and now >= m.start - BETTING_OPENS:
			return m
	return null


func live_match() -> Match:
	for m in matches:
		if m.state == "live":
			return m
	return null


## How much a guest with `wallet` stakes at a counter taking bets in `limits`
## ([min, max]); 0 when he can't afford the minimum.
func stake_for(wallet: int, rich: bool, limits: Array) -> int:
	var stake := clampi(roundi(wallet * rng.randf_range(0.15, 0.4)), int(limits[0]), int(limits[1]))
	if rich:
		stake = maxi(stake, int(limits[1]) / 2)
	stake = mini(stake, wallet)
	return stake if stake >= int(limits[0]) else 0


## The outcome a guest backs: he leans to the favourite, and draws less.
func choose_pick(m: Match) -> int:
	var w: Array[float] = [pow(m.p[0], 0.7), pow(m.p[1], 0.7) * 0.8, pow(m.p[2], 0.7)]
	var r := rng.randf() * (w[0] + w[1] + w[2])
	return Outcome.HOME if r < w[0] else Outcome.DRAW if r < w[0] + w[1] else Outcome.AWAY


## Records a bet of `stake` on `pick` at the odds of a counter paying `rtp`.
func take_bet(m: Match, guest: Variant, counter: Variant, pick: int, stake: int, rtp: float) -> Bet:
	var b := Bet.new()
	b.guest = guest
	b.counter = counter
	b.pick = pick
	b.stake = stake
	b.odds = odds(m, rtp)[pick]
	m.staked[pick] += stake
	m.liability[pick] += roundi(stake * b.odds)
	m.bets.append(b)
	return b


## How many fans come for each match: `bonus` more for a bigger sportsbook.
func fans_for(bonus: int) -> int:
	return mini(MAX_FANS, rng.randi_range(FANS.x, FANS.y) + bonus)


## Moves the matches on to hour `now`: kick-offs, goals, final whistles and fans
## arriving through the betting windows. `fan_bonus` < 0 sends no fans (no counter).
func tick(now: float, fan_bonus: int) -> void:
	for m in matches:
		match m.state:
			"open":
				if fan_bonus >= 0:
					_send_fans(m, now, fan_bonus)
				if now >= m.start:
					m.state = "live"
					match_started.emit(m)
			"live":
				var minute := clampf((now - m.start) / MATCH_LENGTH * 90.0, 0.0, 90.0)
				var step := minute - m.minute
				if step > 0.0:
					for side in 2:
						if rng.randf() < m.lam[side] * step / 90.0:
							m.goals[side] += 1
							goal_scored.emit(m, side)
					m.minute = minute
				if minute >= 90.0:
					finish(m)


## Final whistle: works out the winning bets and their payouts.
func finish(m: Match) -> void:
	m.state = "done"
	var wins: Array[Bet] = []
	for b in m.bets:
		if b.pick == m.outcome():
			b.payout = roundi(b.stake * b.odds)
			wins.append(b)
	match_finished.emit(m, wins)


func _send_fans(m: Match, now: float, bonus: int) -> void:
	var window_start := m.start - BETTING_OPENS
	if now < window_start:
		return
	if m.fans_left < 0:
		m.fans_left = fans_for(bonus)
		m.next_fan = maxf(now, window_start) + rng.randf_range(0.1, 0.4)
	if m.fans_left > 0 and now >= m.next_fan:
		m.fans_left -= 1
		m.next_fan = now + (m.start - FANS_UNTIL - now) / maxf(1.0, m.fans_left + 1.0)
		fan_due.emit(m)


# --- texts ---------------------------------------------------------------------

## The video wall's big line: the live score, or the next match.
func score_line() -> String:
	var live := live_match()
	if live:
		return "%s  %d : %d  %s   %d'" % [live.home, live.goals[0], live.goals[1], live.away, int(live.minute)]
	for m in matches:
		if m.state == "open":
			return "%s %02d:00   %s – %s" % [_tr("SPORTS_NEXT"), int(m.start), m.home, m.away]
	return _tr("SPORTS_TOMORROW")


## The video wall's board of the day, with the odds at a counter paying `rtp`.
func board_text(rtp: float) -> String:
	var lines: Array[String] = []
	for m in matches:
		match m.state:
			"open":
				var o := odds(m, rtp)
				lines.append("%02d:00  %s – %s\n      %.2f   %.2f   %.2f" % [int(m.start), m.home, m.away, o[0], o[1], o[2]])
			"live":
				lines.append("LIVE %d'  %s %d:%d %s" % [int(m.minute), m.home, m.goals[0], m.goals[1], m.away])
			"done":
				lines.append("FT  %s %d:%d %s" % [m.home, m.goals[0], m.goals[1], m.away])
	return "\n".join(lines)


## Lines for a betting counter's info panel: each match, its odds at this counter
## and what the casino makes or loses for each outcome of the bets taken so far.
func info_lines(rtp: float) -> Array[String]:
	var lines: Array[String] = []
	if matches.is_empty():
		lines.append(_tr("INFO_NO_MATCHES"))
	for m in matches:
		match m.state:
			"open":
				var o := odds(m, rtp)
				lines.append(_tr("INFO_MATCH_OPEN") % [int(m.start), m.home, m.away, o[0], o[1], o[2]])
			"live":
				lines.append(_tr("INFO_MATCH_LIVE") % [int(m.minute), m.home, m.goals[0], m.goals[1], m.away])
			"done":
				lines.append(_tr("INFO_MATCH_DONE") % [m.home, m.goals[0], m.goals[1], m.away])
		if m.total_staked() > 0 and m.state != "done":
			var results: Array[String] = []
			for i in 3:
				results.append(_signed_money(m.casino_result(i)))
			lines.append(_tr("INFO_MATCH_RISK") % [Hud.money_str(m.total_staked()), results[0], results[1], results[2]])
	return lines


static func _signed_money(v: int) -> String:
	return ("+" if v >= 0 else "−") + Hud.money_str(absi(v))


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))

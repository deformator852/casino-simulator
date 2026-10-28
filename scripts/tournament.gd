class_name Tournament
extends RefCounted
## The weekly poker tournament on its own: when it can be booked, when it starts
## and ends, who paid the buy-in and how the pool splits. Main feeds it the clock
## (tick) and does what shows: cards, tags over the tables, money, reputation.
##
## While it runs there are more guests (FLOW), they want the card tables more
## (PULL) and each player at one pays the buy-in once. At the end a random player
## still in the casino wins the pool less the casino's rake, and the reputation
## grows with the number of players.

const HOUR := 20  # a tournament booked during the day starts at this hour
const HOURS := 4.0  # game hours it runs
const BUYIN := 250
const RAKE := 0.25
const FLOW := 2.0
const PULL := 5.0
const REP := 3.0
const REP_PER_PLAYER := 0.25
const REP_MAX := 12.0


class Result:
	var players := 0
	var pool := 0
	var prize := 0  # what the winner gets; 0 when no player is left to win it
	var winner: Variant = null
	var reputation := 0.0


var week := 0  # the week it was booked in: one per week
var at := -1.0  # the hour it starts today; -1: not booked
var left := 0.0  # game seconds it still runs
var held := 0
var players: Array = []  # guests who paid the buy-in (may have left since)
var rng := RandomNumberGenerator.new()


func running() -> bool:
	return left > 0.0


## Why it can't be booked now, as a translation key ("" if it can).
func block_reason(current_week: int) -> String:
	if running():
		return "HUD_TOURNAMENT_RUNNING"
	if at >= 0.0:
		return "HUD_TOURNAMENT_BOOKED"
	if week == current_week:
		return "HUD_TOURNAMENT_NEXT_WEEK"
	return ""


## Books this week's tournament at hour `now`: true if it starts at once (in the
## evening and at night), otherwise it waits for HOUR.
func book(current_week: int, now: float) -> bool:
	week = current_week
	if now >= HOUR or now < 2.0:
		return true
	at = HOUR
	return false


## No card table to play at: the booking is dropped (and may be made again).
func cancel() -> void:
	week = 0
	at = -1.0


func start(length_seconds: float) -> void:
	at = -1.0
	left = length_seconds
	players.clear()


## Moves on by `delta` game seconds at hour `now`: "start" when a booked tournament
## is due, "end" when the running one is over, "" otherwise.
func tick(delta: float, now: float) -> String:
	if at >= 0.0 and now >= at:
		at = -1.0
		return "start"
	if left > 0.0:
		left -= delta
		if left <= 0.0:
			return "end"
	return ""


func can_join(guest: Variant, wallet: int) -> bool:
	return running() and guest not in players and wallet >= BUYIN


func join(guest: Variant) -> void:
	players.append(guest)


## Ends it: of `present` (players still in the casino) one wins the prize.
func finish(present: Array) -> Result:
	var r := Result.new()
	left = 0.0
	held += 1
	r.players = players.size()
	r.pool = r.players * BUYIN
	if not present.is_empty():
		r.prize = roundi(r.pool * (1.0 - RAKE))
		r.winner = present[rng.randi_range(0, present.size() - 1)]
	r.reputation = minf(REP + REP_PER_PLAYER * r.players, REP_MAX)
	players.clear()
	return r

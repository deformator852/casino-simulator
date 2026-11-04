class_name Security
extends RefCounted
## The casino's rules for catching cheaters and for asking the player about big
## winners, as plain functions: who sees what, the odds per round, when to ask.
## Main counts the guards and cameras, rolls with `rng` and does what follows.

## A guard sees cheating only at games this close to his post (m), and walls stop him
## (Main._guard_sees() keeps him to his hall); each guard who
## sees it catches the cheater with GUARD_CATCH per round, at most GUARD_CATCH_MAX.
## A pro dealer catches at his own table with DEALER_CATCH; the security room's
## cameras catch anywhere with CAMERA_CATCH (only when nobody on the spot did).
const GUARD_SIGHT := 6.0
const GUARD_CATCH := 0.12
const GUARD_CATCH_MAX := 0.6
const DEALER_CATCH := 0.08
const CAMERA_CATCH := 0.08
## Card counters: chance per round that the dealer notices one (by dealer level).
const COUNTER_SPOT := [0.0, 0.03, 0.12]
## Reputation lost when a guest is asked to leave (other guests see it).
const KICK_REP := 2.0
## Reputation won when a lucky winner is allowed to stay (the casino pays fair and square).
const KEEP_REP := 1.0
## Any guest who has won this much from the casino is brought up for a decision (a
## rich one from WINNER_ASK_RICH), or WINNER_BETS average bets at his game if that is
## more, and again after winning as much more; a known counter after COUNTER_REASK more.
const WINNER_ASK := 3000
const WINNER_ASK_RICH := 10000
const WINNER_BETS := 30.0
const COUNTER_REASK := 2000
## At least this long (game seconds, a day is 240) between cards about winners.
const WINNER_CARD_GAP := 80.0

var rng := RandomNumberGenerator.new()


static func sees(post: Vector3, game: Vector3) -> bool:
	return post.distance_to(game) <= GUARD_SIGHT


## One round of a cheater: "spot" (a guard who sees the game, or a pro dealer at
## it), "camera" (the security room) or "" (not caught).
func catch_roll(guards_seeing: int, pro_dealer: bool, cameras: bool) -> String:
	if rng.randf() < minf(GUARD_CATCH_MAX, GUARD_CATCH * guards_seeing):
		return "spot"
	if pro_dealer and rng.randf() < DEALER_CATCH:
		return "spot"
	if cameras and rng.randf() < CAMERA_CATCH:
		return "camera"
	return ""


## Whether a dealer of `level` notices a card counter this round.
func counter_noticed(dealer_level: int) -> bool:
	return rng.randf() < float(COUNTER_SPOT[dealer_level])


## How much a guest must have won (net) before the player is asked about him:
## `kept_net` is what he had when last allowed to stay (0: never asked), `avg_bet` the
## average bet at his game: a win that is big at a cheap slot is small at a VIP table.
static func ask_at(rich: bool, kept_net: int, known_counter: bool, avg_bet := 0.0) -> int:
	var first := maxi(WINNER_ASK_RICH if rich else WINNER_ASK, roundi(avg_bet * WINNER_BETS))
	if kept_net == 0:
		return first
	return kept_net + (COUNTER_REASK if known_counter else first)


## Whether a new card about a winner may come up: none is waiting for an answer and
## the last one was long enough ago (time going back means a save was loaded).
static func winner_card_allowed(open_cards: int, now: float, last_card_at: float) -> bool:
	return open_cards == 0 and absf(now - last_card_at) >= WINNER_CARD_GAP

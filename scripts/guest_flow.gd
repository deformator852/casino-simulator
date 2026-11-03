class_name GuestFlow
extends RefCounted
## How guests come: how often, which kind, how many fit. Plain formulas over plain
## numbers; Main gathers the numbers (reputation, seats, events, ...) and spawns.

## Guest flow over the day: 1 ± RUSH, peaking at RUSH_HOUR (the casino never closes:
## busiest in the late evening, quiet in the morning).
const RUSH := 0.8
const RUSH_HOUR := 22.0
## Guests come slower once there are more of them than CROWD_FROM per seat: each
## extra guest per seat stretches the wait for the next one by CROWD_SLOWDOWN.
const CROWD_FROM := 1.1
const CROWD_SLOWDOWN := 3.0
## Guests still come a bit over capacity (busy evenings, events); they wait a bit and leave.
const OVER_CAPACITY := 2
## Kinds of guests and how often they come, before reputation, VIP halls and stars.
const BASE_WEIGHTS := {"tourist": 50.0, "student": 20.0, "regular": 20.0, "high_roller": 2.0}
const CHEATERS_FROM_DAY := 2
const COUNTERS_FROM_DAY := 3
## A nicely decorated casino: guests come in a better mood, by the decor's appeal per
## game seat, up to COMFORT_MAX.
const COMFORT_PER_APPEAL := 10.0
const COMFORT_MAX := 10.0

var rng := RandomNumberGenerator.new()


## Seconds until the next guest at hour `hour`: shorter for a more attractive
## casino and a bigger `flow` (events, a tournament, a celebrity), longer when the
## casino is packed (`guests` per seat).
static func interval(hour: float, attraction: int, flow: float, guests: int, seats: int) -> float:
	var rush := 1.0 + RUSH * cos(TAU * (hour - RUSH_HOUR) / 24.0)
	var fill := guests / maxf(seats, 1.0)
	var crowd := 1.0 + maxf(fill - CROWD_FROM, 0.0) * CROWD_SLOWDOWN
	return clampf(10.23 * crowd / ((0.4 + attraction / 25.0) * rush * flow), 1.37 / flow, 20.0 * crowd)


static func comfort(decor_appeal: int, seats: int) -> float:
	return minf(COMFORT_MAX, decor_appeal / maxf(seats, 1.0) * COMFORT_PER_APPEAL)


static func room_for_one_more(guests: int, capacity: int) -> bool:
	return guests < capacity + OVER_CAPACITY


## How many guests fit: by the seats at games, plus the sportsbook's fans.
static func capacity(game_seats: int, fans: int) -> int:
	return 1 + roundi(game_seats * 1.25) + fans


## Attraction: reputation, the star rating's bonus, what the items add, and a match
## on (or bets open) at the sportsbook.
static func attraction(reputation: float, star_bonus: int, items: int, match_live: bool, betting_open: bool,
		sports_bonus: int) -> int:
	var a := 5.0 + (reputation - 50.0) / 5.0 + star_bonus + items
	if match_live:
		a += sports_bonus
	elif betting_open:
		a += sports_bonus / 2
	return maxi(1, roundi(a))


## How often each kind comes: high rollers with reputation, VIP halls and stars;
## cheaters and counters only from their day on; `event_multiplier(kind)` is the
## day's event (DayEvents.kind_multiplier).
static func kind_weights(reputation: float, vip_halls: int, star_rollers: float, day: int, event_multiplier: Callable) -> Dictionary:
	var w := BASE_WEIGHTS.duplicate()
	w.high_roller += reputation / 25.0 + 6.0 * vip_halls + star_rollers
	w.cheater = 6.0 if day >= CHEATERS_FROM_DAY else 0.0
	w.counter = 3.0 if day >= COUNTERS_FROM_DAY else 0.0
	for k: String in w:
		w[k] *= float(event_multiplier.call(k))
	return w


func pick_kind(weights: Dictionary) -> String:
	var total := 0.0
	for k: String in weights:
		total += weights[k]
	var r := rng.randf() * total
	for k: String in weights:
		r -= weights[k]
		if r <= 0.0 and weights[k] > 0.0:
			return k
	return "tourist"

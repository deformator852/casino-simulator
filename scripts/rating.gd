class_name Rating
## The casino's star rating (1..5). A star needs reputation, profit over the last
## 7 days and amenities (bar seats and restroom stalls for the game seats) at once;
## it is reviewed at the end of every day, so stars can be won and lost.

const MAX_STARS := 5
## Requirements of stars 2..5: [reputation, 7-day profit, amenities 0..1].
const NEEDS := {
	2: [45, 20000, 0.5],
	3: [55, 60000, 0.75],
	4: [62, 100000, 1.0],
	5: [68, 200000, 1.0],
}
## The first top star takes this many days of meeting its needs; a day that doesn't
## takes TOP_DAYS_LOST of them back. Winning it back later takes only the needs.
const TOP_DAYS := 10
const TOP_DAYS_LOST := 1
## Paid once per casino, the first time it earns each star (never for winning one back).
const REWARD := {2: 2000, 3: 10000, 4: 30000, 5: 75000}
## What each star brings: [line icon, text key]. Shown without figures on purpose.
const PERKS := {
	2: [["bus", "STAR_PERK_TOURS"]],
	3: [["guests", "STAR_PERK_WALLETS"], ["crown", "STAR_PERK_ROLLERS"]],
	4: [["star", "STAR_PERK_CELEBRITIES"], ["sparkle", "STAR_PERK_CARPET"], ["bus", "STAR_PERK_LOTS"]],
	5: [["trophy", "STAR_PERK_MILLIONAIRE"], ["star", "STAR_PERK_MORE_CELEBRITIES"]],
}
## 3 stars: ordinary guests come with fuller wallets, while the rating holds.
const FULL_WALLETS_STARS := 3
const FULL_WALLETS := 1.3
const FULL_WALLETS_KINDS := ["tourist", "student", "regular"]
## 4 stars: the red carpet at the door.
const CARPET_STARS := 4
## 5 stars: a millionaire comes once a week and bets way over the table's limit.
const MILLIONAIRE_STARS := 5
const MILLIONAIRE_BET := 3.0
## A famous name: from this reputation on (it takes an expensive campaign, see Marketing)
## more high rollers come and, from the stars that bring celebrities at all, more of them.
const FAME_REP := 95.0
const FAME_ROLLERS := 10.0
const FAME_CELEBRITY := 0.2
## Game seats one bar seat / one restroom stall serves.
const SEATS_PER_BAR_SEAT := 12
const SEATS_PER_STALL := 20
## By stars (index = stars - 1): attraction bonus, extra weight of high rollers,
## chance of a tour group a day, chance of a celebrity a day.
const ATTRACTION := [0, 2, 4, 6, 8]
const HIGH_ROLLERS := [0.0, 0.0, 3.0, 3.0, 5.0]
const TOUR_CHANCE := [0.0, 0.4, 0.6, 0.8, 0.8]
const CELEBRITY_CHANCE := [0.0, 0.0, 0.0, 0.15, 0.3]


## How well bars and restrooms cover the game seats, 0..1 (half each).
static func amenities(objects: Array[Placeable]) -> float:
	var games := 0
	var bar := 0
	var stalls := 0
	for o in objects:
		if not o.def.has("game"):
			continue
		match o.def.game.type:
			"bar":
				bar += o.seats.size()
			"toilet":
				stalls += o.seats.size()
			"atm", "watch":
				pass
			_:
				games += o.seats.size()
	var need_bar := ceili(games / float(SEATS_PER_BAR_SEAT))
	var need_stalls := ceili(games / float(SEATS_PER_STALL))
	var a := 0.5 if need_bar == 0 else 0.5 * minf(1.0, bar / float(need_bar))
	var b := 0.5 if need_stalls == 0 else 0.5 * minf(1.0, stalls / float(need_stalls))
	return a + b


## The prize for first reaching `now` having reached `best` before (all stars in between).
static func reward(best: int, now: int) -> int:
	var sum := 0
	for s in range(best + 1, now + 1):
		sum += int(REWARD.get(s, 0))
	return sum


## The days towards the first top star after a day that earned `earned` stars.
static func top_days_after(days: int, earned: int) -> int:
	if earned >= MAX_STARS:
		return mini(days + 1, TOP_DAYS)
	return maxi(days - TOP_DAYS_LOST, 0)


## The stars after a review: down at once to what was earned, up one at a time, and
## the first top star only after TOP_DAYS days.
static func next_stars(earned: int, current: int, best: int, top_days: int) -> int:
	if earned <= current:
		return earned
	var next := current + 1
	if next == MAX_STARS and best < MAX_STARS and top_days < TOP_DAYS:
		return current
	return next


## Everything a rating of `stars` brings, in order of the stars: [icon, text key].
static func perks_up_to(stars: int, from := 2) -> Array:
	var out := []
	for s in range(from, stars + 1):
		out.append_array(PERKS[s])
	return out


## An ordinary guest's wallet at this rating.
static func wallet_for(wallet: int, kind: String, stars: int) -> int:
	if stars >= FULL_WALLETS_STARS and kind in FULL_WALLETS_KINDS:
		return roundi(wallet * FULL_WALLETS)
	return wallet


## Does the week's millionaire come on `weekday` (1..7), `roll` being random 0..1? Any
## day equally, and on the last at the latest.
static func millionaire_due(weekday: int, roll: float) -> bool:
	return roll < 1.0 / (8 - weekday)


## Extra weight of high rollers at this reputation.
static func fame_rollers(reputation: float) -> float:
	return FAME_ROLLERS if reputation >= FAME_REP else 0.0


## The day's chance of a celebrity at this rating and reputation.
static func celebrity_chance(stars: int, reputation: float) -> float:
	var chance: float = CELEBRITY_CHANCE[stars - 1]
	return chance + FAME_CELEBRITY if chance > 0.0 and reputation >= FAME_REP else chance


## Stars earned with these figures.
static func stars_for(reputation: float, profit: int, amen: float) -> int:
	var stars := 1
	for s in range(2, MAX_STARS + 1):
		var n: Array = NEEDS[s]
		if reputation < n[0] or profit < n[1] or amen < n[2] - 0.001:
			break
		stars = s
	return stars

class_name Rating
## The casino's star rating (1..5). A star needs reputation, profit over the last
## 7 days and amenities (bar seats and restroom stalls for the game seats) at once;
## it is reviewed at the end of every day, so stars can be won and lost.

const MAX_STARS := 5
## Requirements of stars 2..5: [reputation, 7-day profit, amenities 0..1].
const NEEDS := {
	2: [45, 5000, 0.5],
	3: [55, 25000, 0.75],
	4: [62, 80000, 1.0],
	5: [70, 200000, 1.0],
}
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


## Stars earned with these figures.
static func stars_for(reputation: float, profit: int, amen: float) -> int:
	var stars := 1
	for s in range(2, MAX_STARS + 1):
		var n: Array = NEEDS[s]
		if reputation < n[0] or profit < n[1] or amen < n[2] - 0.001:
			break
		stars = s
	return stars

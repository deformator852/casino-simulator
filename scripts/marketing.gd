class_name Marketing
extends RefCounted
## Advertising: one campaign at a time, chosen in the week report and paid a day at a
## time (day_price(), at midnight with the upkeep) while it runs: no week paid up front
## that leaves the casino short. It brings more guests (attraction) and, the bigger
## ones, more high rollers; the loyalty program instead puts guests in a better mood,
## which is what reputation follows. A casino gets to REP_CAP by itself, on how its guests
## feel; only the expensive campaigns make it a household name above that. Data and plain
## functions only.

## Campaigns in the order the report lists them ("" is none).
const ORDER := ["", "flyers", "radio", "tv", "global", "loyalty"]
const REP_CAP := 90.0
const DAYS := 7  # a week, Main.WEEK_DAYS
const CAMPAIGNS := {
	"flyers": {"name": "AD_FLYERS", "price": 1200, "attract": 8, "rollers": 0.0, "license": 1},
	"radio": {"name": "AD_RADIO", "price": 5000, "attract": 20, "rollers": 3.0, "license": 2},
	"tv": {"name": "AD_TV", "price": 15000, "attract": 40, "rollers": 8.0, "license": 3, "rep_cap": 95.0, "rep_lift": 6.0},
	"global": {"name": "AD_GLOBAL", "price": 60000, "attract": 60, "rollers": 14.0, "license": 5, "rep_cap": 100.0, "rep_lift": 12.0},
	"loyalty": {"name": "AD_LOYALTY", "price": 3000, "attract": 0, "rollers": 0.0, "license": 1, "mood": 8},
}


## A week of it ("price" is per week).
static func price(id: String) -> int:
	return CAMPAIGNS[id].price if CAMPAIGNS.has(id) else 0


## What a day of it costs.
static func day_price(id: String) -> int:
	return ceili(price(id) / float(DAYS))


static func attract(id: String) -> int:
	return CAMPAIGNS[id].attract if CAMPAIGNS.has(id) else 0


## Extra weight of high rollers among the guests (see GuestFlow.kind_weights).
static func rollers(id: String) -> float:
	return CAMPAIGNS[id].rollers if CAMPAIGNS.has(id) else 0.0


## How much better a mood guests come in.
static func mood(id: String) -> int:
	return CAMPAIGNS[id].get("mood", 0) if CAMPAIGNS.has(id) else 0


## How high reputation can climb while this campaign runs.
static func rep_cap(id: String) -> float:
	return float(CAMPAIGNS[id].get("rep_cap", REP_CAP)) if CAMPAIGNS.has(id) else REP_CAP


## How much better its name sounds than guests' mood alone: reputation follows the sum, so
## with the expensive campaigns it can actually get to their ceilings.
static func rep_lift(id: String) -> float:
	return float(CAMPAIGNS[id].get("rep_lift", 0.0)) if CAMPAIGNS.has(id) else 0.0


static func license(id: String) -> int:
	return CAMPAIGNS[id].license if CAMPAIGNS.has(id) else 1


## The report's choices: [{id, name, price (a day), locked (the license it needs, 0 if none)}].
static func options(license_level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in ORDER:
		var need := license(id)
		out.append({"id": id, "name": CAMPAIGNS[id].name if id != "" else "AD_NONE", "price": day_price(id),
			"locked": need if need > license_level else 0})
	return out

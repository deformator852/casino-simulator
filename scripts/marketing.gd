class_name Marketing
extends RefCounted
## Advertising: one campaign at a time, chosen in the week report and paid at the
## start of every week it runs. It brings more guests (attraction) and, the bigger
## ones, more high rollers; the loyalty program instead puts guests in a better mood,
## which is what reputation follows. Data and plain functions only.

## Campaigns in the order the report lists them ("" is none).
const ORDER := ["", "flyers", "radio", "tv", "loyalty"]
const CAMPAIGNS := {
	"flyers": {"name": "AD_FLYERS", "price": 1200, "attract": 8, "rollers": 0.0, "license": 1},
	"radio": {"name": "AD_RADIO", "price": 5000, "attract": 20, "rollers": 3.0, "license": 2},
	"tv": {"name": "AD_TV", "price": 15000, "attract": 40, "rollers": 8.0, "license": 3},
	"loyalty": {"name": "AD_LOYALTY", "price": 3000, "attract": 0, "rollers": 0.0, "license": 1, "mood": 8},
}


static func price(id: String) -> int:
	return CAMPAIGNS[id].price if CAMPAIGNS.has(id) else 0


static func attract(id: String) -> int:
	return CAMPAIGNS[id].attract if CAMPAIGNS.has(id) else 0


## Extra weight of high rollers among the guests (see GuestFlow.kind_weights).
static func rollers(id: String) -> float:
	return CAMPAIGNS[id].rollers if CAMPAIGNS.has(id) else 0.0


## How much better a mood guests come in.
static func mood(id: String) -> int:
	return CAMPAIGNS[id].get("mood", 0) if CAMPAIGNS.has(id) else 0


static func license(id: String) -> int:
	return CAMPAIGNS[id].license if CAMPAIGNS.has(id) else 1


## The report's choices: [{id, name, price, locked (the license it needs, 0 if none)}].
static func options(license_level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in ORDER:
		var need := license(id)
		out.append({"id": id, "name": CAMPAIGNS[id].name if id != "" else "AD_NONE", "price": price(id),
			"locked": need if need > license_level else 0})
	return out

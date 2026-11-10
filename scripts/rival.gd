class_name Rival
extends RefCounted
## The rival casino across the road. Its building site shows up with license
## BUILD_LICENSE; it opens with OPEN_LICENSE (after BUILD_DAYS of building at least)
## and grows every week it is open.
##
## Who is stronger takes the guests: power is plain points on both sides. Yours is
## your reputation, stars, VIP halls, advertising and what stands on the lots (see
## your_parts()), his grows each week and with his moves. While he is stronger a share
## of the guests at your door (more of the high rollers) cross the road to him; while
## you are, his high rollers come to you.
##
## Every week he makes moves (planned ahead, shown in the week report's forecast) and
## the player has answers at any time (ACTIONS). The week goes to who led on average;
## BUYOUT_WINS weeks in a row with the last license, once he has been open BUYOUT_WEEKS,
## and he can be bought out.
##
## Time is counted in game hours since the game began (Main._resort_clock()).
## Plain values in, plain values out; Main moves the money and the guests, City draws.

enum Stage { NONE, BUILDING, OPEN, BOUGHT }

const BUILD_LICENSE := 4
const OPEN_LICENSE := 5
const BUILD_DAYS := 7
const BUYOUT_LICENSE := 6
const BUYOUT_WINS := 3
## He sells only after this many weeks open, when he is near his strongest: without it a
## rich casino buys him in his third week, before he was ever a threat.
const BUYOUT_WEEKS := 6
const BUYOUT_PRICE := 5000000
## His lot across the road, by the casino's street door (to the right of the Resort lots),
## in cells; `HEIGHT`: of his building, for clicking on it.
const LOT_X := 28
const LOT_WIDTH := 16
const HEIGHT := 4.0
## Neon names; one is picked for the game.
const NAMES := ["GOLDEN PALACE", "ROYAL FLUSH", "LUCKY EMPIRE", "DIAMOND CLUB", "CRYSTAL SANDS"]

## His power: where he starts, what a week adds, the most he grows to.
const OPEN_POWER := 140.0
const GROWTH := 6.0
const MAX_POWER := 240.0

## Your power, by part: [key, points, the most it gives]. Reputation counts as it is.
const STAR_POWER := 10.0
const VIP_HALL_POWER := 10.0
const VIP_HALLS_MAX := 3
const AD_POWER := {"flyers": 5.0, "radio": 10.0, "tv": 20.0, "global": 35.0, "loyalty": 5.0}
const LOT_POWER := {"parking": 5.0, "restaurant": 10.0, "hotel": 15.0}

## While he leads: the share of guests (and of high rollers) he takes, per point of his
## lead and at most.
const GUEST_SHARE := 0.004
const GUEST_SHARE_MAX := 0.2
const VIP_SHARE := 0.005
const VIP_SHARE_MAX := 0.25
## While you lead: more high rollers (their weight among the guests), per point and at most.
const VIP_GAIN := 0.2
const VIP_GAIN_MAX := 8.0
## Bought out: his high rollers and his name are yours for good.
const BOUGHT_ROLLERS := 12.0
const BOUGHT_ATTRACT := 25

## His moves. promo: his power up for some days; rumors: yours down for some days and the
## reputation at once; expand: his power up for good.
const MOVES := {
	"promo": {"hours": 48.0, "his": 40.0},
	"rumors": {"hours": 48.0, "you": -15.0, "rep": -3.0},
	"expand": {"grow": 12.0},
}
## Moves a week: fewer in his first weeks.
const MOVES_FIRST_WEEKS := 1
const MOVES_LATER := 2
const EARLY_WEEKS := 2

## Your answers. promo: your power up for some hours; poach: high rollers walk over from
## him and he is weaker until the week ends; complaint: an inspection of his casino, which
## finds something with `chance` (he is weaker for some hours) or else costs you reputation.
## cooldown: hours until it can be used again.
const ACTIONS := {
	"promo": {"price": 30000, "cooldown": 96.0, "hours": 48.0, "you": 30.0},
	"poach": {"price": 40000, "cooldown": 48.0, "guests": 4, "his": -8.0},
	"complaint": {"price": 20000, "cooldown": 168.0, "chance": 0.6, "hours": 72.0, "his": -30.0, "rep": -3.0},
}
const ACTION_ORDER := ["promo", "poach", "complaint"]

var rng := RandomNumberGenerator.new()
var stage := Stage.NONE
var name := ""
var build_day := 0  # the day the building site went up
var weeks_open := 0
var grown := 0.0  # what his weeks and expansions added to OPEN_POWER
## Running effects: {side: "his"|"you", value, until (clock), from: move or action id}.
var effects: Array[Dictionary] = []
## Action id -> clock when it can be used again.
var ready_at := {}
## This week's moves: {id, day (1..7), done}.
var plan: Array[Dictionary] = []
## This week so far: your lead summed over game hours, the hours, who crossed the road.
var lead_sum := 0.0
var lead_hours := 0.0
var taken_guests := 0
var taken_vips := 0
var gained_vips := 0
var streak := 0  # weeks won in a row
var told := 0  # the last stage the player was told about


func _init() -> void:
	rng.randomize()


## His lot: `door`, the middle of the street door; `front`, the row of the casino's front wall.
static func rect(door: float, front: int) -> Rect2i:
	return Rect2i(roundi(door) + LOT_X, front + Resort.LOT_ROW, LOT_WIDTH, Resort.LOT_DEPTH)


func is_open() -> bool:
	return stage == Stage.OPEN


## Moves the stage on with the license; returns the new stage when it changed, else -1.
func update_stage(license: int, day: int) -> int:
	if stage == Stage.NONE and license >= BUILD_LICENSE:
		stage = Stage.BUILDING
		build_day = day
		if name == "":
			name = NAMES[rng.randi_range(0, NAMES.size() - 1)]
		return stage
	if stage == Stage.BUILDING and license >= OPEN_LICENSE and day - build_day >= BUILD_DAYS:
		stage = Stage.OPEN
		return stage
	return -1


## Days until he opens (0 when he only waits for the license, or is open).
func days_to_open(day: int) -> int:
	return maxi(0, BUILD_DAYS - (day - build_day)) if stage == Stage.BUILDING else 0


# --- power -----------------------------------------------------------------------

## What your power is made of: [{key, value, max}], in the order the panel lists it.
static func your_parts(reputation: float, stars: int, ad: String, vip_halls: int, lots: Array) -> Array[Dictionary]:
	var lot_power := 0.0
	for lot: String in lots:
		lot_power += float(LOT_POWER.get(lot, 0.0))
	var lots_max := 0.0
	for v: float in LOT_POWER.values():
		lots_max += v
	return [
		{"key": "reputation", "value": roundf(reputation), "max": 100.0},
		{"key": "stars", "value": stars * STAR_POWER, "max": 5 * STAR_POWER},
		{"key": "vip_halls", "value": mini(vip_halls, VIP_HALLS_MAX) * VIP_HALL_POWER, "max": VIP_HALLS_MAX * VIP_HALL_POWER},
		{"key": "ads", "value": float(AD_POWER.get(ad, 0.0)), "max": AD_POWER.values().max()},
		{"key": "lots", "value": lot_power, "max": lots_max},
	]


static func parts_sum(parts: Array[Dictionary]) -> float:
	var sum := 0.0
	for p: Dictionary in parts:
		sum += float(p.value)
	return sum


## The running effects of one side at `clock`, summed.
func effect_sum(side: String, clock: float) -> float:
	var sum := 0.0
	for e: Dictionary in effects:
		if e.side == side and float(e.until) > clock:
			sum += float(e.value)
	return sum


## The running effects of one side: [{from, value, hours (left)}].
func effects_of(side: String, clock: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in effects:
		if e.side == side and float(e.until) > clock:
			out.append({"from": e.from, "value": float(e.value), "hours": float(e.until) - clock})
	return out


func base_power() -> float:
	return minf(OPEN_POWER + grown, MAX_POWER)


func his_power(clock: float) -> float:
	return maxf(0.0, base_power() + effect_sum("his", clock))


func your_power(parts: Array[Dictionary], clock: float) -> float:
	return maxf(0.0, parts_sum(parts) + effect_sum("you", clock))


## Of the guests at your door while he leads by `-lead` points: the share he takes.
static func guest_share(lead: float) -> float:
	return clampf(-lead * GUEST_SHARE, 0.0, GUEST_SHARE_MAX)


static func vip_share(lead: float) -> float:
	return clampf(-lead * VIP_SHARE, 0.0, VIP_SHARE_MAX)


## More high rollers for you: while you lead, and for good once he is bought out.
func rollers(lead: float) -> float:
	if stage == Stage.BOUGHT:
		return BOUGHT_ROLLERS
	if stage != Stage.OPEN:
		return 0.0
	return clampf(lead * VIP_GAIN, 0.0, VIP_GAIN_MAX)


func attract() -> int:
	return BOUGHT_ATTRACT if stage == Stage.BOUGHT else 0


## Whether a guest of `kind` coming to your door goes to him instead (and counts him).
func takes(kind: String, lead: float) -> bool:
	if stage != Stage.OPEN:
		return false
	var vip := kind == "high_roller"
	if rng.randf() >= (vip_share(lead) if vip else guest_share(lead)):
		return false
	if vip:
		taken_vips += 1
	else:
		taken_guests += 1
	return true


## Time went on: `hours` of the week with you `lead` points ahead (behind if negative).
func sample(lead: float, hours: float) -> void:
	if stage != Stage.OPEN or hours <= 0.0:
		return
	lead_sum += lead * hours
	lead_hours += hours


## Your average lead this week so far.
func week_lead() -> float:
	return lead_sum / lead_hours if lead_hours > 0.0 else 0.0


# --- his moves -------------------------------------------------------------------

## Plans his moves on days `from_day`..7 of the week (only while he is open).
func plan_week(from_day := 1) -> void:
	plan.clear()
	if stage != Stage.OPEN or from_day > 7:
		return
	var days: Array[int] = []
	for d in range(from_day, 8):
		days.append(d)
	var ids: Array = MOVES.keys()
	if base_power() >= MAX_POWER:
		ids.erase("expand")
	var count := mini(MOVES_FIRST_WEEKS if weeks_open < EARLY_WEEKS else MOVES_LATER, days.size())
	for i in count:
		var id: String = ids[rng.randi_range(0, ids.size() - 1)]
		ids.erase(id)  # different moves in a week
		var d: int = days[rng.randi_range(0, days.size() - 1)]
		days.erase(d)
		plan.append({"id": id, "day": d, "done": false})
		if ids.is_empty():
			break
	plan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.day < b.day)


## Day `weekday` of the week, at `clock`: his moves due by then take effect (once);
## returns their ids.
func start_day(weekday: int, clock: float) -> Array[String]:
	var out: Array[String] = []
	if stage != Stage.OPEN:
		return out
	for m: Dictionary in plan:
		if m.done or int(m.day) > weekday:
			continue
		m.done = true
		var move: Dictionary = MOVES[m.id]
		if move.has("grow"):
			grown = minf(grown + float(move.grow), MAX_POWER - OPEN_POWER)
		if move.has("his"):
			effects.append({"side": "his", "value": float(move.his), "until": clock + float(move.hours), "from": m.id})
		if move.has("you"):
			effects.append({"side": "you", "value": float(move.you), "until": clock + float(move.hours), "from": m.id})
		out.append(String(m.id))
	return out


# --- your answers ----------------------------------------------------------------

## Why `id` can't be used now ("" when it can): "closed", "cooldown" or "money".
func action_problem(id: String, clock: float, money: int) -> String:
	if stage != Stage.OPEN:
		return "closed"
	if float(ready_at.get(id, 0.0)) > clock:
		return "cooldown"
	if money < int(ACTIONS[id].price):
		return "money"
	return ""


## Hours until `id` can be used again.
func cooldown_left(id: String, clock: float) -> float:
	return maxf(0.0, float(ready_at.get(id, 0.0)) - clock)


## Uses `id` at `clock` (`week_end`: the clock when this week ends). Returns {ok: false}
## for a complaint that found nothing; Main pays, moves the guests and the reputation.
func act(id: String, clock: float, week_end: float) -> Dictionary:
	var a: Dictionary = ACTIONS[id]
	ready_at[id] = clock + float(a.cooldown)
	match id:
		"promo":
			effects.append({"side": "you", "value": float(a.you), "until": clock + float(a.hours), "from": id})
		"poach":
			effects.append({"side": "his", "value": float(a.his), "until": week_end, "from": id})
			gained_vips += int(a.guests)
		"complaint":
			if rng.randf() >= float(a.chance):
				return {"ok": false}
			effects.append({"side": "his", "value": float(a.his), "until": clock + float(a.hours), "from": id})
	return {"ok": true}


## What buying him out needs ("" when it can be done): "closed", "license", "weeks", "wins"
## or "money".
func buy_problem(license: int, money: int) -> String:
	if stage != Stage.OPEN:
		return "closed"
	if license < BUYOUT_LICENSE:
		return "license"
	if weeks_open < BUYOUT_WEEKS:
		return "weeks"
	if streak < BUYOUT_WINS:
		return "wins"
	if money < BUYOUT_PRICE:
		return "money"
	return ""


func buy() -> void:
	stage = Stage.BOUGHT
	effects.clear()
	plan.clear()


# --- the week ----------------------------------------------------------------------

## The week ended: who won it and who crossed the road. Starts the next week (he grows,
## his moves are planned). Empty when he was not open all week long... or at all.
func end_week(clock: float) -> Dictionary:
	if stage != Stage.OPEN:
		return {}
	var lead := week_lead()
	var won := lead > 0.0
	streak = streak + 1 if won else 0
	var out := {"won": won, "lead": lead, "taken_guests": taken_guests, "taken_vips": taken_vips,
		"gained_vips": gained_vips, "streak": streak, "name": name}
	lead_sum = 0.0
	lead_hours = 0.0
	taken_guests = 0
	taken_vips = 0
	gained_vips = 0
	weeks_open += 1
	grown = minf(grown + GROWTH, MAX_POWER - OPEN_POWER)
	effects = effects.filter(func(e: Dictionary) -> bool: return float(e.until) > clock)
	plan_week()
	return out


func to_save() -> Dictionary:
	return {"stage": stage, "name": name, "build_day": build_day, "weeks_open": weeks_open, "grown": grown,
		"effects": effects, "ready_at": ready_at, "plan": plan, "lead_sum": lead_sum, "lead_hours": lead_hours,
		"taken_guests": taken_guests, "taken_vips": taken_vips, "gained_vips": gained_vips, "streak": streak,
		"told": told}


func from_save(d: Dictionary) -> void:
	stage = clampi(int(d.get("stage", Stage.NONE)), Stage.NONE, Stage.BOUGHT) as Stage
	name = String(d.get("name", ""))
	if name == "" and stage != Stage.NONE:
		name = NAMES[0]
	build_day = int(d.get("build_day", 0))
	weeks_open = int(d.get("weeks_open", 0))
	grown = clampf(float(d.get("grown", 0.0)), 0.0, MAX_POWER - OPEN_POWER)
	effects.clear()
	for e: Dictionary in d.get("effects", []):
		if String(e.get("side", "")) in ["his", "you"]:
			effects.append({"side": String(e.side), "value": float(e.get("value", 0.0)), "until": float(e.get("until", 0.0)),
				"from": String(e.get("from", ""))})
	ready_at = {}
	var saved_ready: Dictionary = d.get("ready_at", {})
	for id: String in saved_ready:
		if ACTIONS.has(id):
			ready_at[id] = float(saved_ready[id])
	plan.clear()
	for m: Dictionary in d.get("plan", []):
		if MOVES.has(String(m.get("id", ""))):
			plan.append({"id": String(m.id), "day": int(m.get("day", 1)), "done": bool(m.get("done", false))})
	lead_sum = float(d.get("lead_sum", 0.0))
	lead_hours = float(d.get("lead_hours", 0.0))
	taken_guests = int(d.get("taken_guests", 0))
	taken_vips = int(d.get("taken_vips", 0))
	gained_vips = int(d.get("gained_vips", 0))
	streak = int(d.get("streak", 0))
	told = int(d.get("told", Stage.NONE))

class_name Resort
extends RefCounted
## The block across the road. From STARS stars on a casino may buy the lots opposite its
## door; what stands there keeps working whatever happens to the rating later.
##
## Every building draws high rollers (RICH): the number of guests a day has a ceiling, so
## who comes is what a big casino can still grow by.
## Parking: more guests come too.
## Restaurant: some guests on their way home go for a meal, pay for it and come back to
## play some more with what they have left. High rollers go twice as often.
## Hotel: in the evening and at night some guests take a room instead of going home; they
## come back in the morning, the casino's quiet hours, with a fresh wallet. High rollers
## stay twice as often, and celebrities come more often.
##
## Plain values in, plain values out; Main moves the money and the guests, City draws.

const STARS := 4
## x: where the lot starts, counted from the middle of the street door; `height`: of what
## stands there, for clicking on it.
const LOTS := {
	"parking": {"name": "LOT_PARKING", "desc": "LOT_PARKING_DESC", "built": "EVT_LOT_PARKING",
		"price": 100000, "upkeep": 300, "x": 8, "width": 16, "height": 3.0},
	"restaurant": {"name": "LOT_RESTAURANT", "desc": "LOT_RESTAURANT_DESC", "built": "EVT_LOT_RESTAURANT",
		"price": 300000, "upkeep": 800, "x": -20, "width": 12, "height": 9.0},
	"hotel": {"name": "LOT_HOTEL", "desc": "LOT_HOTEL_DESC", "built": "EVT_LOT_HOTEL",
		"price": 800000, "upkeep": 1500, "x": -7, "width": 14, "height": 16.0},
}
## The lots stand this far from the casino's front wall, across the road, this deep.
const LOT_ROW := 15
const LOT_DEPTH := 9

## Extra weight of high rollers among the guests, by building.
const RICH := {"parking": 6.0, "restaurant": 8.0, "hotel": 12.0}
const PARKING_FLOW := 1.1
## High rollers stop at the restaurant and the hotel this many times as often.
const RICH_STOPS := 2.0
## Added to the day's chance of a celebrity.
const HOTEL_CELEBRITY := 0.2

## Who stops by at all, and in what mood at least.
const GUESTS := ["tourist", "student", "regular", "high_roller"]
const MIN_MOOD := 40.0
## What comes back from a stop: this much better a mood, needs seen to.
const MOOD := 10.0

const MEAL_CHANCE := 0.25
const MEAL := {"high_roller": 300, "": 30}
const MEAL_HOURS := [1.5, 3.0]  # how long a meal takes
const MEAL_ROUNDS := 0.5  # of a new visit's rounds

const ROOM_CHANCE := 0.2
const ROOM := {"high_roller": 1000, "": 90}
const ROOMS := 40  # guests the hotel takes at a time
const ROOM_FROM_HOUR := 19.0  # guests take a room from this hour on...
const ROOM_TILL_HOUR := 5.0  # ...until this one
const MORNING := [8.0, 12.0]  # when they come back

var rng := RandomNumberGenerator.new()
var built: Array[String] = []
## Guests in the restaurant and the hotel: see stop().
var away: Array[Dictionary] = []
## The player was told about the lots (once).
var announced := false


func _init() -> void:
	rng.randomize()


func has(lot: String) -> bool:
	return lot in built


## The lot's ground, by the cell rows of the casino: `door`, the middle of the street
## door; `front`, the row of the casino's front wall.
static func rect(lot: String, door: float, front: int) -> Rect2i:
	return Rect2i(roundi(door) + int(LOTS[lot].x), front + LOT_ROW, int(LOTS[lot].width), LOT_DEPTH)


## All the lots together.
static func area(door: float, front: int) -> Rect2i:
	var box := Rect2i()
	var first := true
	for lot: String in LOTS:
		box = rect(lot, door, front) if first else box.merge(rect(lot, door, front))
		first = false
	return box


## Whether the lot shows: what is built always, the rest from STARS on.
func shows(lot: String, stars: int) -> bool:
	return has(lot) or stars >= STARS


## Why it can't be bought ("" when it can): "built", "stars" or "money".
func buy_problem(lot: String, stars: int, money: int) -> String:
	if has(lot):
		return "built"
	if stars < STARS:
		return "stars"
	if money < int(LOTS[lot].price):
		return "money"
	return ""


func build(lot: String) -> void:
	if not has(lot):
		built.append(lot)


func upkeep() -> int:
	var sum := 0
	for lot in built:
		sum += int(LOTS[lot].upkeep)
	return sum


func flow() -> float:
	return PARKING_FLOW if has("parking") else 1.0


func rollers() -> float:
	var sum := 0.0
	for lot: String in built:
		sum += float(RICH[lot])
	return sum


func celebrity_chance() -> float:
	return HOTEL_CELEBRITY if has("hotel") else 0.0


func rooms_taken() -> int:
	return away.filter(func(a: Dictionary) -> bool: return a.lot == "hotel").size()


static func _price(table: Dictionary, kind: String) -> int:
	return int(table.get(kind, table[""]))


static func _room_hours(hour: float) -> bool:
	return hour >= ROOM_FROM_HOUR or hour < ROOM_TILL_HOUR


## Where a guest on his way home stops by, if at all: {lot, kind, pay, wallet (what he
## has when he comes back, -1: a fresh one), rounds (share of a new visit's), at (when he
## comes back, on `clock`, in hours)}. Empty: he goes home.
func stop(kind: String, wallet: int, mood: float, hour: float, clock: float) -> Dictionary:
	if kind not in GUESTS or mood < MIN_MOOD:
		return {}
	var odds := RICH_STOPS if kind == "high_roller" else 1.0
	if has("hotel") and _room_hours(hour) and rooms_taken() < ROOMS and wallet >= _price(ROOM, kind) \
			and rng.randf() < ROOM_CHANCE * odds:
		var wait := fposmod(rng.randf_range(MORNING[0], MORNING[1]) - hour, 24.0)
		return {"lot": "hotel", "kind": kind, "pay": _price(ROOM, kind), "wallet": -1, "rounds": 1.0, "at": clock + wait}
	if has("restaurant") and wallet >= _price(MEAL, kind) and rng.randf() < MEAL_CHANCE * odds:
		var pay := _price(MEAL, kind)
		return {"lot": "restaurant", "kind": kind, "pay": pay, "wallet": wallet - pay, "rounds": MEAL_ROUNDS,
			"at": clock + rng.randf_range(MEAL_HOURS[0], MEAL_HOURS[1])}
	return {}


## The guest got there and paid.
func check_in(s: Dictionary) -> void:
	away.append(s)


## A guest whose time to come back has come, taken off the list; empty when there's none.
func next_back(clock: float) -> Dictionary:
	for i in away.size():
		if float(away[i].at) <= clock:
			var s := away[i]
			away.remove_at(i)
			return s
	return {}


func to_save() -> Dictionary:
	return {"built": built, "away": away, "announced": announced}


func from_save(d: Dictionary) -> void:
	built.clear()
	for lot: String in d.get("built", []):
		if LOTS.has(lot):
			built.append(lot)
	away.clear()
	for a: Dictionary in d.get("away", []):
		away.append({"lot": String(a.lot), "kind": String(a.kind), "pay": int(a.pay), "wallet": int(a.wallet),
			"rounds": float(a.rounds), "at": float(a.at)})
	announced = bool(d.get("announced", false))

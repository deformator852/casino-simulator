class_name Empire
extends RefCounted
## The player's casinos. One is played (its state is the save itself); the others
## are kept whole in the save and earn a share of their recent profit every week
## while nobody manages them. Money and time are shared: a casino the player
## switches to picks up the current day and the bank.
##
## A save with no "empire" key is one casino, as before.

const MAX := 2
## The license that opens a second casino (see License.SECOND_CASINO_LEVEL).
const LICENSE := License.SECOND_CASINO_LEVEL
const OPEN_PRICE := 250000
## A casino left alone earns this share of its average weekly profit...
const PASSIVE_SHARE := 0.75
## ...over its last weeks.
const PASSIVE_WEEKS := 4

## {"name", "save" (the casino's state while it isn't played, {} for the played one or one
## not yet built), "income" (a week, while not played)}
var casinos: Array[Dictionary] = [{"name": 1, "save": {}, "income": 0}]
var active := 0


## What a casino left alone earns a week, from its history (Main.history rows).
static func income_of(history: Array) -> int:
	var recent := history.slice(maxi(history.size() - PASSIVE_WEEKS, 0))
	if recent.is_empty():
		return 0
	var sum := 0
	for h: Dictionary in recent:
		sum += int(h.net)
	return maxi(roundi(float(sum) / recent.size() * PASSIVE_SHARE), 0)


## Why another casino can't be opened ("" when it can): "max", "license", "money".
func open_problem(license: int, money: int) -> String:
	if casinos.size() >= MAX:
		return "max"
	if license < LICENSE:
		return "license"
	if money < OPEN_PRICE:
		return "money"
	return ""


## The week's income of the casinos not played.
func weekly_income() -> int:
	var sum := 0
	for i in casinos.size():
		if i != active:
			sum += int(casinos[i].income)
	return sum


## Leaves the played casino (its state `current` and history) for casino `to`; returns
## the state to load: `to`'s own, or {} for a casino not built yet.
func switch(current: Dictionary, history: Array, to: int) -> Dictionary:
	var leaving := current.duplicate(true)
	leaving.erase("empire")
	casinos[active].save = leaving
	casinos[active].income = income_of(history)
	active = to
	var next: Dictionary = casinos[to].save
	casinos[to].save = {}
	casinos[to].income = 0
	return next


## Adds a casino, not built yet; returns its index.
func add() -> int:
	casinos.append({"name": casinos.size() + 1, "save": {}, "income": 0})
	return casinos.size() - 1


func to_save() -> Dictionary:
	return {"casinos": casinos, "active": active}


func from_save(d: Dictionary) -> void:
	casinos.clear()
	for c: Dictionary in d.get("casinos", []):
		casinos.append({"name": int(c.get("name", casinos.size() + 1)), "save": c.get("save", {}),
			"income": int(c.get("income", 0))})
	if casinos.is_empty():
		casinos.append({"name": 1, "save": {}, "income": 0})
	active = clampi(int(d.get("active", 0)), 0, casinos.size() - 1)

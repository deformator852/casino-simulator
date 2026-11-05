class_name Upgrades
extends RefCounted
## Upgrading a game (a slot or a table): levels 0..MAX, each one bought on top of the
## last. An upgraded game draws more guests and takes bigger bets, and costs more to
## keep. Upgraded games wear a frame on the floor and stars above them, bronze,
## silver, gold (see Props.upgrade_mark). Plain numbers in, plain numbers out.

const MAX := 3
## Price of reaching each level, as a share of the item's price.
const COST := [0.0, 0.6, 1.75, 3.0]
## The license each level needs.
const LICENSE := [1, 1, 2, 3]
## Multipliers by level.
const ATTRACT := [1.0, 1.4, 1.7, 2.0]
const BET := [1.0, 1.25, 1.5, 2.0]
const UPKEEP := [1.0, 1.2, 1.5, 2.0]
## Frame and star colors by level: bronze, silver, gold.
const COLORS: Array[Color] = [Color.WHITE, Color("c0662a"), Color("9fc2ee"), Color("ffc21a")]

## Why a game can't go up a level (upgrade_problem returns "" when it can).
const NOT_A_GAME := "game"
const TOP := "max"
const NO_LICENSE := "license"
const NO_MONEY := "money"


## Games with bets; services and the sportsbook counter have nothing to upgrade.
static func upgradable(d: Dictionary) -> bool:
	return d.has("game") and d.game.has("bet") and d.game.type != "sports"


## What the next level costs from `level`, 0 at the top.
static func price(d: Dictionary, level: int) -> int:
	return roundi(int(d.price) * float(COST[level + 1])) if level < MAX else 0


## Everything paid for the levels up to `level` (half of it comes back on selling).
static func invested(d: Dictionary, level: int) -> int:
	var sum := 0
	for l in range(1, level + 1):
		sum += roundi(int(d.price) * float(COST[l]))
	return sum


static func attract(d: Dictionary, level: int) -> int:
	return roundi(int(d.attract) * float(ATTRACT[level]))


static func upkeep(d: Dictionary, level: int) -> int:
	return roundi(int(d.upkeep) * float(UPKEEP[level]))


static func bet(level: int) -> float:
	return BET[level]


static func upgrade_problem(d: Dictionary, level: int, license: int, money: int) -> String:
	if not upgradable(d):
		return NOT_A_GAME
	if level >= MAX:
		return TOP
	if license < LICENSE[level + 1]:
		return NO_LICENSE
	if money < price(d, level):
		return NO_MONEY
	return ""


## One level up for several games at once: the lowest levels first, then the cheapest,
## as far as the money goes. `games`: [[item, level], ...]. Returns
## games: how many of them can be upgraded at all; open: how many of those aren't at the
## top; allowed: indices of those the license lets go up; pick: indices of those bought
## now; cost: what `pick` costs; allowed_cost: what `allowed` would cost; license: the
## lowest level some game still waits for (0 when none does).
static func group_plan(games: Array, license: int, money: int) -> Dictionary:
	var plan := {"games": 0, "open": 0, "allowed": [], "pick": [], "cost": 0, "allowed_cost": 0, "license": 0}
	var allowed: Array = []
	for i in games.size():
		var d: Dictionary = games[i][0]
		var level: int = games[i][1]
		if not upgradable(d):
			continue
		plan.games += 1
		if level >= MAX:
			continue
		plan.open += 1
		var need: int = LICENSE[level + 1]
		if license < need:
			plan.license = need if plan.license == 0 else mini(plan.license, need)
			continue
		allowed.append([level, price(d, level), i])
	allowed.sort()
	var left := money
	for a: Array in allowed:
		plan.allowed.append(a[2])
		plan.allowed_cost += a[1]
		if a[1] <= left:
			left -= a[1]
			plan.pick.append(a[2])
			plan.cost += a[1]
	return plan

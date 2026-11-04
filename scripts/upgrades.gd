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

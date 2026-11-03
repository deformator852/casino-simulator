class_name Specials
extends RefCounted
## The rules of the top licenses' special items; Main does what shows and moves the
## money. Which item does what is in Catalog ("special", "progressive").
##
## Progressive jackpot: every bet at such a machine feeds one pool shared by all of
## them; any round may win the whole pool. A bigger pool draws more guests.
## Grand piano: guests in its hall grow happier and stay longer.
## Wishing fountain: a guest walking past tosses a coin once a visit and plays longer.
## Stage: an evening show every day: tickets, more guests and high rollers, mood.

const JACKPOT_SEED := 5000  # what the pool starts from, after every win too
const JACKPOT_SHARE := 0.03  # of each bet goes to the pool
const JACKPOT_CHANCE := 0.002  # of winning it, per round
const JACKPOT_ATTRACT_STEP := 5000  # the pool adds 1 appeal per this much...
const JACKPOT_ATTRACT_MAX := 30  # ...up to this
const JACKPOT_REP := 2.0
const JACKPOT_MOOD := 5.0  # everybody in the casino saw it

const PIANO_MOOD := 0.25  # a second
const PIANO_STAY := 0.03  # chance a second of one more round

const WISH_RADIUS := 2.8  # m from the fountain's center
const WISH_COIN := [5, 25]
const WISH_COIN_RICH := [100, 300]
const WISH_MOOD := 8.0
const WISH_ROUNDS := 5

const SHOW_HOUR := 21.0
const SHOW_HOURS := 2.0
const SHOW_FLOW := 1.6
const SHOW_ROLLERS := 10.0  # extra weight of high rollers among new guests
const SHOW_MOOD := 0.3  # a second, in the stage's hall
const TICKET := 40
const TICKET_RICH := 400

var rng := RandomNumberGenerator.new()
var pool := JACKPOT_SEED
var show_day := 0  # the last day a show started
var show_running := false


func _init() -> void:
	rng.randomize()


## A round with `bet` at a progressive machine: the prize, 0 almost always.
func jackpot_round(bet: int) -> int:
	pool += roundi(bet * JACKPOT_SHARE)
	if rng.randf() >= JACKPOT_CHANCE:
		return 0
	var prize := pool
	pool = JACKPOT_SEED
	return prize


func jackpot_attract() -> int:
	return mini(pool / JACKPOT_ATTRACT_STEP, JACKPOT_ATTRACT_MAX)


func wish_coin(rich: bool) -> int:
	var r: Array = WISH_COIN_RICH if rich else WISH_COIN
	return rng.randi_range(r[0], r[1])


static func ticket(rich: bool) -> int:
	return TICKET_RICH if rich else TICKET


## Moves the evening show on: true at the moment a show starts (one a day).
func update_show(hour: float, day: int, has_stage: bool) -> bool:
	var on := has_stage and hour >= SHOW_HOUR and hour < SHOW_HOUR + SHOW_HOURS
	if not on:
		show_running = false
		return false
	if show_day == day:
		show_running = show_running and has_stage
		return false
	show_day = day
	show_running = true
	return true


func to_save() -> Dictionary:
	return {"pool": pool, "show_day": show_day}


func from_save(d: Dictionary) -> void:
	pool = int(d.get("pool", JACKPOT_SEED))
	show_day = int(d.get("show_day", 0))
	show_running = false

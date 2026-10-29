class_name Challenges
extends RefCounted
## Tasks of the week: PER_WEEK of them each week, picked from POOL among those the
## casino can do, each paying a reward once done. Progress is read from the week's
## stats (Main's stats dictionary, plus "net"); the targets grow with the license and
## with how the last week went. Emits `completed` for each task as it gets done.

signal completed(task: Dictionary)

const PER_WEEK := 2
## Reputation for each task done.
const REP := 3.0
## Money for a task, by license level.
const REWARD := [1500, 4000, 10000, 20000, 35000]
## Tasks: the stat they count, the target by license level, what the casino needs for
## them ("bar", "sports", "cards"; Main says what it has). `grow`: the target is at
## least last week's value of the stat times this.
const POOL := {
	"guests": {"stat": "guests", "target": [30, 60, 120, 200, 300], "grow": 1.15},
	"profit": {"stat": "net", "target": [3000, 15000, 40000, 100000, 200000], "grow": 1.15},
	"high_rollers": {"stat": "high_rollers", "target": [1, 2, 4, 6, 8]},
	"caught": {"stat": "caught", "target": [1, 2, 3, 4, 5]},
	"bar": {"stat": "bar", "target": [200, 600, 1500, 3000, 5000], "needs": "bar"},
	"sports": {"stat": "sports_bets", "target": [5, 10, 20, 30, 40], "needs": "sports"},
	"tournament": {"stat": "tournaments", "target": [1, 1, 1, 1, 1], "needs": "cards"},
}

var rng := RandomNumberGenerator.new()
## This week's tasks: {kind, target, reward, done}.
var tasks: Array[Dictionary] = []
## Tasks done over the whole game (a goal of the last license).
var done_total := 0


## New tasks for a week. `last` is last week's stats (empty in the first week),
## `has` what the casino has (see "needs" in POOL).
func plan(license: int, last: Dictionary, has: Array) -> void:
	var lvl := clampi(license, 1, REWARD.size()) - 1
	var kinds: Array = []
	for k: String in POOL:
		var need: String = POOL[k].get("needs", "")
		if need == "" or need in has:
			kinds.append(k)
	tasks.clear()
	for i in mini(PER_WEEK, kinds.size()):
		var k: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		kinds.erase(k)
		tasks.append({"kind": k, "target": target(k, lvl, last), "reward": REWARD[lvl], "done": false})


static func target(kind: String, lvl: int, last: Dictionary) -> int:
	var p: Dictionary = POOL[kind]
	var t: int = p.target[lvl]
	if p.has("grow"):
		var grown := roundi(float(last.get(p.stat, 0)) * float(p.grow))
		var step := 500 if kind == "profit" else 5
		t = maxi(t, ceili(grown / float(step)) * step)
	return t


static func progress(task: Dictionary, stats: Dictionary) -> int:
	return int(stats.get(POOL[task.kind].stat, 0))


## Marks the tasks the stats have reached and emits `completed` for each.
func update(stats: Dictionary) -> void:
	for t in tasks:
		if not t.done and progress(t, stats) >= int(t.target):
			t.done = true
			done_total += 1
			completed.emit(t)


## Rows for the HUD: {kind, value, target, reward, done}.
func rows(stats: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in tasks:
		out.append({"kind": t.kind, "value": mini(progress(t, stats), t.target), "target": t.target,
			"reward": t.reward, "done": t.done})
	return out


func to_save() -> Dictionary:
	return {"tasks": tasks, "done_total": done_total}


func from_save(d: Dictionary) -> void:
	tasks.clear()
	for t: Dictionary in d.get("tasks", []):
		if POOL.has(t.get("kind", "")):
			tasks.append({"kind": String(t.kind), "target": int(t.target), "reward": int(t.reward), "done": bool(t.done)})
	done_total = int(d.get("done_total", 0))

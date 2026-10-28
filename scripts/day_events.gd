class_name DayEvents
## Events that make days of the week differ. Each week is planned ahead
## (see Main.week_events), so the week report can show a forecast.
## Names are translation keys: EVENT_<ID> and EVENT_<ID>_DESC.
##
## spawn: multiplier of the guest flow; kinds: multipliers of guest kind weights;
## inspector: the inspector comes for sure; mood: good / bad / warn (color).

const EVENTS := {
	"friday": {"spawn": 2.0, "mood": "good"},
	"saturday": {"spawn": 1.4, "kinds": {"high_roller": 3.0}, "mood": "good"},
	"rain": {"spawn": 0.75, "kinds": {"tourist": 0.3, "regular": 1.5}, "mood": "bad"},
	"bus": {"spawn": 1.4, "kinds": {"tourist": 3.0}, "mood": "good"},
	"stipend": {"spawn": 1.2, "kinds": {"student": 4.0}, "mood": "good"},
	"convention": {"kinds": {"high_roller": 4.0}, "mood": "good"},
	"sharps": {"kinds": {"cheater": 4.0}, "mood": "bad"},
	"audit": {"inspector": true, "mood": "warn"},
}
## Fixed events by day of the week (1 = Monday).
const WEEKLY := {5: "friday", 6: "saturday"}
## Other days get a random event with this chance.
const RANDOM_CHANCE := 0.6
const RANDOM_POOL := ["rain", "bus", "stipend", "convention", "sharps", "audit"]
const MOOD_COLORS := {"good": Color(1.0, 0.8, 0.35), "bad": Color(1.0, 0.5, 0.4), "warn": Color(0.55, 0.8, 1.0)}


## Events for the 7 days of week `week` (1-based); "" is an ordinary day.
static func plan_week(week: int) -> Array[String]:
	var out: Array[String] = []
	var prev := ""
	for d in range(1, 8):
		var e := ""
		if WEEKLY.has(d):
			e = WEEKLY[d]
		elif not (week == 1 and d == 1) and randf() < RANDOM_CHANCE:
			var pool := RANDOM_POOL.duplicate()
			pool.erase(prev)
			# No cheaters on tour before they start coming at all (day 2).
			if week == 1 and d < 3:
				pool.erase("sharps")
			e = pool.pick_random()
		out.append(e)
		prev = e
	return out


static func spawn_multiplier(id: String) -> float:
	return EVENTS[id].get("spawn", 1.0) if id != "" else 1.0


static func kind_multiplier(id: String, kind: String) -> float:
	return EVENTS[id].get("kinds", {}).get(kind, 1.0) if id != "" else 1.0


static func sure_inspection(id: String) -> bool:
	return id != "" and EVENTS[id].get("inspector", false)


static func color(id: String) -> Color:
	return MOOD_COLORS[EVENTS[id].mood]

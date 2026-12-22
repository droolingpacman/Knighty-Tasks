class_name Vesper
extends RefCounted
## What Vesper, the shopkeeper, says next, and what she remembers. Her lines are in vesper_lines.gd.
##
## Big news comes first (a new rank or land, a first of a grade, a boss that finally fell, long streaks),
## each told once. Then what's going on today, each once a day. Then small talk. A line she said
## recently stays away until the others of its topic have had their turn.
##
## She knows only what the game already saves on the phone. A task is quoted by name only if it isn't a
## Health task (by category, or by the look of its name) and the line still fits her bubble.

const RARE_GRADE := 4 ## Ashen: a pull this good or better is a rare one.
const RECENT_MAX := 300 ## Lines she keeps track of having said.
const STUCK_BOSS := 3 ## Losses to the same boss before she brings it up...
const STUCK_TRIAL := 2 ## ...and to the Trial rival.
const AWAY_DAYS := 4 ## Days since the last visit that count as away...
const AWAY_LONG_DAYS := 14 ## ...and as a long time.
const QUIET_DAYS := 3 ## Days without a task that make the next one a return.
const GOAL_OVER := 8 ## Tasks in a day that go well past the goal.
const BIG_TIER := 2
const STREAK_FROM := 3 ## Shortest run of days worth a word.
const TASK_STREAK_FROM := 5
const DRY_PULLS := 50 ## Pulls without the guaranteed grade: a dry spell...
const CLOSE_PULLS := 10 ## ...until this few are left before the guarantee.
const EVENT_SHARE := 0.6 ## How often a tap gets one of today's events, while there are any.
const STREAK_MARKS := [7, 14, 30, 50, 100, 200, 365]
const TOTAL_MARKS := [10, 50, 100, 250, 500, 1000, 2500, 5000]
const LEVEL_MARKS := [10, 25, 50, 75, 100, 125, 150, 175, 200, 225, 250, 275, 300]
const FIRST_GRADE := 2 ## Steel: the first grade worth remarking on.
const SMALL_TALK := ["tap", "skulls", "wares", "shop", "herself", "advice", "fond", "knighthood"]
const SHELVES := {"weapon": "the weapon shelf", "armor": "the armor shelf", "accessory": "the trinket shelf",
	"skill": "the bookshelf"}
## Parts of words that make a task's name private, whatever it's filed under. Too many is fine: she has other lines.
const PRIVATE_WORDS := ["medic", "meds", " med ", "pill", "prescri", "pharma", "vitamin", "dose", "inject", "insulin",
	"inhaler", "vaccin", "antidep", "antibio", "doctor", " dr ", " dr.", "dentist", "dental", "teeth", "tooth", "floss",
	"therap", "counsel", "psych", "mental", "clinic", "hospital", "surg", "physio", "rehab", "detox", "sober", "drink",
	"alcohol", "smok", "vape", "nicotine", " aa ", " na ", "blood", "glucose", "sugar", "scan", "x-ray", "mri", "checkup",
	"check-up", "check up", "symptom", "pain", "sick", "cancer", "chemo", "dialysis", "diabet", "diagnos", "anxi", "depress",
	"panic", "weigh", "calorie", "diet", "fasting", "period", "pregnan", "fertil", "birth control", "condom", "sex", "std",
	"hiv", "shower", "bath", "gym", "workout", "exercis", "yoga", "sleep", "nurse", "hospice", "funeral", "wound", "bandage"]
const NUMBERS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven",
	"twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
## Dates she notices, by month and day. Easter, Thanksgiving and Friday the 13th move: see holiday().
const HOLIDAYS := {"01-01": "new_year", "02-14": "valentine", "04-01": "april_fools", "06-21": "solstice_summer",
	"10-31": "halloween", "12-21": "solstice_winter", "12-24": "christmas_eve", "12-25": "christmas",
	"12-31": "new_year_eve"}
const HAPPY := ["boss_beaten", "level", "rare", "goal", "goal_over", "christmas"] ## Said with a smile...
const HAPPY_KINDS := ["rank_", "grade_", "streak_", "total_"] ## ...as are topics that begin with these.

## Whether a text fits her bubble. The Shopkeeper sets it: this file loads with the save, before any screen.
static var fits := func(_text: String) -> bool: return true
static var clock := {} ## Set by tools (screenshots) to fake the time: {"day", "hour"}.


# --- Memory (PlayerState.vesper) ----------------------------------------------

## What she remembers, as a new game has it. Every key is always there.
static func new_memory() -> Dictionary:
	return {
		"recent": [], # hashes of the lines she said, oldest first
		"marks": {"rank": 0, "land": 0, "grade": 0, "streak": 0, "total": 0, "level": 0}, # the highest she's told of each
		"day": "", "told": [], # today's events already mentioned, and the day they belong to
		"last_visit": "", # day key
		"boss_stage": -1, "boss_losses": 0, # the boss last lost to, and how often
		"boss_beaten": -1, # one that fell after STUCK_BOSS losses, not mentioned yet
		"trial_losses": 0, # at the current rank
		"favor": -1, # the last of her favors she has asked for (VesperFavors)
	}


## Reads her memory from a save, dropping what's missing or broken.
static func load_memory(saved: Variant) -> Dictionary:
	var m := new_memory()
	if not saved is Dictionary:
		return m
	if saved.get("recent") is Array:
		for h in saved["recent"].slice(-RECENT_MAX):
			if h is float or h is int:
				m["recent"].append(int(h))
	if saved.get("marks") is Dictionary:
		for key in m["marks"]:
			m["marks"][key] = _count(saved["marks"].get(key), 0)
	for key in ["day", "last_visit"]:
		if DayKey.is_valid(str(saved.get(key, ""))):
			m[key] = str(saved[key])
	if saved.get("told") is Array:
		m["told"] = saved["told"].map(func(t): return str(t))
	for key in ["boss_stage", "boss_beaten", "favor"]:
		m[key] = _count(saved.get(key), -1)
	for key in ["boss_losses", "trial_losses"]:
		m[key] = _count(saved.get(key), 0)
	return m


static func _count(v: Variant, least: int) -> int:
	return maxi(int(v), least) if v is float or v is int else least


## Keeps count of lost boss fights and Trials, from the battle's events (Combat).
static func note_battle(state: PlayerState, events: Array) -> void:
	var m := state.vesper
	for e in events:
		match e["type"]:
			"boss_failed":
				if m["boss_stage"] != state.stage:
					m["boss_stage"] = state.stage
					m["boss_losses"] = 0
				m["boss_losses"] += 1
			"stage_clear":
				var cleared: int = e["stage"] - 1
				if cleared == m["boss_stage"]:
					if m["boss_losses"] >= STUCK_BOSS:
						m["boss_beaten"] = cleared
					m["boss_losses"] = 0
			"trial_failed":
				m["trial_losses"] += 1
			"promoted":
				m["trial_losses"] = 0


# --- What she says ------------------------------------------------------------
# Each returns {"text", "topic", "happy"} and remembers it. `now` is {"day": day key, "hour": 0-23}.

static func now() -> Dictionary:
	return clock if not clock.is_empty() else {"day": DayKey.today(), "hour": Time.get_datetime_dict_from_system()["hour"]}


## As the player walks in: news, else something from today, else a welcome.
static func greet(state: PlayerState, journal: Journal, at: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var line := _reaction(state, journal, at, rng, 1.0)
	state.vesper["last_visit"] = at["day"]
	return line if not line.is_empty() else _say(state, ["welcome"] + _hour_topics(at["hour"]), {}, rng)


## On a tap: news, else often something from today, else small talk.
static func tap(state: PlayerState, journal: Journal, at: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var back: bool = state.vesper["last_visit"] != "" \
		and Journal._days_between(state.vesper["last_visit"], at["day"]) >= AWAY_DAYS
	var line := _reaction(state, journal, at, rng, 1.0 if back else EVENT_SHARE)
	state.vesper["last_visit"] = at["day"] # the page may have been open since another day
	if not line.is_empty():
		return line
	var land: String = Biomes.for_stage(state.stage)["id"]
	return _say(state, SMALL_TALK + ["at_" + land] + _hour_topics(at["hour"]) + _weekday_topics(at["day"]), {}, rng)


## After a pull: a first of its grade, a rare one, the shelf's new level, else a word on the goods.
## `level` is the banner's summon level before the pull.
static func pulled(state: PlayerState, banner: String, results: Array, free: bool, level: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var best: int = results.map(func(r): return Shop.result_grade(r)).max()
	if best >= FIRST_GRADE and best > state.vesper["marks"]["grade"] and best == top_grade(state):
		state.vesper["marks"]["grade"] = best
		return _say(state, [_known("grade_", best)], {"grade": Balance.GRADES[best]}, rng)
	if best >= RARE_GRADE:
		return _say(state, ["rare"], {}, rng)
	var after := Balance.summon_level(state.summons[banner]["pulls"])
	if after > level:
		return _say(state, ["shelf_level"], {"n": after}, rng)
	var luck := _luck(state, banner)
	if not luck.is_empty() and rng.randf() < 0.3:
		return _say(state, [luck["topic"]], luck["words"], rng)
	if free:
		return _say(state, ["free_pull"], {}, rng)
	if results.size() >= 30:
		return _say(state, ["big_pull"], {}, rng)
	if results.size() >= 10:
		return _say(state, ["ten_pull"], {}, rng)
	return _say(state, ["pull", "pull_" + banner], {}, rng)


## When a pull costs `count` more of a currency ("stars" or "scrolls") than there is.
static func missing(state: PlayerState, currency: String, count: int, rng: RandomNumberGenerator) -> Dictionary:
	return _say(state, ["no_" + currency], {currency: count}, rng)


## The first untold news or, `share` of the time, an event from today. {} if there's nothing.
static func _reaction(state: PlayerState, journal: Journal, at: Dictionary, rng: RandomNumberGenerator,
		share: float) -> Dictionary:
	var m := state.vesper
	for item in news(state, journal, at):
		if item.has("mark"):
			m["marks"][item["mark"]] = item["value"]
		if item["topic"] == "boss_beaten":
			m["boss_beaten"] = -1
		elif item["topic"] == "first_visit":
			m["last_visit"] = at["day"]
		return _say(state, [item["topic"]], item["words"], rng)
	if m["day"] != at["day"]:
		m["day"] = at["day"]
		m["told"] = []
	if rng.randf() >= share:
		return {}
	for tier in events(state, journal, at):
		var left: Array = tier.filter(func(e): return not e["key"] in m["told"])
		while not left.is_empty():
			var e: Dictionary = left.pop_at(rng.randi() % left.size())
			var line := _say(state, [e["topic"]], e["words"], rng)
			if not line.is_empty(): # empty: a task name too long for her bubble
				m["told"].append(e["key"])
				return line
	return {}


## Big news she hasn't told yet, most important first: {"topic", "words"}, and the mark it moves.
## Only the newest of each kind: jumping two ranks is one piece of news.
static func news(state: PlayerState, journal: Journal, at: Dictionary) -> Array:
	var m := state.vesper
	var marks: Dictionary = m["marks"]
	var out := []
	if m["last_visit"] == "" and Shop.BANNERS.all(func(b): return state.summons[b]["pulls"] == 0) \
			and Shop.free_ready(state, at["day"]):
		out.append({"topic": "first_visit", "words": {}})
	if state.rank > marks["rank"]:
		out.append({"topic": _known("rank_", state.rank), "words": {"rank": Promotion.name_of(state.rank)},
			"mark": "rank", "value": state.rank})
	if m["boss_beaten"] >= 0:
		out.append({"topic": "boss_beaten", "words": {"stage": Balance.stage_name(m["boss_beaten"])}})
	var land := Biomes.index_for_stage(state.best_stage)
	if land > marks["land"]:
		out.append({"topic": _known("land_", land), "words": {}, "mark": "land", "value": land})
	var grade := top_grade(state)
	if grade >= FIRST_GRADE and grade > marks["grade"]:
		out.append({"topic": _known("grade_", grade), "words": {"grade": Balance.GRADES[grade]},
			"mark": "grade", "value": grade})
	for kind in [["streak", STREAK_MARKS, journal.day_streak(at["day"])], ["total", TOTAL_MARKS, journal.total_logged()],
			["level", LEVEL_MARKS, state.hero_level]]:
		var reached := _highest(kind[1], kind[2])
		if reached > marks[kind[0]]:
			var topic: String = "level" if kind[0] == "level" else "%s_%d" % [kind[0], reached]
			out.append({"topic": topic, "words": {"n": kind[2]}, "mark": kind[0], "value": reached})
	return out


## What's going on today, in three tiers, most important first: {"topic", "key", "words"}. Each key is told
## once a day.
static func events(state: PlayerState, journal: Journal, at: Dictionary) -> Array:
	var m := state.vesper
	var day: String = at["day"]
	var first := []
	var second := []
	var third := []

	var gap := Journal._days_between(m["last_visit"], day) if m["last_visit"] != "" else 0
	if gap >= AWAY_DAYS:
		first.append(_event("away_long" if gap >= AWAY_LONG_DAYS else "away"))
	if holiday(day) != "":
		first.append(_event(holiday(day)))

	var count := journal.count_on(day)
	if count >= GOAL_OVER:
		first.append(_event("goal_over", {"n": count}))
	elif count >= Journal.DAILY_GOAL:
		first.append(_event("goal", {"n": count}))
	elif count > 0 and _was_quiet(journal, day):
		first.append(_event("return"))
	elif count == 1:
		second.append(_event("first_task"))
	elif count > 1:
		second.append(_event("tasks_today", {"n": count}, "tasks_today:%d" % count))
	if count > 0 and journal.day_streak(day) >= STREAK_FROM:
		second.append(_event("streak", {"n": journal.day_streak(day)}))
	for id in journal.done_on(day):
		if not journal.tasks.has(id):
			continue
		var t: Dictionary = journal.tasks[id]
		if int(t["tier"]) >= BIG_TIER:
			second.append(_event("big_task"))
		if t.get("category", "") != "health" and Journal.CATEGORIES.has(t.get("category", "")):
			third.append(_event(t["category"]))
		if quotable(t):
			var run := journal.streak(id, day)
			if run >= TASK_STREAK_FROM:
				second.append(_event("task_streak", {"task": t["name"], "n": run}, "task:" + id))
			else:
				second.append(_event("task", {"task": t["name"]}, "task:" + id))

	if m["boss_losses"] >= STUCK_BOSS and state.best_stage <= m["boss_stage"]:
		second.append(_event("boss_stuck", {"stage": Balance.stage_name(m["boss_stage"])}))
	if m["trial_losses"] >= STUCK_TRIAL:
		second.append(_event("trial_stuck"))
	if Shop.free_ready(state, day):
		second.append(_event("free"))
	elif Shop.BANNERS.all(func(b): return Shop.missing(state, b, 1) > 0):
		third.append(_event("nothing"))
	elif state.currencies["stars"] >= Shop.cost("weapon", 60):
		third.append(_event("rich"))
	for banner in Shop.BANNERS:
		var luck := _luck(state, banner)
		if not luck.is_empty():
			(second if luck["topic"] == "pity_close" else third).append(luck)
	for topic in _hour_topics(at["hour"]) + _weekday_topics(day):
		if topic in ["night", "morning", "weekend", "monday"]:
			third.append(_event(topic))
	return [first, second, third]


static func _event(topic: String, words := {}, key := "") -> Dictionary:
	return {"topic": topic, "key": key if key != "" else topic, "words": words}


## A banner's guarantee coming up, or a long run without a good pull. {} for neither.
static func _luck(state: PlayerState, banner: String) -> Dictionary:
	var pity: int = state.summons[banner]["pity"]
	var left := Balance.PITY_PULLS - pity
	if left >= 2 and left <= CLOSE_PULLS:
		return _event("pity_close", {"n": left, "shelf": SHELVES[banner]}, "pity_close:" + banner)
	if pity >= DRY_PULLS and left > CLOSE_PULLS:
		return _event("dry", {"shelf": SHELVES[banner]})
	return {}


## Whether a task may be quoted by name: never a Health task, nor one that sounds like it.
static func quotable(task: Dictionary) -> bool:
	var category: String = task.get("category", "")
	var padded := " %s " % str(task["name"]).to_lower()
	return category != "health" and Journal.CATEGORIES.has(category) and task["name"].strip_edges() != "" \
		and Journal.guess_category(task["name"]) != "health" and not PRIVATE_WORDS.any(func(w): return padded.contains(w))


## Nothing logged on the days just before `day`, though there was something earlier.
static func _was_quiet(journal: Journal, day: String) -> bool:
	for back in range(1, QUIET_DAYS + 1):
		if journal.count_on(DayKey.shift(day, -back)) > 0:
			return false
	return journal.logs.keys().any(func(d): return d < day and journal.count_on(d) > 0)


## The highest grade owned, in gear or skills.
static func top_grade(state: PlayerState) -> int:
	var best := 0
	for id in state.items:
		best = maxi(best, Balance.grade_of(int(str(id).get_slice("_", 1))))
	for id in state.skills:
		best = maxi(best, SkillDB.info(id)["grade"])
	return mini(best, Balance.GRADES.size() - 1)


## The topic of a date worth noticing, or "".
static func holiday(day: String) -> String:
	var year := day.substr(0, 4).to_int()
	var month := day.substr(5, 2).to_int()
	var date := day.substr(8, 2).to_int()
	if day == easter(year):
		return "easter"
	if HOLIDAYS.has(day.substr(5)):
		return HOLIDAYS[day.substr(5)]
	if month == 11 and DayKey.weekday(day) == 4 and date >= 22 and date <= 28:
		return "thanksgiving"
	if date == 13 and DayKey.weekday(day) == 5:
		return "friday_13"
	return ""


## Easter Sunday's day key (the Gregorian computus).
static func easter(year: int) -> String:
	var a := year % 19
	var b := year / 100
	var c := year % 100
	var h := (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
	var l := (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7
	var m := (a + 11 * h + 22 * l) / 451
	var n := h + l - 7 * m + 114
	return "%04d-%02d-%02d" % [year, n / 31, n % 31 + 1]


static func _hour_topics(hour: int) -> Array:
	if hour < 5:
		return ["night"]
	if hour < 11:
		return ["morning"]
	return ["afternoon"] if hour >= 12 and hour < 17 else (["evening"] if hour >= 17 else [])


static func _weekday_topics(day: String) -> Array:
	var w := DayKey.weekday(day)
	return ["weekend"] if w in [0, 6] else (["monday"] if w == 1 else [])


# --- Picking the words --------------------------------------------------------

## Picks a line from the topics, fills in the words and remembers it. Lines not said lately come first; once
## all have been, one of those said longest ago. {} if none fits the bubble.
static func _say(state: PlayerState, topics: Array, words: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var recent: Array = state.vesper["recent"]
	var options := []
	for topic in topics:
		for line in VesperLines.LINES[topic]:
			var text := fill(line, words)
			if not words.has("task") or fits.call(text): # the others are known to fit
				options.append({"text": text, "topic": topic, "hash": line.hash(), "age": recent.find(line.hash())})
	if options.is_empty():
		return {}
	var fresh := options.filter(func(o): return o["age"] < 0)
	if fresh.is_empty():
		options.sort_custom(func(a, b): return a["age"] < b["age"])
		fresh = options.slice(0, maxi(1, options.size() / 3))
	var pick: Dictionary = fresh[rng.randi() % fresh.size()]
	recent.erase(pick["hash"])
	recent.append(pick["hash"])
	while recent.size() > RECENT_MAX:
		recent.pop_front()
	return {"text": pick["text"], "topic": pick["topic"], "happy": _is_happy(pick["topic"])}


## Puts the words into a line. The task's name goes last, so nothing in it is taken for a word to fill.
static func fill(line: String, words: Dictionary) -> String:
	for key in words:
		var v = words[key]
		match key:
			"n":
				line = line.replace("{n}", number(v)).replace("{N}", _capital(number(v)))
			"stars", "scrolls":
				line = line.replace("{%s}" % key, "%d %s" % [v, key.capitalize() if v != 1 else key.capitalize().trim_suffix("s")])
			"shelf":
				line = line.replace("{shelf}", v).replace("{Shelf}", _capital(v))
			"task":
				pass
			_:
				line = line.replace("{%s}" % key, v)
	return line.replace("{task}", words["task"]) if words.has("task") else line


## A number as she'd say it: a word up to twenty, digits past that.
static func number(n: int) -> String:
	return NUMBERS[n] if n >= 0 and n < NUMBERS.size() else str(n)


static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


static func _highest(marks: Array, value: int) -> int:
	var best := 0
	for mark in marks:
		if value >= mark:
			best = mark
	return best


## "rank_4", or "rank_up" for one with no lines of its own yet.
static func _known(kind: String, i: int) -> String:
	var topic := kind + str(i)
	return topic if VesperLines.LINES.has(topic) else kind + "up"


static func _is_happy(topic: String) -> bool:
	return topic in HAPPY or HAPPY_KINDS.any(func(k): return topic.begins_with(k))

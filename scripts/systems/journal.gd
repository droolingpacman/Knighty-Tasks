class_name Journal
extends RefCounted
## The real-life half of the game: your task library, the day-by-day log, and
## the rules that turn logged tasks into rewards and the Ledger's suggestions.
##
## Every function that depends on "today" takes it as a parameter, so tests can
## pretend to be any date. Saved separately from game progress (Game.JOURNAL_PATH):
## resetting the game never touches your history.

const VERSION := 1

## Category id -> [display name, currency it earns, icon name, examples].
const CATEGORIES := {
	"care": ["Care", "hearts", "heart", "pets, family, friends"],
	"chores": ["Chores", "ingots", "ingot", "dishes, laundry, errands"],
	"work": ["Work", "scrolls", "scroll", "job, study, projects"],
	"health": ["Health", "crystals", "crystal", "exercise, shower, sleep"],
	"personal": ["Personal", "stars", "star", "hobbies, reading, self-care"],
}
const CATEGORY_ORDER := ["care", "chores", "work", "health", "personal"]
const CURRENCY_NAMES := {
	"hearts": "Hearts", "ingots": "Ingots", "scrolls": "Scrolls", "crystals": "Crystals", "stars": "Stars",
}

const TIERS := ["Small", "Medium", "Big"]
const TIER_MULT := [1, 3, 8]
## Reward for a Small task, per currency. Medium and Big multiply this.
const BASE_REWARD := {"hearts": 2, "ingots": 6, "scrolls": 2, "crystals": 2, "stars": 2}

const STREAK_BONUS_PER_DAY := 0.02 ## +2% reward per day of a task's streak...
const STREAK_BONUS_CAP := 0.5 ## ...up to +50%.
const DAILY_GOAL := 5 ## Tasks per day to unlock the daily chest.
const CHEST_REWARD := {"stars": 8, "ingots": 15}
const CHEST_GOLD_MINUTES := 20.0 ## Chest also gives this many minutes of current-stage gold.
const PAY_DAYS_BACK := 1 ## Logging today or yesterday pays; older days are journal-only.

## Suggestions: look back this many days; show tasks scoring at least SUGGEST_MIN.
const LOOKBACK_DAYS := 56
const SUGGEST_MIN := 0.3
const NEW_TASK_GRACE_DAYS := 7 ## Brand-new tasks are suggested for a week while history builds up.

## Time of day: a task's usual time is the middle one of the last times it was checked off.
const TIME_SAMPLES := 14 ## Of its latest checks, within LOOKBACK_DAYS...
const TIME_MIN_SAMPLES := 3 ## ...and with fewer than this it has no usual time yet.
const TIME_SPREAD := 150 ## Minutes: checks typically further than this from the middle one mean "any time".
const DUE_WINDOW := 90 ## Minutes either side of its usual time that a task counts as due now.
const DAY_MINUTES := 1440

## id -> {"name", "category", "tier", "pinned", "hidden", "archived", "created"}
var tasks := {}
## day key -> Array of task ids done that day (in the order logged).
var logs := {}
## day key -> Array of task ids that already paid out that day (once per task per day).
var paid := {}
## day key -> true once that day's chest was claimed.
var chests := {}
## day key -> {task id: minutes since midnight when it was checked off}. Only checks made on the day itself:
## one filled in later says nothing about when it was done.
var times := {}
## day key -> that evening's Fireside: {question id: answer 1 to 5, "note": text}.
var firesides := {}
var next_id := 1
## Top-level keys a newer build saved that this one doesn't know, written back unchanged (see PlayerState.unknown).
var unknown := {}
var save_version := VERSION
## Task id -> {"tier" or "category": [saved, used instead]}: what a newer build saved that this one doesn't have. Written back
## unless it was changed since (see PlayerState.over_limit).
var over_limit := {}
var damaged := false ## Whether loading had to drop or repair something (not saved).
var mended := false ## Whether all of that came from the backup (not saved).


# --- Task library ------------------------------------------------------------

func add_task(name: String, category: String, tier: int, today: String) -> String:
	var id := "t%d" % next_id
	next_id += 1
	tasks[id] = {
		"name": name.strip_edges(), "category": category, "tier": clampi(tier, 0, TIERS.size() - 1),
		"pinned": false, "hidden": false, "archived": false, "created": today,
	}
	return id


## Finds a non-archived task by name, ignoring case and extra spaces. "" if none.
func find_by_name(name: String) -> String:
	var wanted := name.strip_edges().to_lower()
	for id in tasks:
		if not tasks[id]["archived"] and tasks[id]["name"].to_lower() == wanted:
			return id
	return ""


## Keywords used to guess a new task's category from its name (first match wins).
const CATEGORY_HINTS := {
	"care": ["dog", "cat", "pet", "kid", "baby", "mom", "dad", "family", "friend", "call", "visit", "feed", "fed", "walk the", "walked the"],
	"chores": ["dish", "laundry", "clean", "vacuum", "trash", "garbage", "cook", "groceries", "grocery", "mow", "errand", "bill", "tidy", "sweep", "mop"],
	"health": ["shower", "gym", "workout", "worked out", "exercise", "run", "ran ", "walk", "yoga", "stretch", "sleep", "water", "vitamin", "med", "teeth", "floss"],
	"work": ["work", "job", "meeting", "email", "study", "class", "homework", "project", "code", "shift"],
}


## Best guess at a category for a new task name ("personal" if nothing matches). Hints match from the start
## of a word: "medication" isn't about a cat.
static func guess_category(name: String) -> String:
	var n := " " + name.to_lower() + " "
	for cat in ["care", "chores", "health", "work"]:
		for hint in CATEGORY_HINTS[cat]:
			if n.contains(" " + hint):
				return cat
	return "personal"


## Archived tasks disappear from lists but stay in the journal history.
func active_ids() -> Array:
	var ids := tasks.keys().filter(func(id): return not tasks[id]["archived"])
	ids.sort_custom(func(a, b): return tasks[a]["name"].naturalnocasecmp_to(tasks[b]["name"]) < 0)
	return ids


func task_name(id: String) -> String:
	return tasks[id]["name"] if tasks.has(id) else "(deleted task)"


# --- Logging -----------------------------------------------------------------

func is_done(id: String, day: String) -> bool:
	return logs.has(day) and id in logs[day]


func done_on(day: String) -> Array:
	return logs.get(day, []).duplicate()


func count_on(day: String) -> int:
	return logs.get(day, []).size()


## Marks a task done (or not) on a day. Returns the currencies earned, which is
## empty when unchecking, re-checking (each task pays once per day), or for days
## older than PAY_DAYS_BACK. `minute` is the time of day now (DayKey.minute_now), learned from
## when the task is checked off for today; -1 leaves it out.
func set_done(id: String, day: String, done: bool, today: String, minute := -1) -> Dictionary:
	if not tasks.has(id) or done == is_done(id, day):
		return {}
	if not done:
		logs[day].erase(id)
		if logs[day].is_empty():
			logs.erase(day)
		if times.has(day):
			times[day].erase(id)
			if times[day].is_empty():
				times.erase(day)
		return {}
	if not logs.has(day):
		logs[day] = []
	logs[day].append(id)
	if day == today and minute >= 0:
		times.get_or_add(day, {})[id] = minute
	if not pays_on(day, today) or id in paid.get(day, []):
		return {}
	if not paid.has(day):
		paid[day] = []
	paid[day].append(id)
	return reward_for(id, day)


static func pays_on(day: String, today: String) -> bool:
	return day <= today and day >= DayKey.shift(today, -PAY_DAYS_BACK)


## Currencies one task is worth on `day`, including its streak bonus.
func reward_for(id: String, day: String) -> Dictionary:
	var t: Dictionary = tasks[id]
	var currency: String = CATEGORIES[t["category"]][1]
	var base: float = BASE_REWARD[currency] * TIER_MULT[t["tier"]]
	var bonus := minf(STREAK_BONUS_PER_DAY * maxi(streak(id, day) - 1, 0), STREAK_BONUS_CAP)
	return {currency: int(round(base * (1.0 + bonus)))}


## Days in a row the task was done, ending on `day` (or the day before, if not done yet on `day`).
func streak(id: String, day: String) -> int:
	var d := day if is_done(id, day) else DayKey.shift(day, -1)
	var n := 0
	while is_done(id, d):
		n += 1
		d = DayKey.shift(d, -1)
	return n


## Days in a row with at least one task logged, ending on `day` (or the day before, if nothing is logged yet on `day`).
func day_streak(day: String) -> int:
	var d := day if count_on(day) > 0 else DayKey.shift(day, -1)
	var n := 0
	while count_on(d) > 0:
		n += 1
		d = DayKey.shift(d, -1)
	return n


# --- Lifetime stats (outfits) --------------------------------------------------

## Longest run of consecutive days with at least one task logged.
func best_day_streak() -> int:
	var days := logs.keys().filter(func(d): return not logs[d].is_empty())
	days.sort()
	var best := 0
	var run := 0
	var prev := ""
	for d in days:
		run = run + 1 if prev != "" and DayKey.shift(prev, 1) == d else 1
		best = maxi(best, run)
		prev = d
	return best


## Task logs that paid out, all time (old days filled in later don't count).
func total_paid() -> int:
	var n := 0
	for d in paid:
		n += paid[d].size()
	return n


## Every task ever checked off, counting each task once per day.
func total_logged() -> int:
	var n := 0
	for d in logs:
		n += logs[d].size()
	return n


# --- Daily chest -------------------------------------------------------------

func can_claim_chest(today: String) -> bool:
	return count_on(today) >= DAILY_GOAL and not chests.has(today)


func claim_chest(today: String) -> bool:
	if not can_claim_chest(today):
		return false
	chests[today] = true
	return true


# --- Fireside ----------------------------------------------------------------

## Keeps an evening's answers and note. Once a day: returns false if that day already has them.
func add_fireside(day: String, answers: Dictionary, note: String) -> bool:
	if firesides.has(day):
		return false
	var entry := answers.duplicate()
	entry["note"] = note.strip_edges().left(Fireside.NOTE_MAX)
	firesides[day] = entry
	return true


# --- Suggestions -------------------------------------------------------------

## How likely the task is today, 0..1: a mix of "done on this weekday" and
## "done on any day", over the last LOOKBACK_DAYS, with recent weeks counting more.
func score(id: String, today: String) -> float:
	# Only look at days since the task existed, so new tasks aren't punished for empty history.
	var window := mini(_days_between(tasks[id]["created"], today), LOOKBACK_DAYS)
	var wd := DayKey.weekday(today)
	var same := [0.0, 0.0] # [weighted hits, weighted days] on the same weekday
	var all := [0.0, 0.0] # ...on any day
	for back in range(1, window + 1):
		var d := DayKey.shift(today, -back)
		var weight := 1.0 - 0.6 * float(back) / LOOKBACK_DAYS # recent days weigh more
		var hit := weight if is_done(id, d) else 0.0
		all[0] += hit
		all[1] += weight
		if DayKey.weekday(d) == wd:
			same[0] += hit
			same[1] += weight
	if all[1] <= 0.0:
		return 0.0
	var any_rate: float = all[0] / all[1]
	if same[1] <= 0.0:
		return any_rate
	return 0.6 * same[0] / same[1] + 0.4 * any_rate


## When the task is usually checked off, in minutes since midnight, or -1 while that isn't known: too
## few checks yet, or no settled time.
func usual_minute(id: String, today: String) -> int:
	var found := []
	for back in range(1, LOOKBACK_DAYS + 1):
		var d := DayKey.shift(today, -back)
		var at = times.get(d, {}).get(id)
		if (at is int or at is float) and is_done(id, d):
			found.append(int(at))
			if found.size() == TIME_SAMPLES:
				break
	if found.size() < TIME_MIN_SAMPLES:
		return -1
	# The middle one round the clock: the check with the least total distance to the others, so times on both
	# sides of midnight count as close.
	var best := -1
	var best_total := INF
	for at in found:
		var total := 0.0
		for other in found:
			total += absi(minutes_apart(at, other))
		if total < best_total:
			best_total = total
			best = at
	var spread := found.map(func(at): return absi(minutes_apart(best, at)))
	spread.sort()
	return best if spread[spread.size() / 2] <= TIME_SPREAD else -1


## Minutes from `a` to `b` the short way round the clock: negative when `b` is earlier.
static func minutes_apart(a: int, b: int) -> int:
	return posmod(b - a + DAY_MINUTES / 2, DAY_MINUTES) - DAY_MINUTES / 2


## Where a task stands at `minute`: [group, order within it], both smallest first. Due now comes first, then
## missed ones (latest first), tasks with no usual time, and those for later (soonest first).
func _time_place(id: String, today: String, minute: int) -> Array:
	var usual := usual_minute(id, today) if minute >= 0 else -1
	if usual < 0:
		return [2, 0]
	if absi(usual - minute) <= DUE_WINDOW:
		return [0, 0]
	return [1, minute - usual] if usual < minute else [3, usual - minute]


## The Ledger's list: pinned tasks, likely tasks, brand-new tasks, and anything already
## done today. Pinned first, then by time of day at `minute` (see _time_place; -1 leaves the time out), then
## most likely first. Hidden and archived tasks are left out unless done.
func suggestions(today: String, minute := -1) -> Array:
	var scored := []
	for id in active_ids():
		var t: Dictionary = tasks[id]
		var s := score(id, today)
		var is_new := _days_between(t["created"], today) < NEW_TASK_GRACE_DAYS
		if is_done(id, today) or (not t["hidden"] and (t["pinned"] or s >= SUGGEST_MIN or is_new)):
			scored.append([id, [0 if t["pinned"] else 1] + _time_place(id, today, minute) + [-s]])
	scored.sort_custom(func(a, b): return a[1] < b[1])
	return scored.map(func(e): return e[0])


static func _days_between(from_day: String, to_day: String) -> int:
	var a := Time.get_unix_time_from_datetime_string(from_day + "T12:00:00")
	var b := Time.get_unix_time_from_datetime_string(to_day + "T12:00:00")
	return roundi((b - a) / 86400.0)


# --- Saving ------------------------------------------------------------------

func to_dict() -> Dictionary:
	var d := {"version": maxi(VERSION, save_version), "tasks": tasks, "logs": logs, "paid": paid,
		"chests": chests, "times": times, "firesides": firesides, "next_id": next_id}
	if not over_limit.is_empty():
		d["tasks"] = tasks.duplicate(true) # the kept values must not leak into the live tasks
		for id in over_limit:
			for key in over_limit[id]:
				if d["tasks"].has(id) and d["tasks"][id][key] == over_limit[id][key][1]:
					d["tasks"][id][key] = over_limit[id][key][0]
	for key in unknown:
		if not d.has(key):
			d[key] = unknown[key]
	return d


const BLANK_TASK := {"name": "(unnamed task)", "category": "personal", "tier": 0,
	"pinned": false, "hidden": false, "archived": false, "created": "2000-01-01"}


## Never fails: a damaged task or day comes from `backup` (an older journal), or is repaired or left out if that hasn't got it,
## and the rest is kept (see `damaged`).
static func from_dict(saved: Dictionary, backup := {}) -> Journal:
	var j := Journal.new()
	var d := _without_damage(saved)
	j.damaged = d != saved
	if j.damaged and not backup.is_empty():
		var whole := SaveFile.mend(saved, d, backup)
		d = _without_damage(whole)
		j.mended = d == whole
	j.tasks = d.get("tasks", {})
	for id in j.tasks:
		var task: Dictionary = j.tasks[id]
		if not task.has_all(BLANK_TASK.keys()):
			task.merge(BLANK_TASK)
			j.damaged = true
			j.mended = false
		var tier := int(task["tier"]) # JSON numbers load as floats
		task["tier"] = clampi(tier, 0, TIERS.size() - 1)
		if tier >= TIERS.size():
			j.over_limit.get_or_add(id, {})["tier"] = [tier, task["tier"]]
		if not CATEGORIES.has(task["category"]):
			j.over_limit.get_or_add(id, {})["category"] = [task["category"], BLANK_TASK["category"]]
			task["category"] = BLANK_TASK["category"]
	j.logs = d.get("logs", {})
	j.paid = d.get("paid", {})
	j.chests = d.get("chests", {})
	j.times = d.get("times", {})
	j.firesides = d.get("firesides", {})
	j.next_id = int(d.get("next_id", 1))
	for id in j.tasks: # never hand out an id that's taken
		j.next_id = maxi(j.next_id, str(id).trim_prefix("t").to_int() + 1)
	j.save_version = maxi(int(d.get("version", VERSION)), VERSION)
	var known := j.to_dict()
	for key in d:
		if not known.has(key):
			j.unknown[key] = d[key]
	return j


## `saved` without its values of the wrong type, including whole tasks and days.
static func _without_damage(saved: Dictionary) -> Dictionary:
	var out := SaveFile.without_damage(saved, Journal.new().to_dict())
	for id in out.get("tasks", {}).keys():
		if out["tasks"][id] is Dictionary:
			out["tasks"][id] = SaveFile.without_damage(out["tasks"][id], BLANK_TASK)
		else:
			out["tasks"].erase(id)
	var days := {"logs": TYPE_ARRAY, "paid": TYPE_ARRAY, "times": TYPE_DICTIONARY, "firesides": TYPE_DICTIONARY}
	for part in days:
		for day in out.get(part, {}).keys():
			if typeof(out[part][day]) != days[part]:
				out[part].erase(day)
	return out


## For a journal restored from a backup: takes over what `before`, the one it replaces, was paid on the days that still
## pay, so nothing pays twice.
func keep_paid(before: Journal, today: String) -> void:
	for back in PAY_DAYS_BACK + 1:
		var day := DayKey.shift(today, -back)
		for id in before.paid.get(day, []):
			if not id in paid.get_or_add(day, []):
				paid[day].append(id)
		if before.chests.has(day):
			chests[day] = before.chests[day]
		if before.firesides.has(day) and not firesides.has(day):
			firesides[day] = before.firesides[day]
	next_id = maxi(next_id, before.next_id) # a new task must not take over an id that was paid

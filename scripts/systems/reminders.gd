class_name Reminders
extends RefCounted
## Which phone notifications to schedule, and when. Pure rules: Notifier sends
## the plan to Android, and the tests check it on desktop.
##
## Two reminders, both on by default and switchable in Settings:
## - Evening reminder at REMIND_HOUR (default 8 PM) for the next DAYS_AHEAD days,
##   so it keeps coming even if the app isn't opened. Today's says how far you
##   are from the daily chest or which streak is at risk, and that Last Light is
##   waiting while it's still to do; it's skipped once the chest is earned.
## - Loot full: when offline earnings hit their cap, come back and collect. Not when they
##   were already waiting at the cap as the player left.
##
## The plan is rebuilt every time the app goes to the background.

const DAYS_AHEAD := 7
const EVENING_ID := 100 ## Evening reminders use ids 100..106 (today, tomorrow, ...).
const LOOT_ID := 200
const MIN_LEAD := 60 ## Don't schedule anything less than a minute away.
const HOURS := [17, 18, 19, 20, 21, 22, 23] ## Choices in Settings.

const LATER_DAYS := [
	"What did you get done today? Check it off before bed.",
	"Log today's tasks: five of them open the daily chest.",
	"Your knight fights on what you log. How did today go?",
	"Fed the dogs? Went to work? Two taps to log it.",
	"Every task you log keeps your streaks alive.",
	"A quick check-in: what did you get done today?",
	"The daily chest is waiting for today's five tasks.",
]


## The notifications to schedule: [{"id", "title", "body", "at"}] with `at` in
## Unix seconds. `now_local` is Time.get_datetime_dict_from_system() (local time).
static func plan(state: PlayerState, journal: Journal, now_unix: int, now_local: Dictionary,
		today: String) -> Array:
	var out := []
	var s := state.settings
	if s.get("remind_evening", true):
		var hour := int(s.get("remind_hour", 20))
		var since_midnight: int = now_local["hour"] * 3600 + now_local["minute"] * 60 + now_local["second"]
		var tonight := now_unix - since_midnight + hour * 3600
		for k in DAYS_AHEAD:
			var at := tonight + k * 86400
			if at - now_unix < MIN_LEAD:
				continue
			var body := LATER_DAYS[(_day_number(today) + k) % LATER_DAYS.size()] as String
			if k == 0:
				body = tonight_text(journal, today)
				if body == "":
					continue
				if not journal.firesides.has(today): # it opens before the earliest of HOURS, or with it
					body += " Last Light is waiting, too."
			out.append({"id": EVENING_ID + k, "title": "Knightly Tasks", "body": body, "at": at})
	if s.get("remind_loot", true):
		var room := int(Offline.room(state))
		if room >= MIN_LEAD:
			out.append({"id": LOOT_ID, "title": "Your pack is full",
				"body": "%d hours of loot are waiting. Come back to collect it." % roundi(Promotion.offline_hours(state.rank)),
				"at": now_unix + room})
	return out


## Today's evening message, or "" if today's chest is already earned.
static func tonight_text(journal: Journal, today: String) -> String:
	var done := journal.count_on(today)
	if done >= Journal.DAILY_GOAL:
		return ""
	var at_risk := _streak_at_risk(journal, today)
	if at_risk != "":
		return at_risk
	if done == 0:
		return "Nothing logged today yet. What did you get done?"
	var left := Journal.DAILY_GOAL - done
	return "%d of %d tasks logged. %d more open%s the daily chest." % [done, Journal.DAILY_GOAL, left,
		"s" if left == 1 else ""]


## "Keep your 12-day streak going: Walked the dogs." for the longest streak that
## ends yesterday (3 days or more), or "".
static func _streak_at_risk(journal: Journal, today: String) -> String:
	var yesterday := DayKey.shift(today, -1)
	var best := ""
	var best_n := 2
	for id in journal.tasks:
		if journal.is_done(id, today) or not journal.is_done(id, yesterday):
			continue
		var n := journal.streak(id, yesterday)
		if n > best_n:
			best_n = n
			best = journal.tasks[id]["name"]
	return "Keep your %d-day streak going: %s." % [best_n, best] if best != "" else ""


static func _day_number(day: String) -> int:
	return int(day.replace("-", ""))


## Every id a plan can use, so Notifier can cancel stale ones.
static func all_ids() -> Array:
	var ids := []
	for k in DAYS_AHEAD:
		ids.append(EVENING_ID + k)
	ids.append(LOOT_ID)
	return ids

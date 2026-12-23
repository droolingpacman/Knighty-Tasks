class_name Fireside
extends RefCounted
## Last Light, first called the Fireside (code and saves keep that name): a short look back at the day, once a day from OPENS until midnight. One tap answers each
## question and a note is optional; it pays a little of every task currency and leaves the knight rested,
## with more Gold and EXP for two hours. The answers are kept with the journal (Journal.firesides), the rest
## with the game save (PlayerState.rested_until).

const OPENS := 17 ## The hour it opens (5 PM). It closes at midnight, with the day (but see MORNING).
const MORNING := 5 ## The hour until which one begun before midnight and put off can still be finished.
const REST_SECONDS := 2 * 3600
const REST_BONUS := 0.1 ## +10% Gold and EXP while rested.
const NOTE_MAX := 2000 ## Letters kept of a note.

## [id, the question, its five answers]. An answer is saved as 1 to 5 in this order, the best last, so
## never reorder them; add a new question under a new id.
const QUESTIONS := [
	["mood", "Mood", ["Rough", "Low", "Okay", "Good", "Great"]],
	["energy", "Energy", ["Drained", "Low", "Steady", "Good", "Full"]],
	["sleep", "Sleep last night", ["Awful", "Poor", "Fair", "Good", "Deep"]],
	["stress", "Stress", ["Too much", "High", "Some", "Little", "Calm"]],
	["productive", "Got things done", ["Barely", "A little", "Some", "Plenty", "Loads"]],
	["connection", "Time with others", ["Lonely", "Distant", "Okay", "Close", "Loved"]],
]


static var draft := {} ## {"day", "answers", "note"} of a talk put off (FiresideTalk), until the game closes.


## The day whose Last Light can be held now, or "": today's in the evening, and until MORNING yesterday's if it was begun.
static func evening(journal: Journal, today: String, hour: int) -> String:
	var day := today
	if hour < OPENS:
		day = DayKey.shift(today, -1)
		if hour >= MORNING or draft.get("day") != day or draft["answers"].is_empty():
			return ""
	return "" if journal.firesides.has(day) else day


static func is_open(journal: Journal, today: String, hour: int) -> bool:
	return evening(journal, today, hour) != ""


static func is_complete(answers: Dictionary) -> bool:
	return QUESTIONS.all(func(q): return answers.has(q[0]))


## A saved answer in words, or "" when that question wasn't answered (or a newer build added the answer).
static func answer_text(entry: Dictionary, id: String) -> String:
	for q in QUESTIONS:
		var value = entry.get(id)
		if q[0] == id and (value is int or value is float) and int(value) >= 1 and int(value) <= q[2].size():
			return q[2][int(value) - 1]
	return ""


## What it pays: half a Small task's worth of every task currency. A whole one every evening brought the ranks
## about a tenth sooner in the year sim.
static func reward() -> Dictionary:
	var out := {}
	for currency in Journal.BASE_REWARD:
		out[currency] = Journal.BASE_REWARD[currency] / 2
	return out


# --- The rest ------------------------------------------------------------------

static func rest(state: PlayerState, now: float) -> void:
	state.rested_until = int(now) + REST_SECONDS


## Cuts a rest that ends further off than a whole one: the phone's clock was ahead when it began, and has been
## set back. Left alone it would last until the clock caught up.
static func settle(state: PlayerState, now: float) -> void:
	state.rested_until = mini(state.rested_until, int(now) + REST_SECONDS)


## Seconds of rest left. Never more than a whole one, should the phone's clock be set back.
static func rest_left(state: PlayerState, now: float) -> float:
	return clampf(state.rested_until - now, 0.0, REST_SECONDS)


## How many seconds of a stretch of `seconds` starting at `from` the knight was rested for.
static func rested_during(state: PlayerState, from: float, seconds: float) -> float:
	return minf(rest_left(state, from), seconds)


## What Gold and EXP are multiplied by at `now`.
static func bonus(state: PlayerState, now: float) -> float:
	return 1.0 + REST_BONUS if rest_left(state, now) > 0.0 else 1.0


## "1h 59m", or "12m" in the last hour.
static func time_text(seconds: float) -> String:
	var minutes := ceili(seconds / 60.0)
	return "%dh %02dm" % [minutes / 60, minutes % 60] if minutes >= 60 else "%dm" % minutes

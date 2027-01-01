class_name Alistair
extends RefCounted
## The owl who asks about the day at the camp, Last Light (Fireside): when it comes by, what it says and what it remembers of
## having said (PlayerState.alistair). The lines are AlistairLines', the talk on screen FiresideTalk's. Who it is: docs/ALISTAIR.md.

const BOOK := "past_pages" ## Past pages, while it's in PlayerState.hidden: the book it found by its tree...
const BOOK_EVENINGS := 3 ## ...and brings to the camp after this many Last Lights...
const BOOK_DAYS := 7 ## ...or once this many days have gone by since the first.
const RECENT_MAX := 450 ## Lines it keeps track of having said.
const EVENING_MARKS := [7, 14, 30, 50, 100, 150, 200, 300, 365, 500, 730, 1000]
const REMARKS := 0.55 ## How often its hello is about the evening at hand, when there's something to remark on.
const LATE := 22 ## The hour from which it says how late it is.
const CHAT_WORN := 0.25 ## How often its small talk is about what it has on, on the days it's dressed up, until it has said it all.
const CHAT := ["chat", "chat_vesper", "chat_knight", "chat_rest"]
const HAPPY := ["rank", "land", "streak", "total", "evenings", "goal", "christmas", "bye_high"] ## Said with fluffed feathers, as are glad replies.
const CURIOUS := ["ask_", "note"] ## Topics said with its head tilted.
const MORNING := [5, 11] ## Between these hours, the first sack of the day is the night's, brought before it goes to bed...
const A_NIGHT := 3 * 3600.0 ## ...if there's this many seconds' worth.
const WORTH_A_LINE := 1800.0 ## A sack with less than this many seconds' worth only gets a word:
const HERE := ["Here!", "This is yours!", "Found it!", "For you!", "I've got it!", "Hoo!"]
## What it calls out over the battle as it joins the knight.
const CALLS := ["Hoo?", "Hello!", "Hoo hoo.", "It's me!", "Evening!", "Wait for me!"]


## What it remembers, as a new game has it. Every key is always there.
static func new_memory() -> Dictionary:
	return {
		"met": false,
		"brought": "", # day key of the last morning it brought a night's loot
		"perched": "", # day key of the last evening it flew down to the camp
		"recent": [], # hashes of the lines it said, oldest first
		"marks": {"rank": 0, "land": 0, "streak": 0, "total": 0, "evenings": 0}, # the highest it has spoken of
	}


## Reads its memory from a save, dropping what's missing or broken.
static func load_memory(saved: Variant) -> Dictionary:
	var m := new_memory()
	if not saved is Dictionary:
		return m
	m["met"] = saved.get("met") is bool and saved["met"]
	for key in ["brought", "perched"]:
		var day = saved.get(key)
		m[key] = day if day is String and DayKey.is_valid(day) else ""
	if saved.get("recent") is Array:
		for h in saved["recent"].slice(-RECENT_MAX):
			if h is float or h is int:
				m["recent"].append(int(h))
	if saved.get("marks") is Dictionary:
		for key in m["marks"]:
			m["marks"][key] = Vesper._count(saved["marks"].get(key), 0)
	return m


## Whether it's at the camp: from the hour Last Light opens until midnight.
static func is_about(hour: int) -> bool:
	return hour >= Fireside.OPENS


## Whether it already flew down to the camp this evening. One evening lasts until the next one opens, so past midnight it's still the last day's.
static func has_perched(state: PlayerState, at: Dictionary) -> bool:
	return state.alistair["perched"] == _evening(at)


static func perch(state: PlayerState, at: Dictionary) -> void:
	state.alistair["perched"] = _evening(at)


static func _evening(at: Dictionary) -> String:
	return at["day"] if is_about(at["hour"]) else DayKey.shift(at["day"], -1)


# --- The book -----------------------------------------------------------------------

static var book_again := false ## Cheats: it brings the book the next time at the camp, whatever the save says. Until the game closes.


## Whether the player has Past pages. Days from before this game began (its save was lost, or a Ledger was restored) are never out of sight.
static func has_book(state: PlayerState, journal: Journal) -> bool:
	return not BOOK in state.hidden or journal.logs.keys().any(func(day): return day < state.began)


## Whether it has the book with it. Then it comes to the camp at any hour: some never play in the evening.
static func brings_book(state: PlayerState, journal: Journal, day: String) -> bool:
	if book_again:
		return true
	if has_book(state, journal):
		return false
	if state.began > day: # the phone's clock was ahead on the first day
		state.began = day
	return journal.firesides.size() >= BOOK_EVENINGS or day >= DayKey.shift(state.began, BOOK_DAYS)


## It gives the book away: {"text", "topic", "anim"} of each thing it says, its name first if they haven't met.
static func give_book(state: PlayerState, journal: Journal, at: Dictionary, rng: RandomNumberGenerator) -> Array:
	book_again = false
	state.hidden.erase(BOOK)
	var out := [] if state.alistair["met"] else [hello(state, journal, at, false, rng)]
	return out + [_say(state, "book", {}, rng), _say(state, "book_days", {}, rng)]


## "low", "mid" or "high": how it takes an answer, 1 to 5.
static func mood_of(answer: int) -> String:
	return "low" if answer <= 2 else ("mid" if answer == 3 else "high")


# --- What it says -----------------------------------------------------------------
# Each returns {"text", "topic", "anim"} and remembers it. `at` is Vesper.now().

## As the talk begins. `cat`: one is by the fire.
static func hello(state: PlayerState, journal: Journal, at: Dictionary, cat: bool, rng: RandomNumberGenerator) -> Dictionary:
	var m := state.alistair
	var reached := _reached(state, journal, at["day"])
	if not m["met"]: # what came before they met is no news
		m["met"] = true
		for kind in reached:
			m["marks"][kind] = maxi(m["marks"][kind], reached[kind]["mark"])
		return _say(state, "first", {}, rng)
	for kind in reached:
		if reached[kind]["mark"] > m["marks"][kind]:
			m["marks"][kind] = reached[kind]["mark"]
			return _say(state, kind, reached[kind]["words"], rng)
	if Talk.holiday(at["day"]) != "":
		return _say(state, Talk.holiday(at["day"]), {}, rng)
	var here := remarks(state, journal, at, cat)
	if not here.is_empty() and rng.randf() < REMARKS:
		return _say(state, here[rng.randi() % here.size()], {"n": journal.count_on(at["day"])}, rng)
	return _say(state, "hello", {}, rng)


## The talk was put off and goes on.
static func resume(state: PlayerState, rng: RandomNumberGenerator) -> Dictionary:
	return _say(state, "resume", {}, rng)


static func ask(state: PlayerState, question: String, rng: RandomNumberGenerator) -> Dictionary:
	return _say(state, "ask_" + question, {}, rng)


static func reply(state: PlayerState, question: String, answer: int, rng: RandomNumberGenerator) -> Dictionary:
	return _say(state, "%s_%s" % [question, mood_of(answer)], {}, rng)


static func ask_note(state: PlayerState, rng: RandomNumberGenerator) -> Dictionary:
	return _say(state, "note", {}, rng)


static func later(state: PlayerState, rng: RandomNumberGenerator) -> Dictionary:
	return _say(state, "later", {}, rng)


## Once all is answered: gently after a rough day, gladly after a good one that wasn't hard in other ways.
static func goodnight(state: PlayerState, answers: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var moods := answers.values().map(func(a): return mood_of(int(a)))
	var low := moods.count("low")
	var mood := mood_of(int(answers.get("mood", 3)))
	if mood == "low" or low >= 4:
		return _say(state, "bye_low", {}, rng)
	return _say(state, "bye_high" if mood == "high" and low <= 1 else "bye", {}, rng)


## As it lets go of the sack it brought (Offline): {"text", "line"}, with "line" for one of its lines and not for a word called out.
## A sack worth a few minutes only gets a word, as does one brought into a low sky (not `roomy`), where a line would cover it.
## With someone it hasn't met yet it's too shy to say anything.
static func hand_over(state: PlayerState, at: Dictionary, roomy: bool, rng: RandomNumberGenerator) -> Dictionary:
	if not state.alistair["met"]:
		return {"text": "", "line": false}
	if not roomy or state.spoils["seconds"] < WORTH_A_LINE:
		return {"text": HERE[rng.randi() % HERE.size()], "line": false}
	var topic := "brought_day" # when it would be asleep
	if at["hour"] >= Fireside.OPENS:
		topic = "brought_evening"
	elif at["hour"] < MORNING[0]:
		topic = "brought_night"
	elif at["hour"] < MORNING[1] and state.alistair["brought"] != at["day"] and state.spoils["seconds"] >= A_NIGHT:
		state.alistair["brought"] = at["day"]
		topic = "brought_morning"
	return {"text": _say(state, topic, {}, rng)["text"], "line": true}


## A tap once the evening's done.
static func chat(state: PlayerState, rng: RandomNumberGenerator) -> Dictionary:
	var worn := Wardrobe.topic(Wardrobe.ALISTAIR)
	if worn != "" and rng.randf() < CHAT_WORN and AlistairLines.LINES[worn].any(func(l): return not l.hash() in state.alistair["recent"]):
		return _say(state, worn, {}, rng)
	return _pick(state, CHAT + ["at_" + Biomes.for_stage(state.stage)["id"]], {}, rng)


## Topics about the evening at hand.
static func remarks(state: PlayerState, journal: Journal, at: Dictionary, cat: bool) -> Array:
	var out := []
	var weekday := DayKey.weekday(at["day"])
	var done := journal.count_on(at["day"])
	if done >= Journal.DAILY_GOAL:
		out.append("goal")
	elif done == 0:
		out.append("quiet_day")
	if weekday in [0, 6]:
		out.append("weekend")
	elif weekday in [1, 5]:
		out.append("monday" if weekday == 1 else "friday")
	var land: String = Biomes.for_stage(state.stage)["id"]
	if Camp.snows(at["day"], land):
		out.append("snow")
	if Wardrobe.topic(Wardrobe.ALISTAIR, at["day"]) != "":
		out.append(Wardrobe.topic(Wardrobe.ALISTAIR, at["day"]))
	if cat:
		out.append("cat")
	if at["hour"] >= LATE:
		out.append("late")
	elif Camp.time_of(at["hour"]) == "dusk":
		out.append("dusk")
	out.append("at_" + land)
	return out


## The highest mark reached of each kind of news, most important first: {"mark", "words"}.
static func _reached(state: PlayerState, journal: Journal, day: String) -> Dictionary:
	var streak := journal.day_streak(day)
	var total := journal.total_logged()
	var evenings := journal.firesides.size() + 1 # with this one
	return {
		"rank": {"mark": state.rank, "words": {"rank": Promotion.name_of(state.rank)}},
		"land": {"mark": Biomes.index_for_stage(state.best_stage), "words": {}},
		"evenings": {"mark": Talk.highest(EVENING_MARKS, evenings), "words": {"n": evenings}},
		"streak": {"mark": Talk.highest(Vesper.STREAK_MARKS, streak), "words": {"n": streak}},
		"total": {"mark": Talk.highest(Vesper.TOTAL_MARKS, total), "words": {"n": total}},
	}


static func _say(state: PlayerState, topic: String, words: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	return _pick(state, [topic], words, rng)


static func _pick(state: PlayerState, topics: Array, words: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var line := Talk.pick(AlistairLines.LINES, state.alistair["recent"], RECENT_MAX, topics, words, rng)
	return line.merged({"anim": anim_for(line["topic"])})


## How it moves as it says a line of a topic (Owl).
static func anim_for(topic: String) -> String:
	if topic in HAPPY or (topic.ends_with("_high") and topic != "bye_high"):
		return "happy"
	return "tilt" if CURIOUS.any(func(c): return topic.begins_with(c)) else "idle"

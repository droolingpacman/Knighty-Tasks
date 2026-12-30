class_name Talk
extends RefCounted
## What everyone who speaks to the player shares: picking a line that hasn't been said lately, filling in its words, and the
## dates worth a remark. Who says what is theirs: Vesper and VesperLines, Alistair and AlistairLines.

const NUMBERS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven",
	"twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
## Dates worth noticing, by month and day. Easter, Thanksgiving and Friday the 13th move: see holiday().
const HOLIDAYS := {"01-01": "new_year", "02-14": "valentine", "04-01": "april_fools", "06-21": "solstice_summer",
	"10-31": "halloween", "12-21": "solstice_winter", "12-24": "christmas_eve", "12-25": "christmas",
	"12-31": "new_year_eve"}
const HOLIDAY_NAMES := {"new_year": "New Year's Day", "valentine": "Valentine's Day", "april_fools": "April Fools' Day", "easter": "Easter",
	"solstice_summer": "Midsummer", "halloween": "Halloween", "thanksgiving": "Thanksgiving", "solstice_winter": "Midwinter",
	"christmas_eve": "Christmas Eve", "christmas": "Christmas", "new_year_eve": "New Year's Eve", "friday_13": "Friday the 13th"}


# --- Picking the words --------------------------------------------------------

## Picks a line from the topics of `lines`, fills in the words and remembers it in `recent` (hashes, oldest first, `most` at
## most): {"text", "topic"}. Lines not said lately come first; once all have been, one of those said longest ago. With `fits`
## only lines it says yes to are used; {} if there are none.
static func pick(lines: Dictionary, recent: Array, most: int, topics: Array, words: Dictionary, rng: RandomNumberGenerator,
		fits := Callable()) -> Dictionary:
	var options := []
	for topic in topics:
		for line in lines[topic]:
			var text := fill(line, words)
			if not fits.is_valid() or fits.call(text):
				options.append({"text": text, "topic": topic, "hash": line.hash(), "age": recent.find(line.hash())})
	if options.is_empty():
		return {}
	var fresh := options.filter(func(o): return o["age"] < 0)
	if fresh.is_empty():
		options.sort_custom(func(a, b): return a["age"] < b["age"])
		fresh = options.slice(0, maxi(1, options.size() / 3))
	var picked: Dictionary = fresh[rng.randi() % fresh.size()]
	recent.erase(picked["hash"])
	recent.append(picked["hash"])
	while recent.size() > most:
		recent.pop_front()
	return {"text": picked["text"], "topic": picked["topic"]}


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


## A number in words: a word up to twenty, digits past that.
static func number(n: int) -> String:
	return NUMBERS[n] if n >= 0 and n < NUMBERS.size() else str(n)


static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


static func highest(marks: Array, value: int) -> int:
	var best := 0
	for mark in marks:
		if value >= mark:
			best = mark
	return best


# --- Dates ----------------------------------------------------------------------

## The topic of a date worth noticing, or "".
static func holiday(day: String) -> String:
	var year := day.substr(0, 4).to_int()
	var date := day.substr(8, 2).to_int()
	if day == easter(year):
		return "easter"
	if HOLIDAYS.has(day.substr(5)):
		return HOLIDAYS[day.substr(5)]
	if day == thanksgiving(year):
		return "thanksgiving"
	if date == 13 and DayKey.weekday(day) == 5:
		return "friday_13"
	return ""


## What the calendar calls the event on a day, or "".
static func event_name(day: String) -> String:
	return HOLIDAY_NAMES.get(holiday(day), "")


## Thanksgiving's day key: the fourth Thursday of November.
static func thanksgiving(year: int) -> String:
	var first := "%04d-11-01" % year
	return DayKey.shift(first, posmod(4 - DayKey.weekday(first), 7) + 21)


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

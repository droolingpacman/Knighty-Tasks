class_name Wardrobe
extends RefCounted
## What Vesper and Alistair wear: which occasion it is, and the picture that goes with it. Everything that draws them asks here.
## An outfit is only its art: <their sheet>_<occasion>.png, laid out as the original is. Who has none for an occasion keeps to
## their everyday look. The knight's outfits are Outfits'.

const VESPER := "res://assets/sprites/shop/vesper%s.png" ## Her sheet (Shopkeeper)...
const VESPER_AT_DOOR := "res://assets/sprites/camp/vesper%s.png" ## ...and the tiny one behind her counter at the camp.
const ALISTAIR := "res://assets/sprites/owl/alistair%s.png" ## Its sheet (Owl).
const EVERYDAY := "everyday" ## For `preview`: no outfit at all.
## Occasions: id, name, first and last day. Days are month-day, or counted from the feast named in "of", which moves.
const OCCASIONS := [
	{"id": "new_year", "name": "New Year", "from": "12-31", "to": "01-02"},
	{"id": "valentine", "name": "Valentine's", "from": "02-10", "to": "02-14"},
	{"id": "easter", "name": "Easter", "of": "easter", "from": -3, "to": 1},
	{"id": "midsummer", "name": "Midsummer", "from": "06-18", "to": "06-24"},
	{"id": "halloween", "name": "Halloween", "from": "10-24", "to": "10-31"},
	{"id": "thanksgiving", "name": "Thanksgiving", "of": "thanksgiving", "from": -3, "to": 3},
	{"id": "christmas", "name": "Christmas", "from": "12-12", "to": "12-30"},
]

static var preview := "" ## An occasion's id, or EVERYDAY, to wear whatever the date (Cheats). Never saved.


## The occasion they dress for on a day, or "".
static func occasion(day: String) -> String:
	for o in OCCASIONS:
		if _is_during(o, day):
			return o["id"]
	return ""


## The look of a day in the calendar: its occasion, or a holiday nobody dresses for, or "".
static func theme(day: String) -> String:
	var id := occasion(day)
	return id if id != "" else Talk.holiday(day)


## What the calendar calls a day: its holiday, the occasion it's near, or "".
static func event_name(day: String) -> String:
	var holiday := Talk.holiday(day)
	if holiday != "":
		return Talk.HOLIDAY_NAMES[holiday]
	for o in OCCASIONS:
		if _is_during(o, day):
			return "Around " + o["name"]
	return ""


## The outfit worn on a day (today, if none is given) in the pictures at `art` (VESPER, ALISTAIR...), or "" for the everyday look.
static func worn(art: String, day := "") -> String:
	var id := preview if preview != "" else occasion(day if day != "" else Vesper.now()["day"])
	return id if id != "" and ResourceLoader.exists(art % ("_" + id)) else ""


static func sheet(art: String) -> Texture2D:
	var id := worn(art)
	return load(art % ("_" + id if id != "" else ""))


## The topic of the lines about what they have on, or "".
static func topic(art: String, day := "") -> String:
	var id := worn(art, day)
	return "wears_" + id if id != "" else ""


static func _is_during(o: Dictionary, day: String) -> bool:
	if o.has("of"):
		var year := day.substr(0, 4).to_int()
		var feast := Talk.easter(year) if o["of"] == "easter" else Talk.thanksgiving(year)
		return day >= DayKey.shift(feast, o["from"]) and day <= DayKey.shift(feast, o["to"])
	var date := day.substr(5)
	if o["from"] > o["to"]: # over the turn of the year
		return date >= o["from"] or date <= o["to"]
	return date >= o["from"] and date <= o["to"]

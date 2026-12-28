class_name Camp
extends RefCounted
## How the camp looks at a given day and hour, and in which land. CampScreen draws it; the art is from tools/art/camp.py.

const DAWN := 5 ## Hours: the first light...
const MORNING := 8 ## ...full day...
const DUSK := 17 ## ...the evening, with Last Light...
const NIGHT := 20 ## ...and night.
const WINTER := [12, 1, 2] ## Months with snow on the ground.
const SNOWY_LANDS := ["frostpass"] ## Lands with snow all year.
const INDOOR_LANDS := {"cathedral": "keep", "library": "mire"} ## Lands painted from the inside -> the land whose night sky the camp shows.
## Decorations: first and last day (month-day), and the piece put up.
const FESTIVE := [["10-24", "10-31", "pumpkin"], ["12-12", "12-31", "fir"]]


## "day", "dusk" (dawn looks the same) or "night".
static func time_of(hour: int) -> String:
	if hour >= MORNING and hour < DUSK:
		return "day"
	return "dusk" if hour >= DAWN and hour < NIGHT else "night"


static func snows(day: String, land: String) -> bool:
	return land in SNOWY_LANDS or day.substr(5, 2).to_int() in WINTER


## The holiday piece put up on a day, or "".
static func decoration(day: String) -> String:
	var date := day.substr(5)
	for f in FESTIVE:
		if date >= f[0] and date <= f[1]:
			return f[2]
	return ""


## The land's picture on the horizon, and the night sky over it.
static func far_layer(land: String, new_look := false) -> Texture2D:
	return load("res://assets/sprites/camp/far_%s.png" % land) if INDOOR_LANDS.has(land) else Biomes.layers(land, new_look)["far"]


static func night_sky(land: String, new_look := false) -> Texture2D:
	return Biomes.layers(INDOOR_LANDS.get(land, land), new_look)["sky"]

class_name HeroRig
extends RefCounted
## What the character's art says about itself: the slots he's stacked from, his animations, and where his hand is in
## every frame. It comes from the rig.json beside his sheets, so new slots, poses and animations are data and not code.
##
## rig.json (docs/KNIGHT.md, "The rig"):
##   frame, cols, rows   a sheet's cells: their size, and how many
##   anchor, face        his body's center column, and the square of the first cell the portrait shows
##   slots               bottom to top; "weapon" is the one in his hand
##   as_drawn            {a choice in his look: [the material it colors, the pick that leaves it in the colors it's drawn in]}
##   weapon              {cell, cols, rows} of a weapon's sheet
##   anims               name -> {cells, fps, loop, hit: the frame a blow lands on, stay: whether its last frame holds,
##                       move: pixels he's moved in each frame, arc: cells the slash shows instead, held: weapon cells,
##                       at: where the weapon's cell goes in each frame}
##                       "idle/two_hands" is the one for a stance; what a stance has none of is done as usual
##   stances             weapon rank -> his stance with it; without one he holds it in one hand
##   grips               weapon cell -> [x, y, angle], for the particles
##   stab_grips, sparks  the same by weapon rank for pointed weapons, and the points particles come off

const PATH := "res://assets/sprites/%s/rig.json"
const DEFAULT := "hero"
const EMPTY_HANDS := "empty_hands" ## His stance without a weapon.
const NEW := "player" ## The redrawn character, until he takes over (Cheats > New knight).

static var _loaded := {}

var name := ""
var frame := 64
var cols := 9
var rows := 3
var anchor := 28
var face := Rect2()
var slots := []
var as_drawn := {}
var weapon := {}
var anims := {}
var stances := {}
var grips := {}
var stab_grips := {}
var sparks := {}


static func named(rig_name: String) -> HeroRig:
	if not _loaded.has(rig_name):
		var rig := HeroRig.new()
		rig._read(rig_name, JSON.parse_string(FileAccess.get_file_as_string(PATH % rig_name)))
		_loaded[rig_name] = rig
	return _loaded[rig_name]


func _read(rig_name: String, d: Dictionary) -> void:
	name = rig_name
	frame = int(d["frame"])
	cols = int(d["cols"])
	rows = int(d["rows"])
	anchor = int(d["anchor"])
	face = Rect2(d["face"][0], d["face"][1], d["face"][2], d["face"][3])
	slots = d["slots"]
	as_drawn = d.get("as_drawn", {})
	weapon = d["weapon"]
	anims = d["anims"]
	stances = d.get("stances", {})
	grips = d["grips"]
	stab_grips = d["stab_grips"]
	sparks = d["sparks"]


## How far a weapon's cell reaches past his on every side, so long blades fit.
func margin() -> int:
	return (int(weapon["cell"]) - frame) / 2


func has(anim: String) -> bool:
	return anims.has(anim)


## The stance a weapon is held in, by its rank. "" for the usual one.
func stance(rank: int) -> String:
	return stances.get(str(rank), "")


## The animation he does it with in a stance: the stance's own, or the usual one.
func in_stance(anim: String, how: String) -> String:
	var own := "%s/%s" % [anim, how]
	return own if anims.has(own) else anim


func frames(anim: String) -> int:
	return anims[anim]["cells"].size()


func fps(anim: String) -> float:
	return anims[anim]["fps"]


func hit_frame(anim: String) -> int:
	return int(anims[anim].get("hit", 0))


## What one frame of an animation shows: the body's cell, the slash's, the weapon's, and how far he and the weapon have moved.
func shown(anim: String, index: int) -> Dictionary:
	var a: Dictionary = anims[anim]
	var cell := int(a["cells"][index])
	var at: Array = a["at"][index] if a.has("at") else [0, 0]
	return {
		"cell": cell,
		"arc": int(a["arc"][index]) if a.has("arc") else cell,
		"held": int(a["held"][index]) if a.has("held") else cell,
		"move": float(a["move"][index]) if a.has("move") else 0.0,
		"at": Vector2(at[0], at[1]),
	}


func sheet(part: String) -> String:
	return "res://assets/sprites/%s/%s.png" % [name, part]


func palette(part: String) -> String:
	return "res://assets/sprites/%s/%s.json" % [name, part]


func has_sheet(slot: String, piece: String) -> bool:
	return ResourceLoader.exists(sheet("%s/%s" % [slot, piece]))

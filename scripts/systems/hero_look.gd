class_name HeroLook
extends RefCounted
## Appearance options for the hero, and how they become a color palette.
##
## The hero's sprites are "indexed": each pixel stores a palette slot number
## instead of a color (see tools/art/hero.py and assets/sprites/hero/palette.json).
## A shader looks up the real color, so recoloring is just building a new palette.

const PALETTE_JSON := "res://assets/sprites/hero/palette.json"
const PALETTE_SIZE := 64

const HAIR_STYLES := ["Spiky", "Swept", "Long tied", "Hooded"]

## name, [base, highlight]
const HAIR_COLORS := [
	["Ink", "#262a3a", "#4a5372"],
	["Ash white", "#a9a7a2", "#dedbd2"],
	["Crimson", "#6e1a22", "#a8343c"],
	["Raven blue", "#1e2c4a", "#3c5a8a"],
	["Copper", "#7a3e1e", "#b8683a"],
	["Silver", "#7c8696", "#c3ccd8"],
]
## name, [base, shadow]
const SKIN_TONES := [
	["Pale", "#f0cdb4", "#c99a80"],
	["Light", "#e3bb9c", "#b78468"],
	["Tan", "#c99268", "#9a6646"],
	["Brown", "#9a6340", "#6e4228"],
	["Deep", "#6a4028", "#45281a"],
]
const EYE_COLORS := [
	["Steel", "#6a8ab0"], ["Amber", "#e0a030"], ["Cyan", "#4fd1e0"],
	["Crimson", "#e03a3a"], ["Violet", "#a070e0"],
]
## name, [base, highlight, shadow]
const COATS := [
	["Black", "#1c1d24", "#2f3240", "#141519"],
	["Ash grey", "#4a4c52", "#6a6d75", "#35373c"],
	["Midnight blue", "#1a2140", "#2c3866", "#121730"],
	["Blood red", "#4a1418", "#6e2228", "#330d10"],
	["Forest", "#1e3020", "#304a32", "#142216"],
	["Bone white", "#b8b2a4", "#d8d2c4", "#8e887c"],
]
## name, [base, shadow]. The coat's inner lining follows the scarf color.
const SCARVES := [
	["Crimson", "#9a1e1e", "#5e1010"],
	["Ash", "#5a5a60", "#3a3a40"],
	["Royal blue", "#2a4ab0", "#1a2e70"],
	["Gold", "#c9a24a", "#8a6a2a"],
	["None", "", ""],
]

## Weapon look per gear grade: [blade core, blade glow, glint]. Grade -1 = no weapon equipped.
const BLADE_BY_GRADE := [
	["#8a7a6a", "#6a5a4a", "#b0a090"], # Rusted
	["#a3adba", "#c8d0da", "#ffffff"], # Iron: polished
	["#b4bdc9", "#4f9fe0", "#c8e8ff"], # Steel: blue glow
	["#c0b8d8", "#a95fe0", "#efd8ff"], # Moonsteel: violet glow
	["#e8d8b0", "#f0a040", "#fff0c0"], # Ashen: ember glow
	["#2a1830", "#e03a3a", "#ffc0c0"], # Abyssal: void glass, crimson glow
	["#f4efe0", "#f0dc8c", "#ffffff"], # Hallowed: bone-white steel, pale gold glow
	["#1a2228", "#2fd6b0", "#c8fff0"], # Eclipsed: black blade, teal glow
	["#fff0fa", "#ff5ad2", "#ffffff"], # Primordial: white core, magenta glow
]
## Shoulder armor look per armor grade: [base, highlight, shadow].
const ARMOR_BY_GRADE := [
	["#5a4a3a", "#7a6a5a", "#3a3028"], # leather
	["#6b7480", "#a3adba", "#454b55"], # iron
	["#7a8aa0", "#b8c8e0", "#4a5870"], # steel
	["#6a5a8a", "#a898c8", "#433660"], # moonsteel
	["#a07a3a", "#e0c070", "#6a4e20"], # gilded
	["#3a2030", "#8a3040", "#200e18"], # abyssal
	["#c8b880", "#f4ecc8", "#8a7a48"], # hallowed
	["#1e2a30", "#3a8a80", "#0e1418"], # eclipsed
	["#6a2a60", "#e070c8", "#3a1034"], # primordial
]


static func default_look() -> Dictionary:
	return {
		"hair_style": 0, "hair_color": 0, "skin": 1, "eyes": 0,
		"coat": 0, "scarf": 0, "show_armor": true, "outfit": "",
	}


## Option lists the appearance editor shows, as [key, label, names].
static func options() -> Array:
	return [
		["hair_style", "Hair", HAIR_STYLES],
		["hair_color", "Hair color", _names(HAIR_COLORS)],
		["skin", "Skin", _names(SKIN_TONES)],
		["eyes", "Eyes", _names(EYE_COLORS)],
		["coat", "Coat", _names(COATS)],
		["scarf", "Scarf", _names(SCARVES)],
	]


static func _names(list: Array) -> Array:
	return list.map(func(entry): return entry[0])


static var _palette_info := {}


## {"keys": {key: index}, "defaults": {key: "#rrggbb"}} exported by tools/art/hero.py.
static func palette_info() -> Dictionary:
	if _palette_info.is_empty():
		var text := FileAccess.get_file_as_string(PALETTE_JSON)
		_palette_info = JSON.parse_string(text)
	return _palette_info


## Final key -> color mapping for a look and the equipped gear grades (-1 = none).
static func colors(look: Dictionary, weapon_grade: int, armor_grade: int) -> Dictionary:
	var c: Dictionary = palette_info()["defaults"].duplicate()
	var hair: Array = HAIR_COLORS[look["hair_color"]]
	c["h"] = hair[1]; c["H"] = hair[2]
	var skin: Array = SKIN_TONES[look["skin"]]
	c["s"] = skin[1]; c["S"] = skin[2]
	c["e"] = EYE_COLORS[look["eyes"]][1]
	var coat: Array = COATS[look["coat"]]
	c["k"] = coat[1]; c["K"] = coat[2]; c["j"] = coat[3]
	var scarf: Array = SCARVES[look["scarf"]]
	if scarf[1] != "":
		c["r"] = scarf[1]; c["R"] = scarf[2]; c["g"] = scarf[1]
	var blade: Array = BLADE_BY_GRADE[clampi(weapon_grade, 0, BLADE_BY_GRADE.size() - 1)]
	c["M"] = blade[0]; c["c"] = blade[1]; c["C"] = blade[2]
	var armor: Array = ARMOR_BY_GRADE[clampi(armor_grade, 0, ARMOR_BY_GRADE.size() - 1)]
	c["m"] = armor[0]; c["n"] = armor[1]; c["d"] = armor[2]
	var outfit := Outfits.find(str(look.get("outfit", "")))
	if not outfit.is_empty():
		var oc: Array = outfit["colors"]
		c["u"] = oc[0]; c["U"] = oc[1]; c["v"] = oc[2]; c["x"] = oc[3]
	return c


## Builds the palette texture the hero shader reads (one pixel per palette slot).
static func palette_texture(look: Dictionary, weapon_grade: int, armor_grade: int) -> ImageTexture:
	var img := Image.create(PALETTE_SIZE, 1, false, Image.FORMAT_RGBA8)
	var keys: Dictionary = palette_info()["keys"]
	var c := colors(look, weapon_grade, armor_grade)
	for key in keys:
		if c.has(key):
			img.set_pixel(int(keys[key]), 0, Color(c[key]))
	return ImageTexture.create_from_image(img)

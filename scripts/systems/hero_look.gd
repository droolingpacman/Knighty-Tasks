class_name HeroLook
extends RefCounted
## Appearance options for the hero, and how they become a color palette.
##
## The hero is a stack of layers, one for each slot of his rig (HeroRig), drawn by tools/art/. Each sheet is "indexed": a pixel stores a palette slot number instead of a color, and the .json
## beside it says what color and material each slot is (hair, skin, eyes, coat, scarf, collar, armor, blade,
## or none to keep its color). A shader looks up the real color, so recoloring is just building a new palette.

const PALETTE_SIZE := 64

## What look["worn"] can hold besides "armor_<grade>".
const WORN_MATCH := "" ## Whatever armor is equipped.
const WORN_COAT := "coat" ## His own coat, in the colors picked for it.

## name, sheet in assets/sprites/player/hair/
const HAIR_STYLES := [["Spiky", "spiky"], ["Swept", "swept"], ["Long tied", "long"], ["Cropped", "cropped"]]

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
	["Steel", "#5f8fc8"], ["Amber", "#e0a030"], ["Cyan", "#4fd1e0"],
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
## The cape's colors, saved as look["scarf"]: name, [base, shadow]. His collar and his coat's trim follow it.
const SCARVES := [
	["Crimson", "#9a1e1e", "#5e1010"],
	["Ash", "#5a5a60", "#3a3a40"],
	["Royal blue", "#2a4ab0", "#1a2e70"],
	["Gold", "#c9a24a", "#8a6a2a"],
	["None", "", ""], # No cape at all.
]
const CAPE_NONE := 4
## One more choice, saved as look["cape_own"]: the scarf and cape the armor comes with (tools/art/capes.py).
## A key of its own, since builds from before it would crash on a sixth scarf.
const CAPE_OWN := "Armor's own"
## What matches it on him, by armor grade: capes.collar() of the same script.
const OWN_COLLARS := ["#a28c42", "#38564a", "#2a4cba", "#4e1d80", "#686265", "#1c1d24", "#e4ddcc", "#14686c", "#7c1252", "#386c2a"]

## Weapon glow per gear grade, which colors the slash arc: [blade core, blade glow, glint]. Grade -1 = no weapon equipped.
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
	["#e8dfc0", "#b4ff28", "#f4ffd0"], # Wyrmforged: ivory fang, lime dragonfire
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
	["#2e3c2a", "#8aa84a", "#141c14"], # wyrmforged
]


static func default_look() -> Dictionary:
	return {
		"hair_style": 0, "hair_color": 0, "skin": 1, "eyes": 0,
		"coat": 0, "scarf": 0, "cape_own": false, "show_armor": true, "outfit": "", "worn": WORN_MATCH,
	}


## Option lists the appearance editor shows, as [key, label, names].
static func options() -> Array:
	return [
		["hair_style", "Hair", _names(HAIR_STYLES)],
		["hair_color", "Hair color", _names(HAIR_COLORS)],
		["skin", "Skin", _names(SKIN_TONES)],
		["eyes", "Eyes", _names(EYE_COLORS)],
		["coat", "Coat", _names(COATS)],
		["scarf", "Cape", _names(SCARVES) + [CAPE_OWN]],
	]


## The color of one of options()' choices, and a second shade of it if it has one. Empty for a choice that isn't a color.
static func shades(key: String, index: int) -> Array[Color]:
	var out: Array[Color] = []
	var list: Array = {"hair_color": HAIR_COLORS, "skin": SKIN_TONES, "eyes": EYE_COLORS, "coat": COATS, "scarf": SCARVES}.get(key, [])
	if index < list.size():
		for shade: String in list[index].slice(1, 3):
			if shade != "":
				out.append(Color(shade))
	return out


## Which of options()' names a look has picked.
static func picked(look: Dictionary, key: String) -> int:
	if key == "scarf" and look.get("cape_own", false):
		return SCARVES.size()
	return int(look[key])


static func pick(look: Dictionary, key: String, index: int) -> void:
	if key == "scarf":
		look["cape_own"] = index >= SCARVES.size()
		if look["cape_own"]:
			index = 0 # Clothes that come with none show Crimson.
	look[key] = index


## The armor grade the hero shows, or -1 for his own coat. Anything unknown counts as matching what's equipped.
static func worn_grade(look: Dictionary, armor_grade: int) -> int:
	var worn := str(look.get("worn", WORN_MATCH))
	if worn == WORN_COAT:
		return -1
	if worn.begins_with("armor_") and worn.substr(6).is_valid_int():
		var grade := worn.substr(6).to_int()
		if grade >= 0 and grade < Balance.GRADES.size():
			return grade
	return mini(armor_grade, Balance.GRADES.size() - 1)


## What the Look page can pick from: match, his coat, and every armor grade in `items` (PlayerState.items).
static func worn_choices(items: Dictionary) -> Array:
	var choices := [WORN_MATCH, WORN_COAT]
	for grade in Balance.GRADES.size():
		for tier in Balance.TIERS_PER_GRADE:
			if items.has(GearDB.item_id("armor", grade * Balance.TIERS_PER_GRADE + tier)):
				choices.append("armor_%d" % grade)
				break
	return choices


static func worn_name(worn: String) -> String:
	match worn:
		WORN_MATCH: return "Match equipped"
		WORN_COAT: return "Own coat"
	return GearDB.item_name("armor", worn.substr(6).to_int() * Balance.TIERS_PER_GRADE)


static func _names(list: Array) -> Array:
	return list.map(func(entry): return entry[0])


static var _palettes := {}


static func rig() -> HeroRig:
	return HeroRig.his()


## {"slots": [[color, material], ...], "refs": {material: color}} of a layer's sheet, such as "body/coat".
static func palette_info(sheet: String) -> Dictionary:
	var path := rig().palette(sheet)
	if not _palettes.has(path):
		_palettes[path] = JSON.parse_string(FileAccess.get_file_as_string(path))
	return _palettes[path]


## What a look and an armor put on him, as pieces, first to last. A piece fills every slot that has a sheet of its name
## (assets/sprites/player/<slot>/<piece>), over whatever an earlier one put there: so a new piece, or a new slot for an old
## one, needs only its sheets. [piece] or [piece, the only slots it may fill].
static func worn_pieces(look: Dictionary, armor_grade: int) -> Array:
	var worn := worn_grade(look, armor_grade)
	var clothes := "coat" if worn < 0 else "armor_%d" % worn
	var own_cape := _wears_own(look, worn)
	var out := [["base"]]
	if not own_cape and int(look["scarf"]) != CAPE_NONE: # An armor's own may be a scarf alone.
		out.append(["plain", ["cape"]])
	out.append([HAIR_STYLES[clampi(int(look.get("hair_style", 0)), 0, HAIR_STYLES.size() - 1)][1]])
	out.append([clothes, rig().slots if own_cape else rig().slots.filter(func(slot): return not slot in ["cape", "scarf"])])
	var outfit := str(look.get("outfit", ""))
	if not Outfits.find(outfit).is_empty():
		out.append([outfit])
	return out


## Whether he shows the scarf or cape that the armor of a grade comes with.
static func _wears_own(look: Dictionary, worn: int) -> bool:
	var armor := "armor_%d" % worn
	return look.get("cape_own", false) and (rig().has_sheet("cape", armor) or rig().has_sheet("scarf", armor))


## The sheet each of the rig's slots shows for a look, or "" for none.
static func sheets(look: Dictionary, armor_grade: int) -> Dictionary:
	var on := rig()
	var out := {}
	for slot: String in on.slots:
		if slot != "weapon":
			out[slot] = ""
	out["arc"] = "arc"
	for piece in worn_pieces(look, armor_grade):
		for slot: String in out:
			if (piece.size() == 1 or slot in piece[1]) and on.has_sheet(slot, piece[0]):
				out[slot] = "%s/%s" % [slot, piece[0]]
	return out


## The color each recolorable material should take for a look and the equipped gear grades (-1 = none). A material left out
## stays as it's drawn.
static func targets(look: Dictionary, weapon_grade: int, armor_grade: int) -> Dictionary:
	var coat: String = COATS[look["coat"]][1]
	var scarf: String = SCARVES[look["scarf"]][1]
	var worn := worn_grade(look, armor_grade)
	var collar := scarf if scarf != "" else coat
	if _wears_own(look, worn):
		collar = OWN_COLLARS[worn]
	collar = Outfits.find(str(look.get("outfit", ""))).get("mantle", collar)
	var out := {
		"hair": HAIR_COLORS[look["hair_color"]][1],
		"skin": SKIN_TONES[look["skin"]][1],
		"eyes": EYE_COLORS[look["eyes"]][1],
		"coat": coat,
		"scarf": scarf if scarf != "" else coat,
		"collar": collar,
		"armor": ARMOR_BY_GRADE[clampi(armor_grade, 0, ARMOR_BY_GRADE.size() - 1)][0] \
			if look.get("show_armor", true) and armor_grade >= 0 else coat, # Hidden: the coat covers it.
		"blade": BLADE_BY_GRADE[clampi(weapon_grade, 0, BLADE_BY_GRADE.size() - 1)][1],
	}
	for choice: String in rig().as_drawn:
		if int(look[choice]) == int(rig().as_drawn[choice][1]):
			out.erase(rig().as_drawn[choice][0])
	return out


## Moves `color` the way `ref` moves onto `target`: same hue turn and value step, saturation scaled.
## Applied to every shade of a material, it keeps the artist's shading in the new color.
static func shift(color: Color, ref: Color, target: Color) -> Color:
	var h := fposmod(color.h + target.h - ref.h, 1.0)
	var s := clampf(color.s * target.s / maxf(ref.s, 0.05), 0.0, 1.0)
	var v := clampf(color.v + target.v - ref.v, 0.0, 1.0)
	return Color.from_hsv(h, s, v)


## The palette texture the shader reads for a layer's sheet (one pixel per slot; slot 0 is empty).
static func palette_texture(sheet: String, to: Dictionary) -> ImageTexture:
	var img := Image.create(PALETTE_SIZE, 1, false, Image.FORMAT_RGBA8)
	var info := palette_info(sheet)
	var refs: Dictionary = info["refs"]
	var slots: Array = info["slots"]
	for i in slots.size():
		var color := Color(slots[i][0])
		var mat: String = slots[i][1]
		if to.has(mat):
			color = shift(color, Color(refs[mat]), Color(to[mat]))
		img.set_pixel(i + 1, 0, color)
	return ImageTexture.create_from_image(img)

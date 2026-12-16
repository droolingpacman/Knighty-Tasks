class_name GearDB
extends RefCounted
## Static information about every gear item: names, slots, effects.
## An item is identified by its slot and rank (0..35). Rank = grade * 4 + tier.

const SLOTS := ["weapon", "armor", "ring", "amulet"]
const SLOT_NAMES := {"weapon": "Weapon", "armor": "Armor", "ring": "Ring", "amulet": "Amulet"}

## What each slot boosts. Owned effects boost the same stat.
const SLOT_STAT := {"weapon": "atk_pct", "armor": "hp_pct", "ring": "crit_dmg_pct", "amulet": "gold_pct"}
const STAT_LABELS := {
	"atk_pct": "ATK", "hp_pct": "HP", "crit_dmg_pct": "Crit DMG", "gold_pct": "Gold Find",
}

## Summon banners and the slots they can give.
const BANNERS := {"weapon": ["weapon"], "armor": ["armor"], "accessory": ["ring", "amulet"]}
const BANNER_NAMES := {"weapon": "Weapons", "armor": "Armor", "accessory": "Accessories"}

const NAMES := {
	"weapon": ["Shortsword", "Arming Sword", "Longsword", "Katana", "Runeblade", "Voidglass Edge",
		"Greatsword", "Reaver", "Worldcleaver"],
	"armor": ["Coat", "Greatcoat", "Brigandine", "Mantle", "Warplate", "Shroud",
		"Aegis", "Nightplate", "Carapace"],
	"ring": ["Band", "Ring", "Signet", "Bloodstone Ring", "Sunfire Signet", "Grave Ring",
		"Halo", "Umbral Loop", "Ouroboros"],
	"amulet": ["Charm", "Pendant", "Amulet", "Wraith Locket", "Talisman", "Heart",
		"Reliquary", "Dusk Sigil", "Ember Seed"],
}


static func item_id(slot: String, rank: int) -> String:
	return "%s_%d" % [slot, rank]


## Splits "weapon_7" into ["weapon", 7].
static func parse_id(id: String) -> Array:
	var cut := id.rfind("_")
	return [id.substr(0, cut), id.substr(cut + 1).to_int()]


## The grade name doubles as the item's material, e.g. "Moonsteel Katana".
static func item_name(slot: String, rank: int) -> String:
	return "%s %s" % [grade_name(rank), NAMES[slot][Balance.grade_of(rank)]]


static func grade_name(rank: int) -> String:
	return Balance.GRADES[Balance.grade_of(rank)]


static func grade_color(rank: int) -> Color:
	return Color(Balance.GRADE_COLORS[Balance.grade_of(rank)])


static func stars(rank: int) -> String:
	return "★".repeat(Balance.tier_of(rank) + 1)


## e.g. "Steel Longsword ★★★"
static func full_name(slot: String, rank: int) -> String:
	return "%s %s" % [item_name(slot, rank), stars(rank)]

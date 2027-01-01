class_name PlayerState
extends RefCounted
## Everything that gets saved: currencies, upgrades, gear, progress, appearance.
## Plain data only. Rules live in scripts/systems/.

const VERSION := 1
## Top-level save keys this build reads only to convert them (renamed or removed): never kept in `unknown`.
const RETIRED_KEYS: Array = ["kills"] # 0 to OLD_RUN toward the auto-boss, before waves
const RETIRED_TECHNIQUES: Array = ["mastery"] # Weapon Mastery, from before the paths: its Scrolls come back (_mastery_scrolls)
const RETIRED_SETTINGS: Array = ["dev_hero", "dev_lands"] # switches for the redrawn knight and lands, while the old ones were the default
const OLD_RUN := 10
const SLOT_KEYS: Array = ["skill_slots", "boss_slots"] ## The two sets of equipped skills...
const FORM_KEYS: Array = ["forms", "boss_forms"] ## ...and of Forms.

var gold := 0.0
var currencies := {"stars": 0, "ingots": 0, "crystals": 0, "hearts": 0, "scrolls": 0}
var growth := {"atk": 0, "hp": 0, "regen": 0, "crit_rate": 0, "crit_dmg": 0, "atk_speed": 0}
var training := {"power": 0, "precision": 0, "endurance": 0, "vitality": 0, "recovery": 0, "courage": 0} ## Drill -> level (Training).

## item id -> {"count": spare copies, "level": enhance level}. Present = unlocked forever.
var items := {}
## slot -> rank of the equipped item, or -1.
var equipped := {"weapon": -1, "armor": -1, "ring": -1, "amulet": -1}
## banner -> {"pulls": total pulls, "pity": pulls since the last pull at or above the pity grade}
var summons := {
	"weapon": {"pulls": 0, "pity": 0}, "armor": {"pulls": 0, "pity": 0},
	"accessory": {"pulls": 0, "pity": 0}, "skill": {"pulls": 0, "pity": 0},
}
var free_pull_day := "" ## Day key of the last free pull taken in the Shop ("" = never).

## skill id -> {"count": spare copies, "level": 1..}. Present = owned.
var skills := {}
## Equipped skills, one per slot ("" = empty). Only the first SkillBook.open_slots() are usable.
## These are the Farming set; the Bosses set takes their place in a boss fight or a Trial.
var skill_slots: Array = ["", "", "", "", "", ""]
var boss_slots: Array = ["", "", "", "", "", ""]
## technique id -> level
var techniques := {}
## The Forms each set fights with (Forms): Form id -> 1, one of each row.
var forms := {}
var boss_forms := {}
var rank := 0 ## Promotion rank (0 = Nameless).
var hero_level := 1
var hero_exp := 0.0 ## EXP toward the next hero level (saved as "exp").
## Hero level points spent per attribute (HeroLevel). Unspent points = level - 1 - these.
var attributes := {"might": 0, "fortitude": 0, "fortune": 0}
var errand := 0 ## Vesper's Favors: index of the current step (VesperFavors.count() = all done). Saved under its old name.

var stage := 0 ## Current stage index (0 = 1-1).
var best_stage := 0 ## Highest stage index reached.
var waves := 0 ## Waves cleared in the lap under way, 0 to Balance.WAVES (all of them: the chest is next).
var lap_done := false ## A whole lap of the stage is done since the last fight with its boss: auto-boss calls it.

var appearance := HeroLook.default_look()
var settings := {"update_channel": "stable", "update_check": true, "auto_equip": true, "auto_boss": false, "auto_skills": true, "remind_evening": true, "remind_hour": 20, "remind_loot": true,
	"music_vol": 60, "sfx_vol": 80, "battery_saver": false, "dev_mode": false, "dev_cats": false, "dev_slots": false}
var last_seen := 0 ## Unix time of the last save.
var spoils := {"gold": 0.0, "exp": 0.0, "seconds": 0.0} ## Earned while away and not collected yet, and the time it took (Offline).
var rested_until := 0 ## Unix time the Fireside's rest wears off (Fireside).
var cat_day := "" ## Day key of the last cat met, by the road or at the camp ("" = never): one a day (CatCameo).
var hidden: Array = [] ## What hasn't turned up yet (Alistair.BOOK). Only a new game fills it, so a save from before has it all.
var began := "" ## Day key of a new game's first day ("" in a save from before this was kept).
var outfits_seen: Array = [] ## Outfit ids already announced as unlocked.

var vesper := Vesper.new_memory() ## What the shopkeeper remembers (Vesper).
var alistair := Alistair.new_memory() ## What the owl at the camp remembers (Alistair).

## What the loaded save held that this build doesn't know, in the save's own shape: keys and ids a newer
## build wrote before an update rolled back to this one. Kept out of the live state and written back by
## to_dict, so the newer build gets them back. Slots holding an unknown skill, or past this build's
## slot count, are kept by index.
var unknown := {}
## Saved values above this build's own limits, clamped on load (a newer build may allow more): "errand"
## -> the saved step, "awaken" -> {item id: saved level}, "rank" -> the saved rank, "equipped" and
## "appearance" -> {key: [saved value, value used instead]}. to_dict writes each back while the live value
## is still the one used instead, so a rollback can't pull them down and pay their rewards again.
var over_limit := {}
var damaged := false ## Whether loading dropped values of the wrong type (not saved).
var mended := false ## Whether all of those came from the backup (not saved).
var save_version := VERSION ## The newest VERSION that wrote this save, kept so a newer build won't convert twice.


## A brand-new save: the knight starts with a rusty blade and a tattered coat.
static func new_game() -> PlayerState:
	var s := PlayerState.new()
	s.appearance["cape_own"] = true # Not in default_look(), which fills in saves from before there was a choice.
	Armory.add_item(s, "weapon", 0)
	Armory.add_item(s, "armor", 0)
	SkillBook.add_skill(s, "lunge")
	s.hidden = [Alistair.BOOK]
	s.began = Vesper.now()["day"]
	return s


func to_dict() -> Dictionary:
	var d := {
		"version": maxi(VERSION, save_version),
		"gold": gold,
		"currencies": currencies,
		"growth": growth,
		"training": training,
		"items": items,
		"equipped": equipped,
		"summons": summons,
		"free_pull_day": free_pull_day,
		"skills": skills,
		"skill_slots": skill_slots,
		"boss_slots": boss_slots,
		"techniques": techniques,
		"forms": forms,
		"boss_forms": boss_forms,
		"rank": rank,
		"hero_level": hero_level,
		"exp": hero_exp,
		"attributes": attributes,
		"errand": errand,
		"stage": stage,
		"best_stage": best_stage,
		"waves": waves,
		"lap_done": lap_done,
		"appearance": appearance,
		"settings": settings,
		"outfits_seen": outfits_seen,
		"last_seen": last_seen,
		"spoils": spoils,
		"rested_until": rested_until,
		"cat_day": cat_day,
		"hidden": hidden,
		"began": began,
		"vesper": vesper,
		"alistair": alistair,
	}
	if unknown.is_empty() and over_limit.is_empty():
		return d
	d = d.duplicate(true) # the kept values must not leak into the live dicts
	if over_limit.has("errand") and errand == VesperFavors.count():
		d["errand"] = over_limit["errand"]
	if over_limit.has("rank") and rank == Promotion.RANKS.size() - 1:
		d["rank"] = over_limit["rank"]
	for part in ["equipped", "appearance"]:
		for key in over_limit.get(part, {}):
			if d[part][key] == over_limit[part][key][1]:
				d[part][key] = over_limit[part][key][0]
	for id in over_limit.get("awaken", {}):
		if d["items"].has(id) and d["items"][id]["awaken"] == Balance.AWAKEN_MAX:
			d["items"][id]["awaken"] = over_limit["awaken"][id]
	for key in unknown:
		var kept = unknown[key]
		if key in SLOT_KEYS:
			for i in kept.size():
				if i >= d[key].size():
					d[key].append(kept[i])
				elif d[key][i] == "" and kept[i] != "":
					d[key][i] = kept[i]
		elif key == "outfits_seen":
			for id in kept:
				if not d[key].has(id):
					d[key].append(id)
		else:
			_merge_kept(d, key, kept)
	return d


## Never fails: a damaged value comes from `backup` (an older save), or loads as its default if that hasn't got it, and
## everything else is kept (see `damaged`).
static func from_dict(saved_state: Dictionary, backup := {}) -> PlayerState:
	var s := PlayerState.new()
	var d := _without_damage(saved_state, s.to_dict())
	s.damaged = d != saved_state
	if s.damaged and not backup.is_empty():
		var mended := SaveFile.mend(saved_state, d, backup)
		d = _without_damage(mended, s.to_dict())
		s.mended = d == mended
	s.gold = float(d.get("gold", 0.0))
	_merge_ints(s.currencies, d.get("currencies", {}))
	_merge_ints(s.growth, d.get("growth", {}))
	_merge_ints(s.training, d.get("training", {}))
	_merge_ints(s.equipped, d.get("equipped", {}))
	for id in d.get("items", {}):
		var it: Dictionary = d["items"][id]
		s.items[id] = {"count": int(it.get("count", 0)), "level": int(it.get("level", 0)),
			"awaken": clampi(int(it.get("awaken", 0)), 0, Balance.AWAKEN_MAX)}
	for banner in s.summons:
		var saved: Dictionary = d.get("summons", {}).get(banner, {})
		s.summons[banner] = {"pulls": int(saved.get("pulls", 0)), "pity": int(saved.get("pity", 0))}
	var pulled := str(d.get("free_pull_day", ""))
	s.free_pull_day = pulled if DayKey.is_valid(pulled) else ""
	for id in d.get("skills", {}):
		if SkillDB.SKILLS.has(id):
			var sk: Dictionary = d["skills"][id]
			s.skills[id] = {"count": int(sk.get("count", 0)), "level": int(sk.get("level", 1))}
	_load_slots(s, s.skill_slots, d.get("skill_slots", []))
	_load_slots(s, s.boss_slots, d.get("boss_slots", s.skill_slots)) # a save from before there were two sets fights bosses as it did
	for id in d.get("techniques", {}):
		if Techniques.LIST.has(id):
			s.techniques[id] = int(d["techniques"][id])
	s.currencies["scrolls"] += _mastery_scrolls(d.get("techniques", {}).get("mastery", 0))
	for key in FORM_KEYS: # after a rollback a row may hold a second one: the first in Forms.LIST counts
		for id in Forms.LIST:
			if d.get(key, {}).has(id):
				s.get(key)[id] = 1
	s.rank = clampi(int(d.get("rank", 0)), 0, Promotion.RANKS.size() - 1)
	s.hero_level = maxi(int(d.get("hero_level", 1)), 1)
	s.hero_exp = maxf(float(d.get("exp", 0.0)), 0.0)
	_merge_ints(s.attributes, d.get("attributes", {}))
	s.errand = clampi(int(d.get("errand", 0)), 0, VesperFavors.count())
	if HeroLevel.points_spent(s) > HeroLevel.points_total(s) \
			or s.attributes.values().any(func(v): return v < 0): # a hand-edited or broken save
		HeroLevel.reset(s)
	s.stage = maxi(int(d.get("stage", 0)), 0)
	s.best_stage = maxi(int(d.get("best_stage", 0)), s.stage)
	s.waves = clampi(int(d.get("waves", 0)), 0, Balance.WAVES)
	var kills = d.get("kills", 0)
	s.lap_done = d.get("lap_done", (kills is float or kills is int) and kills >= OLD_RUN)
	for key in s.appearance:
		if d.get("appearance", {}).has(key):
			s.appearance[key] = d["appearance"][key]
	for key in s.settings:
		if d.get("settings", {}).has(key):
			s.settings[key] = d["settings"][key]
	if not Updates.CHANNELS.has(s.settings["update_channel"]):
		s.settings["update_channel"] = "stable"
	s.last_seen = int(d.get("last_seen", 0))
	for key in s.spoils:
		s.spoils[key] = maxf(float(d.get("spoils", {}).get(key, 0.0)), 0.0)
	s.rested_until = int(d.get("rested_until", 0))
	var met := str(d.get("cat_day", ""))
	s.cat_day = met if DayKey.is_valid(met) else ""
	s.hidden = d.get("hidden", []).filter(func(id): return id is String)
	var first := str(d.get("began", ""))
	s.began = first if DayKey.is_valid(first) else ""
	for id in d.get("outfits_seen", []):
		if not Outfits.find(str(id)).is_empty():
			s.outfits_seen.append(str(id))
	s.vesper = Vesper.load_memory(d.get("vesper"))
	s.alistair = Alistair.load_memory(d.get("alistair"))
	s.save_version = maxi(int(d.get("version", VERSION)), VERSION)
	if int(d.get("errand", 0)) > VesperFavors.count():
		s.over_limit["errand"] = int(d["errand"])
	if int(d.get("rank", 0)) > s.rank:
		s.over_limit["rank"] = int(d["rank"])
	s._limit_equipped()
	s._limit_look()
	for id in d.get("items", {}):
		var saved_awaken := int(d["items"][id].get("awaken", 0))
		if saved_awaken > Balance.AWAKEN_MAX:
			s.over_limit.get_or_add("awaken", {})[id] = saved_awaken
	s.unknown = _find_unknown(d, s)
	return s


## Fills `slots` from the saved ones: owned skills only, and innate skills take no slot.
static func _load_slots(s: PlayerState, slots: Array, saved: Array) -> void:
	for i in mini(saved.size(), slots.size()):
		var id := str(saved[i])
		slots[i] = id if s.skills.has(id) and SkillDB.slotted(id) else ""


## An equipped item this build doesn't have, or that isn't owned: wears the best owned one instead.
func _limit_equipped() -> void:
	for slot in equipped:
		var saved: int = equipped[slot]
		if saved == -1 or (saved >= 0 and saved < Balance.RANKS and items.has(GearDB.item_id(slot, saved))):
			continue
		equipped[slot] = -1
		for r in Balance.RANKS:
			if items.has(GearDB.item_id(slot, r)):
				equipped[slot] = r
		if saved >= Balance.RANKS:
			over_limit.get_or_add("equipped", {})[slot] = [saved, equipped[slot]]


## The look is saved as positions in HeroLook's lists: one past the end of a list shows the default.
func _limit_look() -> void:
	var usual := HeroLook.default_look()
	var sizes := {"hair_style": HeroLook.HAIR_STYLES.size(), "hair_color": HeroLook.HAIR_COLORS.size(),
		"skin": HeroLook.SKIN_TONES.size(), "eyes": HeroLook.EYE_COLORS.size(), "coat": HeroLook.COATS.size(),
		"scarf": HeroLook.SCARVES.size()}
	for key in sizes:
		var saved := int(appearance[key])
		if saved >= 0 and saved < sizes[key]:
			continue
		appearance[key] = usual[key]
		if saved >= sizes[key]:
			over_limit.get_or_add("appearance", {})[key] = [saved, usual[key]]


## What `levels` of Weapon Mastery cost. It's gone from the next save, so it pays back once.
static func _mastery_scrolls(levels: Variant) -> int:
	var total := 0
	if levels is float or levels is int:
		for i in clampi(int(levels), 0, 15):
			total += int(ceil(50.0 * pow(1.12, i)))
	return total


## `saved` without its values of the wrong type, including those inside items, skills and techniques.
static func _without_damage(saved: Dictionary, known: Dictionary) -> Dictionary:
	var out := SaveFile.without_damage(saved, known)
	var entries := {"items": {"count": 0, "level": 0, "awaken": 0}, "skills": {"count": 0, "level": 0}}
	for key in entries:
		for id in out.get(key, {}).keys():
			if out[key][id] is Dictionary:
				out[key][id] = SaveFile.without_damage(out[key][id], entries[key])
			else:
				out[key].erase(id)
	for id in out.get("techniques", {}).keys():
		if Techniques.LIST.has(id) and not (out["techniques"][id] is float or out["techniques"][id] is int):
			out["techniques"].erase(id)
	return out


## The parts of save `d` that loading it into `s` dropped (see `unknown`).
static func _find_unknown(d: Dictionary, s: PlayerState) -> Dictionary:
	var known := s.to_dict()
	var out := _dict_diff(d, known)
	for key in RETIRED_KEYS:
		out.erase(key)
	for part in [["settings", RETIRED_SETTINGS], ["techniques", RETIRED_TECHNIQUES]]:
		if out.get(part[0]) is Dictionary:
			for key in part[1]:
				out[part[0]].erase(key)
			if out[part[0]].is_empty():
				out.erase(part[0])
	out.erase("outfits_seen")
	# Slots holding a skill this build doesn't know, or past its slot count; broken entries are dropped.
	for key in SLOT_KEYS:
		out.erase(key)
		var slots = d.get(key, [])
		if not slots is Array:
			continue
		var kept := []
		for i in slots.size():
			var id = slots[i]
			var keep: bool = id is String and id != "" \
				and (i >= s.skill_slots.size() or not SkillDB.SKILLS.has(id))
			kept.append(id if keep else "")
		if kept.any(func(id): return id != ""):
			out[key] = kept
	var seen = d.get("outfits_seen", [])
	if seen is Array:
		var lost: Array = seen.filter(func(id): return not known["outfits_seen"].has(str(id)))
		if not lost.is_empty():
			out["outfits_seen"] = lost
	return out


## Keys of `saved` missing from `known`, searched through dictionaries nested in both.
static func _dict_diff(saved: Dictionary, known: Dictionary) -> Dictionary:
	var out := {}
	for key in saved:
		if not known.has(key):
			out[key] = saved[key]
		elif saved[key] is Dictionary and known[key] is Dictionary:
			var sub := _dict_diff(saved[key], known[key])
			if not sub.is_empty():
				out[key] = sub
	return out


## Puts a kept value back under `key` of `d`, below whatever `d` already holds there.
static func _merge_kept(d: Dictionary, key: Variant, kept: Variant) -> void:
	if not d.has(key):
		d[key] = kept.duplicate(true) if kept is Dictionary or kept is Array else kept
	elif d[key] is Dictionary and kept is Dictionary:
		for sub in kept:
			_merge_kept(d[key], sub, kept[sub])


## Copies known keys from `src` into `dst` as ints (JSON turns ints into floats).
static func _merge_ints(dst: Dictionary, src: Dictionary) -> void:
	for key in dst:
		if src.has(key):
			dst[key] = int(src[key])

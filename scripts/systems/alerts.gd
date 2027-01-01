class_name Alerts
extends RefCounted
## What's waiting for the player, for the red dots on the tab bar and sub-tabs.
## A dot means "there's something worth tapping here", so each check is about a
## choice the player hasn't made yet, not about Gold they could always spend.

const SUMMON_PULL := 30 ## A dot on the Shop once the big pull is affordable.


## Dots for the bottom tabs and the pages inside them. Only Last Light, on the Camp's, goes by the `hour`.
static func all(state: PlayerState, journal: Journal, today: String, hour := 12) -> Dictionary:
	var a := {
		"chest": journal.can_claim_chest(today),
		"training": training_ready(state),
		"level": HeroLevel.points_free(state) > 0,
		"promotion": Promotion.can_attempt(state),
		"gear": gear_ready(state),
		"skills": skills_ready(state),
		"techniques": techniques_ready(state),
		"shop": shop_ready(state, today),
	}
	a["ledger"] = a["chest"]
	a["self"] = a["training"] or a["level"] or a["promotion"]
	a["camp"] = a["shop"] or Fireside.is_open(journal, today, hour) or Alistair.brings_book(state, journal, today)
	a["skills_tab"] = a["skills"] or a["techniques"]
	return a


## Task rewards are enough for a level of a drill.
static func training_ready(state: PlayerState) -> bool:
	return Training.DRILLS.keys().any(func(key): return Training.can_train(state, key))


## Something can be merged, or an owned item beats the one equipped in its slot.
static func gear_ready(state: PlayerState) -> bool:
	for slot in GearDB.SLOTS:
		var equipped: int = state.equipped[slot]
		var current := Armory.effect_of(state, slot, equipped) if equipped >= 0 else -1.0
		for rank in Balance.RANKS:
			if not state.items.has(GearDB.item_id(slot, rank)):
				continue
			if Armory.can_merge(state, slot, rank) or Armory.effect_of(state, slot, rank) > current:
				return true
	return false


## A skill can level up or fuse, or an open slot of either set is empty while a skill sits unused.
static func skills_ready(state: PlayerState) -> bool:
	for id in state.skills:
		if SkillBook.can_level(state, id) or SkillBook.can_fuse(state, id):
			return true
	var active := mini(SkillBook.active(state).size(), SkillBook.active(state, true).size())
	var slottable := state.skills.keys().filter(func(id): return SkillDB.slotted(id)).size() # Void Heart needs no slot
	return active < SkillBook.open_slots(state) and active < slottable


## A Technique can be learned, or an open row has a Form for neither or only one of the sets.
static func techniques_ready(state: PlayerState) -> bool:
	return Techniques.LIST.keys().any(func(id): return Techniques.can_buy(state, id)) \
		or Forms.to_pick(state) or Forms.to_pick(state, true)


## Something to pull in the Shop: today's free one, or enough for the big one.
static func shop_ready(state: PlayerState, today: String) -> bool:
	return summon_ready(state) or Shop.free_ready(state, today)


## Enough for the big pull on a banner.
static func summon_ready(state: PlayerState) -> bool:
	return state.currencies["stars"] >= SUMMON_PULL * Balance.SUMMON_COST \
		or state.currencies["scrolls"] >= SUMMON_PULL * SkillBook.SUMMON_COST

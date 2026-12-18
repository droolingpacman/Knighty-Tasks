class_name Cheats
extends RefCounted
## Testing shortcuts, offered in Settings › Developer › Cheats once developer
## mode is on. Each changes the given PlayerState directly.


## Unlocks every item in every slot (one copy each; owned items are left as they
## are). Doesn't change what's equipped. Returns how many items were new.
static func unlock_all_gear(state: PlayerState) -> int:
	var added := 0
	for slot in GearDB.SLOTS:
		for rank in Balance.RANKS:
			if not state.items.has(GearDB.item_id(slot, rank)):
				Armory.add_item(state, slot, rank, false)
				added += 1
	return added


## Opens every land and stage on the region map, up to the last stage of the
## last land's last named area (after that the land repeats it forever).
## Moves the deepest stage forward only, so the knight stays where it is and
## first-clear rewards for the skipped stages are not paid. Returns how many
## stages were newly opened.
static func unlock_all_stages(state: PlayerState) -> int:
	var last := last_named_stage()
	var opened := maxi(0, last - state.best_stage)
	state.best_stage = maxi(state.best_stage, last)
	return opened


## Index of the last stage of the last land's last named area ("32-10").
static func last_named_stage() -> int:
	var b: Dictionary = Biomes.LIST[-1]
	var chapters := int(b["from"]) + (b["areas"] as Array).size() - 1
	return chapters * Balance.STAGES_PER_CHAPTER - 1

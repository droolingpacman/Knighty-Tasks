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

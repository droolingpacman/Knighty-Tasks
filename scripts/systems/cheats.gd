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


## Settings a "fresh install" keeps: the update channel (so a tester on Test isn't
## dropped back to Stable and offered an older build) and developer mode (so the
## Cheats stay within reach).
const KEPT_SETTINGS := ["update_channel", "dev_mode"]


## The first-run state, as a new install starts: a new game and a journal with
## the starter tasks, carrying over only KEPT_SETTINGS from `old`.
## Returns {"state": PlayerState, "journal": Journal}.
static func fresh_install(old: PlayerState, today: String) -> Dictionary:
	var state := PlayerState.new_game()
	for key in KEPT_SETTINGS:
		if old.settings.has(key):
			state.settings[key] = old.settings[key]
	return {"state": state, "journal": Journal.with_starter_tasks(today)}


## Deletes the given files (and their ".tmp" leftovers) where they exist.
static func delete_files(paths: Array) -> void:
	for p in paths:
		for f in [p, p + ".tmp"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

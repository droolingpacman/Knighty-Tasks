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


## Unlocks every skill at level 1 (owned ones are left as they are). Doesn't change
## what's in the slots. Returns how many skills were new.
static func unlock_all_skills(state: PlayerState) -> int:
	var added := 0
	for id in SkillDB.SKILLS:
		if not state.skills.has(id):
			state.skills[id] = {"count": 0, "level": 1}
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


## Index of the last stage of the last land's last named area ("31-10").
static func last_named_stage() -> int:
	var b: Dictionary = Biomes.LIST[-1]
	var chapters := int(b["from"]) + (b["areas"] as Array).size() - 1
	return chapters * Balance.STAGES_PER_CHAPTER - 1


## Settings a "fresh install" keeps: the update channel (so a tester on Test isn't
## dropped back to Stable and offered an older build) and developer mode (so the
## Cheats stay within reach).
const KEPT_SETTINGS := ["update_channel", "dev_mode"]


## The first-run state, as a new install starts: a new game and an empty
## journal, carrying over only KEPT_SETTINGS from `old`.
## Returns {"state": PlayerState, "journal": Journal}.
static func fresh_install(old: PlayerState) -> Dictionary:
	var state := PlayerState.new_game()
	for key in KEPT_SETTINGS:
		if old.settings.has(key):
			state.settings[key] = old.settings[key]
	return {"state": state, "journal": Journal.new()}


## Deletes the given files (and their backups and ".tmp" leftovers) where they exist.
static func delete_files(paths: Array) -> void:
	for p in paths:
		for f in [p, p + SaveFile.TEMP, p + SaveFile.BACKUP]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

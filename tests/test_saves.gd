extends TestCase
## Saves survive a rollback: a build keeps what a newer build saved and it doesn't know.


func _reload(s: PlayerState) -> PlayerState:
	return PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))


## A save as a newer build would write it: this build's keys plus some it doesn't know.
func _newer_save() -> Dictionary:
	var d: Dictionary = JSON.parse_string(JSON.stringify(PlayerState.new_game().to_dict()))
	d["version"] = PlayerState.VERSION + 1
	d["future_level"] = 7
	d["future_book"] = {"pages": [1, 2, 3]}
	d["currencies"]["future_coins"] = 40
	d["settings"]["future_toggle"] = true
	d["summons"]["future_banner"] = {"pulls": 12, "pity": 3}
	d["items"]["weapon_0"]["future_field"] = 2
	d["skills"]["future_skill"] = {"count": 1, "level": 3}
	d["skills"]["lunge"]["future_field"] = "x"
	d["techniques"]["future_tech"] = 4
	d["skill_slots"][1] = "future_skill"
	d["outfits_seen"] = ["future_outfit"]
	return d


func test_unknown_keys_survive_a_save() -> void:
	var s := PlayerState.from_dict(_newer_save())
	s.gold = 99.0 # play on the older build a little
	var out: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	assert_eq(int(out["future_level"]), 7, "top-level key")
	assert_eq(out["future_book"]["pages"].size(), 3, "nested top-level value")
	assert_eq(int(out["currencies"]["future_coins"]), 40, "currency")
	assert_eq(out["settings"]["future_toggle"], true, "setting")
	assert_eq(int(out["summons"]["future_banner"]["pulls"]), 12, "banner")
	assert_eq(int(out["items"]["weapon_0"]["future_field"]), 2, "item field")
	assert_eq(int(out["skills"]["future_skill"]["level"]), 3, "unknown skill")
	assert_eq(out["skills"]["lunge"]["future_field"], "x", "skill field")
	assert_eq(int(out["techniques"]["future_tech"]), 4, "unknown technique")
	assert_eq(out["skill_slots"][1], "future_skill", "slot holding an unknown skill")
	assert_true(out["outfits_seen"].has("future_outfit"), "unknown outfit seen")
	assert_eq(int(out["version"]), PlayerState.VERSION + 1, "keeps the newer version")
	assert_near(float(out["gold"]), 99.0, 0.001, "known values still save")


func test_unknown_keys_stay_out_of_the_live_state() -> void:
	var s := PlayerState.from_dict(_newer_save())
	assert_false(s.currencies.has("future_coins"))
	assert_false(s.settings.has("future_toggle"))
	assert_false(s.summons.has("future_banner"))
	assert_false(s.skills.has("future_skill"))
	assert_false(s.techniques.has("future_tech"))
	assert_eq(s.skill_slots[1], "")
	assert_false(s.items["weapon_0"].has("future_field"))
	s.to_dict()
	assert_false(s.currencies.has("future_coins"), "saving doesn't leak them in")
	assert_false(s.items["weapon_0"].has("future_field"))


func test_a_slot_refilled_on_the_older_build_keeps_the_new_choice() -> void:
	var s := PlayerState.from_dict(_newer_save())
	s.skill_slots[1] = "lunge"
	assert_eq(s.to_dict()["skill_slots"][1], "lunge")


func test_unknown_keys_survive_many_saves() -> void:
	var s := _reload(_reload(PlayerState.from_dict(_newer_save())))
	var out := s.to_dict()
	assert_eq(int(out["future_level"]), 7)
	assert_eq(int(out["currencies"]["future_coins"]), 40)
	assert_eq(out["outfits_seen"].count("future_outfit"), 1, "no duplicates")


func test_a_known_value_wins_over_a_kept_one() -> void:
	var d := _newer_save()
	var s := PlayerState.from_dict(d)
	s.currencies["stars"] = 5
	assert_eq(int(s.to_dict()["currencies"]["stars"]), 5)


func test_retired_keys_are_not_kept() -> void:
	for key in PlayerState.RETIRED_KEYS:
		var d := _newer_save()
		d[key] = 1
		assert_false(PlayerState.from_dict(d).to_dict().has(key), key)
	for key in PlayerState.RETIRED_SETTINGS:
		var d := _newer_save()
		d["settings"] = {key: true, "future_switch": true}
		assert_eq(PlayerState.from_dict(d).unknown["settings"], {"future_switch": true}, key)
	for id in PlayerState.RETIRED_TECHNIQUES:
		var d := _newer_save()
		d["techniques"] = {id: 5, "future_tech": 2}
		assert_eq(PlayerState.from_dict(d).unknown["techniques"], {"future_tech": 2}, id)


func test_forms_and_drills_come_back() -> void:
	var s := PlayerState.new_game()
	s.forms = {"follow_through": 1, "echo": 1}
	s.boss_forms = {"kindled": 1}
	s.training["courage"] = 12
	var back := _reload(s)
	assert_eq([back.forms, back.boss_forms, back.training], [s.forms, s.boss_forms, s.training])
	var d := _newer_save()
	d["boss_forms"] = {"future_form": 1, "echo": 1}
	assert_eq(PlayerState.from_dict(d).boss_forms, {"echo": 1})
	assert_true(PlayerState.from_dict(d).to_dict()["boss_forms"].has("future_form"), "a newer build's pick is kept")


func test_a_plain_save_keeps_nothing_extra() -> void:
	var s := PlayerState.new_game()
	assert_eq(_reload(s).to_dict().keys(), s.to_dict().keys())


func test_journal_keeps_unknown_keys() -> void:
	var j := SampleTasks.journal("2026-01-01")
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.to_dict()))
	d["version"] = Journal.VERSION + 1
	d["future_notes"] = {"2026-01-01": "a good day"}
	var out := Journal.from_dict(d).to_dict()
	assert_eq(out["future_notes"]["2026-01-01"], "a good day")
	assert_eq(int(out["version"]), Journal.VERSION + 1)


func test_values_over_this_builds_limits_survive() -> void:
	var d := _newer_save()
	d["errand"] = VesperFavors.count() + 3
	d["items"]["weapon_0"]["awaken"] = Balance.AWAKEN_MAX + 2
	d["skill_slots"] = ["lunge", "", "", "", "", "", "future_skill", "lunge"]
	var s := PlayerState.from_dict(d)
	assert_eq(s.errand, VesperFavors.count(), "(this build sees every favor done)")
	assert_eq(s.items["weapon_0"]["awaken"], Balance.AWAKEN_MAX)
	assert_eq(s.skill_slots.size(), 6)
	var out: Dictionary = JSON.parse_string(JSON.stringify(_reload(s).to_dict()))
	assert_eq(int(out["errand"]), VesperFavors.count() + 3, "(a rollback can't pay favors again)")
	assert_eq(int(out["items"]["weapon_0"]["awaken"]), Balance.AWAKEN_MAX + 2)
	assert_eq(out["skill_slots"].slice(6), ["future_skill", "lunge"], "(slots past this build's count)")


func test_a_value_changed_below_the_limit_is_saved() -> void:
	var d := _newer_save()
	d["items"]["weapon_0"]["awaken"] = Balance.AWAKEN_MAX + 2
	var s := PlayerState.from_dict(d)
	s.items["weapon_0"]["awaken"] = 1 # changed on this build (none can lower it today, but if one does)
	assert_eq(int(s.to_dict()["items"]["weapon_0"]["awaken"]), 1)


func test_broken_slot_entries_are_not_kept() -> void:
	var d := _newer_save()
	d["skill_slots"] = ["lunge", null, 5, ""]
	var out := PlayerState.from_dict(d).to_dict()
	assert_eq(out["skill_slots"], ["lunge", "", "", "", "", ""])


## Values past this build's lists and tables, as a build with more of them would save.
func _beyond() -> Dictionary:
	var d := _newer_save()
	d["rank"] = Promotion.RANKS.size() + 1
	d["equipped"]["weapon"] = Balance.RANKS + 2
	d["items"]["weapon_%d" % (Balance.RANKS + 2)] = {"count": 0, "level": 1}
	d["items"]["weapon_3"] = {"count": 0, "level": 1}
	d["appearance"]["skin"] = HeroLook.SKIN_TONES.size() + 1
	return d


func test_ranks_gear_and_looks_past_this_builds_tables_survive() -> void:
	var s := PlayerState.from_dict(_beyond())
	assert_eq(s.rank, Promotion.RANKS.size() - 1)
	assert_eq(s.equipped["weapon"], 3, "(the best one this build has)")
	assert_eq(s.appearance["skin"], HeroLook.default_look()["skin"])
	Stats.compute(s)
	HeroLook.targets(s.appearance, 0, 0)
	var out: Dictionary = JSON.parse_string(JSON.stringify(_reload(s).to_dict()))
	assert_eq(int(out["rank"]), Promotion.RANKS.size() + 1)
	assert_eq(int(out["equipped"]["weapon"]), Balance.RANKS + 2)
	assert_eq(int(out["appearance"]["skin"]), HeroLook.SKIN_TONES.size() + 1)


func test_a_new_choice_on_the_older_build_wins() -> void:
	var s := PlayerState.from_dict(_beyond())
	s.equipped["weapon"] = 0
	s.appearance["skin"] = 0
	assert_eq(s.to_dict()["equipped"]["weapon"], 0)
	assert_eq(s.to_dict()["appearance"]["skin"], 0)


## tests/saves holds a full save and journal from each time the save grew, written by the build of that day. All
## of it must still load as what it was. If this fails, an update would cost players something: map the old
## key or id in from_dict and check the mapped value here; don't edit the old file.
func test_saves_from_older_builds_load_whole() -> void:
	var files := DirAccess.get_files_at("res://tests/saves")
	assert_true(files.size() >= 3)
	for file in files:
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/saves/" + file))
		var s := PlayerState.from_dict(old["save"])
		assert_false(s.damaged, file)
		assert_eq(s.unknown, {}, file + ": something saved is no longer known")
		assert_eq(s.over_limit, {}, file + ": something saved is now past a limit")
		if old["save"].has("kills"): # from before the waves: a full run counts as a lap done
			assert_eq(s.lap_done, old["save"]["kills"] >= PlayerState.OLD_RUN, file)
			old["save"].erase("kills")
		for key in PlayerState.RETIRED_SETTINGS:
			old["save"]["settings"].erase(key)
		if old["save"].get("techniques", {}).has("mastery"): # one level in each of these files, paid back in Scrolls
			assert_eq(old["save"]["techniques"]["mastery"], 1.0, file)
			old["save"]["currencies"]["scrolls"] += 50.0
		for id in PlayerState.RETIRED_TECHNIQUES:
			old["save"].get("techniques", {}).erase(id)
		_assert_kept(old["save"], JSON.parse_string(JSON.stringify(s.to_dict())), file)
		var j := Journal.from_dict(old["journal"])
		assert_false(j.damaged, file)
		_assert_kept(old["journal"], JSON.parse_string(JSON.stringify(j.to_dict())), file + " journal")
		Stats.compute(s)


func test_lap_progress_is_saved() -> void:
	var s := PlayerState.new()
	s.waves = 6
	s.lap_done = true
	var back := _reload(s)
	assert_eq([back.waves, back.lap_done], [6, true])
	assert_eq([PlayerState.from_dict({"waves": 99}).waves, PlayerState.from_dict({"waves": -3}).waves], [Balance.WAVES, 0], "clamped")


## A save from before the waves counted kills toward the auto-boss, 0 to 10.
func test_old_kills_become_a_lap_done() -> void:
	assert_true(PlayerState.from_dict({"kills": 10.0}).lap_done)
	assert_false(PlayerState.from_dict({"kills": 9.0}).lap_done)
	assert_false(PlayerState.from_dict({"kills": [10]}).lap_done, "(broken)")
	assert_false(PlayerState.from_dict({"kills": 10.0, "lap_done": false}).lap_done, "(played on an older build since)")
	assert_false(PlayerState.from_dict({"kills": 10.0}).to_dict().has("kills"))


## Everything in `old` is in `now`, unchanged. (`now` may hold more: what was added since.)
func _assert_kept(old: Variant, now: Variant, at: String) -> void:
	if old is Dictionary and now is Dictionary:
		for key in old:
			assert_true(now.has(key), "%s.%s is gone" % [at, key])
			if now.has(key):
				_assert_kept(old[key], now[key], "%s.%s" % [at, key])
	else:
		assert_eq(now, old, at)

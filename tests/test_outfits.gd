extends TestCase
## Outfits earned by logging (scripts/systems/outfits.gd).

const TODAY := "2026-12-16"


func _journal_with_streak(days: int, per_day := 1) -> Journal:
	var j := Journal.with_starter_tasks(DayKey.shift(TODAY, -400))
	var ids := j.tasks.keys()
	for back in days:
		for i in per_day:
			j.set_done(ids[i], DayKey.shift(TODAY, -back), true, TODAY)
	return j


func test_best_day_streak_counts_runs() -> void:
	var j := _journal_with_streak(5)
	assert_eq(j.best_day_streak(), 5)
	# A gap, then a shorter run: the best one still counts.
	var id: String = j.tasks.keys()[0]
	for back in range(8, 11):
		j.set_done(id, DayKey.shift(TODAY, -back), true, TODAY)
	assert_eq(j.best_day_streak(), 5)
	assert_eq(Journal.new().best_day_streak(), 0)


func test_streak_crosses_month_ends() -> void:
	var j := Journal.with_starter_tasks("2026-01-01")
	var id: String = j.tasks.keys()[0]
	for d in ["2026-02-27", "2026-02-28", "2026-03-01", "2026-03-02"]:
		j.set_done(id, d, true, d)
	assert_eq(j.best_day_streak(), 4)


func test_total_logged() -> void:
	assert_eq(_journal_with_streak(4, 3).total_logged(), 12)


func test_unlocks_follow_progress() -> void:
	var fresh := _journal_with_streak(0)
	assert_eq(Outfits.unlocked(fresh), [])
	assert_eq(Outfits.next_locked(fresh)["id"], "wayfarer")
	var j := _journal_with_streak(3)
	assert_true(Outfits.is_unlocked(j, "wayfarer"))
	assert_false(Outfits.is_unlocked(j, "ashen_hood"))
	var busy := _journal_with_streak(10, 5) # 50 tasks
	assert_true(Outfits.is_unlocked(busy, "squire_helm"))


func test_requirements_read_well() -> void:
	assert_eq(Outfits.requirement(Outfits.find("ashen_hood")), "30-day logging streak")
	assert_eq(Outfits.requirement(Outfits.find("bone_mask")), "250 tasks logged")


func test_every_outfit_has_art() -> void:
	for o in Outfits.LIST:
		for piece in o["front"]:
			assert_true(ResourceLoader.exists("res://assets/sprites/hero/outfit_%s.png" % piece), piece)
		assert_eq(o["colors"].size(), 4, o["id"])
	assert_true(ResourceLoader.exists("res://assets/sprites/hero/outfit_back_cape.png"))


func test_outfit_colors_reach_palette() -> void:
	var look := HeroLook.default_look()
	look["outfit"] = "ashen_hood"
	var c := HeroLook.colors(look, 0, 0)
	assert_eq(c["x"], "#f0a040")
	look["outfit"] = "nonexistent"
	HeroLook.colors(look, 0, 0) # unknown ids are ignored


func test_outfits_seen_saved() -> void:
	var s := PlayerState.new_game()
	s.outfits_seen = ["wayfarer", "bogus"]
	s.appearance["outfit"] = "wayfarer"
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(back.outfits_seen, ["wayfarer"])
	assert_eq(back.appearance["outfit"], "wayfarer")

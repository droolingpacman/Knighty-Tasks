extends TestCase
## Reminder scheduling rules (scripts/systems/reminders.gd).

const TODAY := "2026-12-16"
const NOW := 1_000_000 ## Unix seconds; only differences matter.


func _local(hour: int, minute := 0) -> Dictionary:
	return {"hour": hour, "minute": minute, "second": 0}


func _journal() -> Journal:
	return SampleTasks.journal(DayKey.shift(TODAY, -30))


func _evening(plan: Array) -> Array:
	return plan.filter(func(r): return r["id"] < Reminders.LOOT_ID)


func test_evening_reminders_for_a_week() -> void:
	var plan := Reminders.plan(PlayerState.new_game(), _journal(), NOW, _local(9), TODAY)
	var evening := _evening(plan)
	assert_eq(evening.size(), Reminders.DAYS_AHEAD)
	assert_eq(evening[0]["at"] - NOW, 11 * 3600, "8 PM today from 9 AM")
	assert_eq(evening[1]["at"] - evening[0]["at"], 86400)
	assert_eq(evening[0]["id"], Reminders.EVENING_ID)


func test_after_the_hour_starts_tomorrow() -> void:
	var plan := _evening(Reminders.plan(PlayerState.new_game(), _journal(), NOW, _local(21, 30), TODAY))
	assert_eq(plan.size(), Reminders.DAYS_AHEAD - 1)
	assert_eq(plan[0]["id"], Reminders.EVENING_ID + 1)
	assert_eq(plan[0]["at"] - NOW, 22 * 3600 + 1800, "8 PM tomorrow from 9:30 PM")


func test_hour_setting_moves_reminder() -> void:
	var s := PlayerState.new_game()
	s.settings["remind_hour"] = 22.0 # as loaded from JSON
	var plan := _evening(Reminders.plan(s, _journal(), NOW, _local(9), TODAY))
	assert_eq(plan[0]["at"] - NOW, 13 * 3600)


func test_tonight_counts_toward_chest() -> void:
	var j := _journal()
	assert_eq(Reminders.tonight_text(j, TODAY), "Nothing logged today yet. What did you get done?")
	var ids := j.tasks.keys()
	for i in 3:
		j.set_done(ids[i], TODAY, true, TODAY)
	assert_eq(Reminders.tonight_text(j, TODAY), "3 of 5 tasks logged. 2 more open the daily chest.")
	j.set_done(ids[3], TODAY, true, TODAY)
	assert_true(Reminders.tonight_text(j, TODAY).contains("1 more opens"))


func test_no_reminder_tonight_once_chest_earned() -> void:
	var j := _journal()
	var ids := j.tasks.keys()
	for i in Journal.DAILY_GOAL:
		j.set_done(ids[i], TODAY, true, TODAY)
	var plan := _evening(Reminders.plan(PlayerState.new_game(), j, NOW, _local(9), TODAY))
	assert_eq(plan[0]["id"], Reminders.EVENING_ID + 1, "today skipped")


func test_streak_at_risk_named() -> void:
	var j := _journal()
	var dogs := j.find_by_name("Let the dogs out")
	for back in range(1, 6):
		j.set_done(dogs, DayKey.shift(TODAY, -back), true, TODAY)
	assert_eq(Reminders.tonight_text(j, TODAY), "Keep your 5-day streak going: Let the dogs out.")
	j.set_done(dogs, TODAY, true, TODAY)
	assert_false(Reminders.tonight_text(j, TODAY).contains("streak"), "done today: not at risk")


func test_loot_reminder_at_offline_cap() -> void:
	var s := PlayerState.new_game()
	var loot := Reminders.plan(s, _journal(), NOW, _local(9), TODAY).filter(
		func(r): return r["id"] == Reminders.LOOT_ID)
	assert_eq(loot.size(), 1)
	assert_eq(loot[0]["at"] - NOW, int(Promotion.offline_hours(0) * 3600))


## What already waits in the sack brings the reminder sooner, and a full one brings none: he saw it as he left.
func test_loot_reminder_counts_what_waits() -> void:
	var s := PlayerState.new_game()
	s.settings["remind_evening"] = false
	Offline.gather(s, 3 * 3600.0)
	assert_eq(Reminders.plan(s, _journal(), NOW, _local(9), TODAY)[0]["at"] - NOW, int((Promotion.offline_hours(0) - 3.0) * 3600))
	Offline.gather(s, 99 * 3600.0)
	assert_eq(Reminders.plan(s, _journal(), NOW, _local(9), TODAY).size(), 0)


func test_reminders_can_be_turned_off() -> void:
	var s := PlayerState.new_game()
	s.settings["remind_evening"] = false
	s.settings["remind_loot"] = false
	assert_eq(Reminders.plan(s, _journal(), NOW, _local(9), TODAY).size(), 0)


func test_reminder_settings_saved() -> void:
	var s := PlayerState.new_game()
	s.settings["remind_hour"] = 21
	s.settings["remind_loot"] = false
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(int(back.settings["remind_hour"]), 21)
	assert_false(back.settings["remind_loot"])


func test_plan_ids_are_known() -> void:
	for r in Reminders.plan(PlayerState.new_game(), _journal(), NOW, _local(0), TODAY):
		assert_true(r["id"] in Reminders.all_ids())


func test_tonight_mentions_the_fireside_until_its_done() -> void:
	var j := _journal()
	var s := PlayerState.new_game()
	assert_true(_evening(Reminders.plan(s, j, NOW, _local(9), TODAY))[0]["body"].ends_with("Last Light is waiting, too."))
	j.add_fireside(TODAY, {}, "")
	assert_false(_evening(Reminders.plan(s, j, NOW, _local(18), TODAY))[0]["body"].contains("Last Light"))

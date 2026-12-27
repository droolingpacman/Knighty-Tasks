extends SceneTree
## Balance check, not a test: simulates a year of a typical player, day by day.
## Run: godot --headless --script res://tests/sim_year.gd -- [seed] [days] [no_fireside] [skip=crystals] [quick]
## (skip=crystals or skip=hearts: he does none of the tasks that pay them, for what those tasks are worth.)
## (quick leaves out the live laps, for tuning)
##
## The model player:
## - plays ACTIVE_MINUTES a day (more on day 1); the rest of the day is two
##   offline gaps (night + day) that pay gold up to the offline cap
## - logs a typical set of ~7 real-life tasks a day (work on weekdays only)
##   and opens the daily chest
## - sits by the Fireside every evening
## - spends everything sensibly; boss fights and promotion trials run on the
##   real combat engine, waves and their chests use the DPS estimate (for speed)
##
## Each report day also runs LIVE_SECONDS of ordinary fighting on the real engine,
## on a copy of the player at their stage (it changes nothing in the year): how
## the live laps compare with the estimate, and how hard regular enemies hit.

const ACTIVE_MINUTES := 90
const FIRST_DAY_MINUTES := 180
const OFFLINE_GAPS_HOURS := [8.0, 14.5]
const LIVE_SECONDS := 300.0
const REPORT_DAYS := [1, 2, 3, 5, 7, 10, 14, 21, 30, 45, 60, 90, 120, 150, 180, 240, 300, 365]

var s := PlayerState.new_game()
var rng := RandomNumberGenerator.new()
var run_seed := 1
var spent_tech := 0
var spent_skill := 0
var last_fail_power := 0.0
var last_trial_fail_power := 0.0
var fights := {} ## "boss" / "trial" -> stage band (first stage of 50) -> [wins, seconds they took, lost to time, lost to blows]
var promoted_day := {}
var land_day := {} ## land id -> day the knight first came there
var grade_day := {} ## gear grade name -> first day the weapon reached it
var day_now := 1
var fails := {}
var exp_from := {"tasks": 0.0, "kills": 0.0, "favors": 0.0} ## EXP by source, for the task share.
var journal := Journal.new() ## Only counts logged tasks and chests, for Vesper's Favors.
var favors_done_day := 0
var level_day := {} ## report day -> hero level
var sets_for := 0 ## What the sets of skills were last chosen for.
var form_days := {} ## set -> Form -> [times it was the best pick of its row]
var typical := {} ## Advice.TYPICAL's upgrades -> what he had as he won each rank.
var rank_level := {} ## rank name -> hero level when it was won (for Promotion.RECOMMENDED_LEVEL)
## The typical task log's tiers (0 Small, 1 Medium, 2 Big), matching the currencies in _task_income.
const WEEKDAY_TIERS := [0, 0, 0, 0, 0, 0, 1, 1, 2]
const WEEKEND_TIERS := [0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	run_seed = int(args[0]) if args.size() > 0 else 1
	rng.seed = run_seed
	var days: int = int(args[1]) if args.size() > 1 else 365
	var t0 := Time.get_ticks_msec()
	for day in range(1, days + 1):
		day_now = day
		_task_income(day)
		var minutes := FIRST_DAY_MINUTES if day == 1 else ACTIVE_MINUTES
		for m in minutes:
			_spend()
			_play_minute(day)
			var land: String = Biomes.for_stage(s.stage)["id"]
			if not land_day.has(land):
				land_day[land] = day
		_spend()
		var st := Stats.compute(s)
		# The evening's Fireside: its pay, and two hours' rest at the start of the night.
		if not args.has("no_fireside"):
			_fireside(st)
		for gap in OFFLINE_GAPS_HOURS:
			s.gold += Combat.offline_gold(st, s.stage, gap * 3600.0, Promotion.offline_hours(s.rank))
			_gain(Combat.offline_exp(st, s.stage, gap * 3600.0, Promotion.offline_hours(s.rank)), "kills")
		level_day[day] = s.hero_level
		if day in REPORT_DAYS:
			_report(day)
			if not args.has("quick"):
				_live_fights(day)
	print("ranks reached on day: ", promoted_day)
	print("weapon grades on day: ", grade_day)
	print("lands reached on day: ", land_day)
	print("failures: ", fails)
	for kind in fights:
		for band in fights[kind]:
			var f: Array = fights[kind][band]
			print("%s fights, stages %d+: %d won in %.0fs on average, lost %d to time and %d to blows" % [kind, band, f[0], f[1] / maxi(f[0], 1), f[2], f[3]])
	print("hero level on day: ", level_day)
	print("hero level at promotion: ", rank_level)
	print("typical at promotion: ", typical)
	print("Forms picked: ", form_days)
	print("Vesper's Favors finished on day: ", favors_done_day)
	var total: float = exp_from["tasks"] + exp_from["kills"] + exp_from["favors"]
	print("EXP from tasks: %.0f%%" % (100.0 * exp_from["tasks"] / maxf(total, 1.0)))
	print("(simulated in %.1fs)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit()


func _task_income(day: int) -> void:
	var weekday := (day + 2) % 7 # day 1 = Wednesday
	var streak := minf(1.0 + 0.02 * (day - 1), 1.5)
	var inc := {"hearts": 4, "ingots": 18, "crystals": 8, "stars": 6, "scrolls": 0}
	if weekday in [1, 2, 3, 4, 5]:
		inc["scrolls"] = 16
	else:
		inc["ingots"] += 18
		inc["stars"] += 6
	for k in inc:
		if not OS.get_cmdline_user_args().has("skip=" + k):
			s.currencies[k] += int(round(inc[k] * streak))
	var tiers: Array = WEEKDAY_TIERS if weekday in [1, 2, 3, 4, 5] else WEEKEND_TIERS
	for tier in tiers:
		_gain(HeroLevel.task_exp(s, tier) * Stats.compute(s)["exp_find"], "tasks")
	journal.logs["day%d" % day] = range(tiers.size())
	journal.paid["day%d" % day] = range(tiers.size())
	journal.chests["day%d" % day] = true
	# Daily chest.
	for k in Journal.CHEST_REWARD:
		s.currencies[k] += Journal.CHEST_REWARD[k]
	s.gold += Combat.offline_gold(Stats.compute(s), s.stage, Journal.CHEST_GOLD_MINUTES * 60.0)
	_gain(HeroLevel.chest_exp(s) * Stats.compute(s)["exp_find"], "tasks")


func _fireside(st: Dictionary) -> void:
	for k in Fireside.reward():
		s.currencies[k] += Fireside.reward()[k]
	var rest := Fireside.REST_SECONDS * Fireside.REST_BONUS
	s.gold += Combat.offline_gold(st, s.stage, rest)
	_gain(Combat.offline_exp(st, s.stage, rest), "tasks")


func _gain(amount: float, source: String) -> void:
	exp_from[source] += amount
	HeroLevel.add_exp(s, amount)


func _play_minute(day: int) -> void:
	var st := Stats.compute(s)
	if Promotion.can_attempt(s) and st["power"] > last_trial_fail_power * 1.05:
		_trial(day)
		return
	if st["power"] > last_fail_power * 1.03:
		_boss()
	else:
		_farm_minute(st) # stuck: farm the stage for gold


## A minute of laps on the current stage: waves and their chests.
func _farm_minute(st: Dictionary) -> void:
	var paid := 60.0 * Combat.farm_rate(st, s.stage)
	s.gold += paid * Balance.enemy_gold(s.stage) * st["gold_find"]
	_gain(paid * Balance.kill_exp(s.stage) * st["exp_find"], "kills")


## Notes how a boss fight or a Trial at `stage` ended, for the report.
func _note_fight(kind: String, stage: int, how: String, seconds := 0.0) -> void:
	var band: Array = fights.get_or_add(kind, {}).get_or_add(stage / 50 * 50, [0, 0.0, 0, 0])
	match how:
		"won":
			band[0] += 1
			band[1] += seconds
		"time": band[2] += 1
		"defeat": band[3] += 1


func _boss() -> void:
	var at := s.stage
	var c := Combat.new(Stats.compute(s))
	c.request_boss() # the player taps Challenge as soon as the knight may be strong enough
	for i in 500:
		for e in c.step(0.1, s, rng):
			if e["type"] == "kill":
				exp_from["kills"] += e.get("exp", 0.0) # Combat already added it to the save
			if e["type"] == "stage_clear":
				_note_fight("boss", at, "won", i * 0.1)
				last_fail_power = 0.0
				return
			if e["type"] == "boss_failed":
				_note_fight("boss", at, e["reason"])
				var key: String = "boss_" + e["reason"]
				fails[key] = fails.get(key, 0) + 1
				last_fail_power = Stats.compute(s)["power"]
				return


func _trial(day: int) -> void:
	var at := Promotion.required_stage(s.rank + 1)
	var c := Combat.new(Stats.compute(s))
	c.request_trial()
	for i in 700: # its entrance too
		for e in c.step(0.1, s, rng):
			if e["type"] == "promoted":
				_note_fight("trial", at, "won", i * 0.1)
				promoted_day[Promotion.name_of(s.rank)] = day
				rank_level[Promotion.name_of(s.rank)] = s.hero_level
				for what in Advice.TYPICAL:
					typical.get_or_add(what, []).append(Advice.amount(s, what))
				last_trial_fail_power = 0.0
				return
			if e["type"] == "trial_failed":
				_note_fight("trial", at, e["reason"])
				var key: String = "trial_" + e["reason"]
				fails[key] = fails.get(key, 0) + 1
				last_trial_fail_power = Stats.compute(s)["power"]
				return


func _spend() -> void:
	# Vesper's Favors: claim every step that's done.
	var reward := VesperFavors.claim(s, journal)
	while not reward.is_empty():
		_gain(reward["exp"] * Stats.compute(s)["exp_find"], "favors")
		if VesperFavors.is_finished(s):
			favors_done_day = day_now
		reward = VesperFavors.claim(s, journal)
	# Gold: growth stats, cheapest first (ATK/HP weighted as more useful).
	var bought := true
	while bought:
		bought = false
		var best := ""
		var best_cost := INF
		for stat in Balance.GROWTH_ORDER:
			if Growth.is_maxed(s, stat):
				continue
			var w := 1.0 if stat in ["atk", "hp"] else 2.5
			var c := Growth.cost(s, stat) * w
			if c < best_cost:
				best_cost = c
				best = stat
		if best != "" and Growth.buy(s, best, 1) > 0:
			bought = true
	# The Shop's free pull, one a day, going round the banners.
	Shop.pull_free(s, Shop.BANNERS[day_now % Shop.BANNERS.size()], DayKey.shift("2026-01-01", day_now), rng)
	# Stars: gear summons, spread over the three banners.
	while s.currencies["stars"] >= 3:
		for b in ["weapon", "armor", "accessory"]:
			Armory.summon(s, b, 1, rng)
	# Merge upward (new higher ranks auto-equip, as with the game's default
	# setting). From Abyssal on, where merging up is slow, leftover copies of
	# the equipped item awaken it.
	for slot in GearDB.SLOTS:
		Armory.merge_all(s, slot)
		var eq: int = s.equipped[slot]
		while eq >= 0 and Balance.grade_of(eq) >= 5 and Armory.awaken(s, slot, eq):
			pass
	if s.equipped["weapon"] >= 0:
		var gname := GearDB.grade_name(s.equipped["weapon"])
		if not grade_day.has(gname):
			grade_day[gname] = day_now
	# Ingots: enhance the cheapest equipped item.
	var progress := true
	while progress:
		progress = false
		var best_slot := ""
		var best_cost := INF
		for slot in GearDB.SLOTS:
			var r: int = s.equipped[slot]
			if r >= 0 and Armory.can_enhance(s, slot, r):
				var c := Balance.enhance_cost(r, s.items[GearDB.item_id(slot, r)]["level"])
				if c < best_cost:
					best_cost = c
					best_slot = slot
		if best_slot != "":
			progress = Armory.enhance(s, best_slot, s.equipped[best_slot])
	# Scrolls: alternate between skill summons and techniques.
	progress = true
	while progress:
		progress = false
		var tech := _cheapest_technique()
		if tech != "" and spent_tech <= spent_skill:
			if Techniques.can_buy(s, tech): # or he saves up for it
				spent_tech += Techniques.cost(s, tech)
				progress = Techniques.buy(s, tech)
		elif s.currencies["scrolls"] >= SkillBook.SUMMON_COST:
			spent_skill += SkillBook.SUMMON_COST
			progress = not SkillBook.summon(s, 1, rng).is_empty()
	SkillBook.level_all(s)
	SkillBook.fuse_all(s, rng)
	_equip_sets()
	# Hero level points: two in Might for each in Fortitude.
	while HeroLevel.points_free(s) > 0:
		HeroLevel.spend(s, "fortitude" if s.attributes["might"] >= 2 * (s.attributes["fortitude"] + 1) else "might")
	# Hearts and Crystals: the drill that's furthest behind.
	for currency in Training.GROUPS:
		var drills := Training.paid_with(currency)
		while Training.train(s, drills.reduce(func(a, b): return b if s.training[b] < s.training[a] else a)):
			pass


## Equip best for both sets, when his skills have changed and once a day (it's slow to work out every minute).
func _equip_sets() -> void:
	var now := hash([day_now, s.skills, SkillBook.open_slots(s), s.rank])
	if now != sets_for:
		sets_for = now
		SkillBook.equip_best(s)
		SkillBook.equip_best(s, true)
		_pick_forms()


## In each open row, the Form each set is worth most with.
func _pick_forms() -> void:
	for boss in [false, true]:
		for row in Techniques.ROWS.size():
			var best := ""
			var most := -1.0
			for id in Forms.ids_in_row(row):
				if not Forms.pick(s, id, boss):
					break
				var worth := SkillBook.set_worth(s, Stats.compute(s), SkillBook.active(s, boss), boss)
				if worth > most:
					most = worth
					best = id
			if best != "":
				Forms.pick(s, best, boss)
				form_days.get_or_add("bosses" if boss else "farming", {}).get_or_add(best, [0])[0] += 1


func _cheapest_technique() -> String:
	var best := ""
	var best_cost := INF
	for id in Techniques.LIST:
		if Techniques.row_open(s, Techniques.LIST[id]["row"]) and not Techniques.is_maxed(s, id):
			var c := Techniques.cost(s, id)
			if c < best_cost:
				best_cost = c
				best = id
	return best


## Ordinary fighting on the real engine: how long a lap takes (and the estimate's), by the pay it brings in, kills
## a minute, the share of the time he stands still, blows he takes per wave, his lowest HP and how often he falls.
func _live_fights(day: int) -> void:
	var copy := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	copy.settings["auto_boss"] = false
	copy.waves = 0
	copy.lap_done = false
	var st := Stats.compute(copy)
	var c := Combat.new(st)
	var fight_rng := RandomNumberGenerator.new()
	fight_rng.seed = day + 1000 * run_seed # its own stream, so the year itself is unchanged
	var paid := 0.0
	var waves := 0
	var stood := 0.0
	var kills := 0
	var blows := 0
	var deaths := 0
	var low := 1.0
	var dt := 1.0 / 60.0
	for i in int(LIVE_SECONDS / dt):
		for e in c.step(dt, copy, fight_rng):
			match e["type"]:
				"kill":
					kills += 1
					paid += e["exp"]
				"chest_opened": paid += e["exp"]
				"wave_cleared": waves += 1
				"hero_hit": blows += 1
				"hero_died": deaths += 1
		if not c.running:
			stood += dt
		if c.dead_timer <= 0.0:
			low = minf(low, c.hero_hp / st["hp"])
	var lap_exp: float = (Balance.WAVES + Balance.CHEST_WAVES) * Balance.wave_pay(copy.stage) * Balance.kill_exp(copy.stage) * st["exp_find"]
	print("        live: lap %.0fs (estimate %.0fs) | waves of %d | %.0f kills/min | stands %d%% | %.2f blows taken per wave | lowest HP %d%% | fell %d times" % [
		LIVE_SECONDS * lap_exp / maxf(paid, 0.001), Combat.seconds_per_lap(st, copy.stage), Balance.wave_size(copy.stage),
		kills * 60.0 / LIVE_SECONDS, roundi(100.0 * stood / LIVE_SECONDS), float(blows) / maxi(waves, 1), roundi(low * 100.0), deaths])
	if OS.get_cmdline_user_args().has("detail"):
		print("        a kill's health is %.2f swings, %.2fs of his damage | %.2f swings a second | skills %s" % [
			Balance.enemy_hp(copy.stage) / Stats.avg_hit(st), Balance.enemy_hp(copy.stage) / st["dps"], st["atk_speed"],
			", ".join(st["skills"].map(func(sk): return "%s %d" % [sk["id"], sk["level"]]))])


func _report(day: int) -> void:
	var st := Stats.compute(s)
	var best_skill := ""
	var best_grade := -1
	for id in s.skills:
		if SkillDB.SKILLS[id]["grade"] > best_grade:
			best_grade = SkillDB.SKILLS[id]["grade"]
			best_skill = "%s L%d" % [SkillDB.SKILLS[id]["name"], s.skills[id]["level"]]
	print("day %3d | stage %-6s | Lv %-4d | %-14s | weapon %-26s | skill %-18s | tech %3d | train %d/%d | power %s" % [
		day, Balance.stage_name(s.stage), s.hero_level, Promotion.name_of(s.rank),
		GearDB.full_name("weapon", s.equipped["weapon"]), best_skill, Techniques.total_levels(s),
		s.training["power"], s.training["vitality"], Stats.short(st["power"])])

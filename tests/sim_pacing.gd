extends SceneTree
## Balance check, not a test: simulates a player who spends everything optimally.
## Run: godot --headless --script res://tests/sim_pacing.gd -- <seed>
## Prints stage, gold, power and best weapon at 10 min, 30 min, 1 h and 3 h.
func _initialize():
	var s := PlayerState.new_game()
	var c := Combat.new(Stats.compute(s))
	var rng := RandomNumberGenerator.new(); rng.seed = int(OS.get_cmdline_user_args()[0])
	var t := 0.0
	var marks := [600, 1800, 3600, 10800]
	var mi := 0
	var dt := 1.0/10.0
	while mi < marks.size():
		c.step(dt, s, rng); t += dt
		if int(t*10) % 50 == 0:
			# spend gold on the cheapest useful stat (atk/hp alternate)
			var bought := true
			while bought:
				bought = false
				var best := ""
				var best_cost := INF
				for st in ["atk", "hp", "regen", "crit_rate", "crit_dmg", "atk_speed"]:
					if Growth.is_maxed(s, st): continue
					var w := 1.0 if st in ["atk","hp"] else 2.5
					var cost := Growth.cost(s, st) * w
					if cost < best_cost: best_cost = cost; best = st
				if Growth.buy(s, best, 1) > 0: bought = true
			for b in ["weapon", "armor", "accessory"]:
				var n: int = s.currencies["stars"] / 3
				if n > 0: Armory.summon(s, b, n, rng)
			for sl in GearDB.SLOTS:
				Armory.merge_all(s, sl)
			Armory.equip_best(s)
			var progress := true
			while progress:
				progress = false
				for sl in GearDB.SLOTS:
					if s.equipped[sl] >= 0 and Armory.enhance(s, sl, s.equipped[sl]): progress = true
			c.set_stats(Stats.compute(s))
		if t >= marks[mi]:
			var w: String = GearDB.full_name("weapon", s.equipped["weapon"]) if s.equipped["weapon"] >= 0 else "-"
			print("%5ds stage %s gold %s power %s stars %d | %s" % [marks[mi], Balance.stage_name(s.stage), Stats.short(s.gold), Stats.short(Stats.compute(s)["power"]), s.currencies["stars"], w])
			mi += 1
	quit()

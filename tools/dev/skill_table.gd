extends SceneTree
## Prints every skill's worth on one scale (SkillDB.value: single-target % ATK a
## second at Lv 1 and Lv 30) against its grade's budget, and each grade's step.
## Run: godot --headless --script res://tools/dev/skill_table.gd


func _init() -> void:
	print("%-15s %-9s %-8s %8s %8s %8s %6s" % ["skill", "grade", "kind", "budget", "Lv1", "Lv30", "ratio"])
	var best_prev := 0.0
	for g in SkillDB.MAX_GRADE + 1:
		var best := 0.0
		for id in SkillDB.ids_by_grade():
			if SkillDB.SKILLS[id]["grade"] != g:
				continue
			var s: Dictionary = SkillDB.SKILLS[id]
			var v := SkillDB.value(id)
			var kind: String = s["kind"] if s["kind"] != "passive" else s["trigger"]
			if v <= 0.0:
				print("%-15s %-9s %-8s %8s %8s %8s %6s" % [s["name"], Balance.GRADES[g], kind, "-", "-", "-", "-"])
				continue
			best = maxf(best, v)
			print("%-15s %-9s %-8s %8.0f %8.0f %8.0f %6.2f" % [s["name"], Balance.GRADES[g], kind,
				SkillDB.budget(g), v, SkillDB.value(id, SkillDB.MAX_LEVEL), v / SkillDB.budget(g)])
		if best_prev > 0.0:
			print("  step from the grade below: x%.2f" % (best / best_prev))
		best_prev = best
	quit()

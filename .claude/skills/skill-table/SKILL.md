---
name: skill-table
description: Print every skill's damage worth against its grade's budget. Use after changing a skill's power, cooldown, hits or second effect, or adding a skill.
---
Run `godot --headless --script res://tools/dev/skill_table.gd`. Each row is one skill's worth in
single-target % ATK a second (`SkillDB.value`, Lv 1 and Lv 30), its grade's budget (`SkillDB.budget`) and
the ratio; under each grade, the step from the grade below. `test_skill_balance.gd` fails when a ratio
leaves `SkillDB.BUDGET_RANGE` or a grade's best skill is under ×1.3 the grade below's.

The assumptions behind the scale (area hits per enemy, what a buff's +1% is worth, swing rate) are the
constants under `## --- Balance` in `scripts/systems/skill_db.gd`. Change a skill's numbers to fit the
budget, not the scale to fit a skill. After a change, check pacing with `/sim-year`, and describe the new
numbers in SKILLS_AND_PROMOTIONS.

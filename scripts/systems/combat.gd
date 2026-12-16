class_name Combat
extends RefCounted
## The battle simulation, with no graphics. The battle view calls step() every
## frame and turns the returned events into animations, numbers and sounds.
##
## Positions are in art pixels, measured from the hero (hero is at x = 0,
## enemies approach from positive x).

const RUN_SPEED := 25.0 ## How fast the world scrolls while the hero runs.
const ENEMY_WALK := 8.0 ## Enemies' own walking speed toward the hero.
const SPAWN_X := 185.0 ## Where new enemies appear (just off the right edge).
const ATTACK_RANGE := 32.0 ## Melee distance.
const SPACING := 34.0 ## Gap between queued enemies.
const MAX_ALIVE := 3
const ENEMY_ATTACK_INTERVAL := 1.3
const BOSS_ATTACK_INTERVAL := 1.0
const RESPAWN_TIME := 2.0
const KINDS := ["ghoul", "wraith"]

var stats := {} ## Hero stats from Stats.compute().
var hero_hp := 0.0
var enemies: Array[Dictionary] = [] ## Sorted by x, nearest first.
var running := true ## True while the hero is running (no enemy in range).
var distance := 0.0 ## Total distance run, for scrolling the background.
var boss_active := false
var boss_timer := 0.0
var farming := false ## True after a failed boss when auto-boss is off.
var dead_timer := 0.0 ## > 0 while the hero is down.

var _attack_cd := 0.0
var _next_id := 1
var _boss_requested := false


func _init(hero_stats: Dictionary) -> void:
	stats = hero_stats
	hero_hp = stats["hp"]


## Call when the hero's stats change (upgrades, gear). Keeps the same HP fraction.
func set_stats(new_stats: Dictionary) -> void:
	var ratio := hero_hp / maxf(stats["hp"], 1.0)
	stats = new_stats
	hero_hp = clampf(ratio, 0.0, 1.0) * stats["hp"]


## Player tapped "Challenge boss" while farming.
func request_boss() -> void:
	_boss_requested = true


func step(dt: float, state: PlayerState, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var events: Array[Dictionary] = []

	if dead_timer > 0.0:
		dead_timer -= dt
		if dead_timer <= 0.0:
			hero_hp = stats["hp"]
			events.append({"type": "hero_revived"})
		return events

	hero_hp = minf(stats["hp"], hero_hp + stats["regen"] * dt)
	_spawn(state, rng, events)
	_move(dt)

	var front: Dictionary = enemies[0] if not enemies.is_empty() else {}
	if running:
		_attack_cd = minf(_attack_cd, 0.15) # strike soon after reaching an enemy
	else:
		_hero_attacks(dt, front, state, rng, events)
		if not enemies.is_empty() and enemies[0] == front:
			_enemy_attacks(dt, front, state, events)

	if boss_active:
		boss_timer -= dt
		if boss_timer <= 0.0:
			_fail_boss(state, events, "time")
	return events


func _spawn(state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if boss_active:
		return
	var needed := Balance.KILLS_PER_STAGE - state.kills
	var ready_for_boss := not farming and needed <= 0
	if ready_for_boss or (farming and _boss_requested):
		if enemies.is_empty():
			_spawn_boss(state, events)
		return
	if enemies.size() >= MAX_ALIVE or (not farming and enemies.size() >= needed):
		return
	if not enemies.is_empty() and enemies[-1]["x"] > SPAWN_X - SPACING:
		return
	var st := state.stage
	enemies.append(_make_enemy(KINDS[rng.randi() % KINDS.size()], Balance.enemy_hp(st),
		Balance.enemy_atk(st), Balance.enemy_gold(st), false))


func _spawn_boss(state: PlayerState, events: Array[Dictionary]) -> void:
	var st := state.stage
	var boss := _make_enemy(KINDS[st % KINDS.size()], Balance.enemy_hp(st) * Balance.BOSS_HP_MULT,
		Balance.enemy_atk(st) * Balance.BOSS_ATK_MULT, Balance.enemy_gold(st) * Balance.BOSS_GOLD_MULT, true)
	enemies.append(boss)
	boss_active = true
	boss_timer = Balance.BOSS_TIME
	_boss_requested = false
	farming = false
	events.append({"type": "boss_spawned", "enemy": boss["id"]})


func _make_enemy(kind: String, hp: float, atk: float, gold: float, boss: bool) -> Dictionary:
	var e := {
		"id": _next_id, "kind": kind, "x": SPAWN_X, "hp": hp, "max_hp": hp,
		"atk": atk, "gold": gold, "boss": boss,
		"attack_cd": BOSS_ATTACK_INTERVAL if boss else ENEMY_ATTACK_INTERVAL,
	}
	_next_id += 1
	return e


func _move(dt: float) -> void:
	running = enemies.is_empty() or enemies[0]["x"] > ATTACK_RANGE
	var scroll := RUN_SPEED * dt if running else 0.0
	distance += scroll
	for i in enemies.size():
		var e := enemies[i]
		e["x"] -= scroll + ENEMY_WALK * dt
		var min_x: float = ATTACK_RANGE if i == 0 else enemies[i - 1]["x"] + SPACING * 0.85
		e["x"] = maxf(e["x"], min_x)


func _hero_attacks(dt: float, front: Dictionary, state: PlayerState, rng: RandomNumberGenerator,
		events: Array[Dictionary]) -> void:
	_attack_cd -= dt
	if _attack_cd > 0.0:
		return
	_attack_cd += 1.0 / stats["atk_speed"]
	var crit: bool = rng.randf() < stats["crit_rate"]
	var dmg: float = stats["atk"] * (stats["crit_dmg"] if crit else 1.0)
	front["hp"] -= dmg
	events.append({"type": "hit", "enemy": front["id"], "dmg": dmg, "crit": crit})
	if front["hp"] <= 0.0:
		_kill(front, state, events)


func _kill(enemy: Dictionary, state: PlayerState, events: Array[Dictionary]) -> void:
	enemies.erase(enemy)
	var gold: float = enemy["gold"] * stats["gold_find"]
	state.gold += gold
	events.append({"type": "kill", "enemy": enemy["id"], "gold": gold, "boss": enemy["boss"]})
	if enemy["boss"]:
		boss_active = false
		var reward := {}
		if state.stage >= state.best_stage:
			reward = Balance.first_clear_reward(state.stage)
			for key in reward:
				state.currencies[key] += reward[key]
		state.stage += 1
		state.best_stage = maxi(state.best_stage, state.stage)
		state.kills = 0
		events.append({"type": "stage_clear", "stage": state.stage, "reward": reward})
	elif not farming:
		state.kills = mini(state.kills + 1, Balance.KILLS_PER_STAGE)


func _enemy_attacks(dt: float, enemy: Dictionary, state: PlayerState, events: Array[Dictionary]) -> void:
	enemy["attack_cd"] -= dt
	if enemy["attack_cd"] > 0.0:
		return
	enemy["attack_cd"] += BOSS_ATTACK_INTERVAL if enemy["boss"] else ENEMY_ATTACK_INTERVAL
	hero_hp -= enemy["atk"]
	events.append({"type": "hero_hit", "enemy": enemy["id"], "dmg": enemy["atk"]})
	if hero_hp <= 0.0:
		hero_hp = 0.0
		dead_timer = RESPAWN_TIME
		events.append({"type": "hero_died"})
		if boss_active:
			_fail_boss(state, events, "defeat")
		enemies.clear()


func _fail_boss(state: PlayerState, events: Array[Dictionary], reason: String) -> void:
	boss_active = false
	enemies = enemies.filter(func(e): return not e["boss"])
	if state.settings.get("auto_boss", true):
		state.kills = 0 # earn another attempt
	else:
		farming = true
	events.append({"type": "boss_failed", "reason": reason})


## Seconds to defeat one normal enemy on `stage` (including walking to it).
static func seconds_per_kill(hero_stats: Dictionary, stage: int) -> float:
	var avg_hit: float = hero_stats["atk"] * (1.0 + hero_stats["crit_rate"] * (hero_stats["crit_dmg"] - 1.0))
	var hits := ceilf(Balance.enemy_hp(stage) / maxf(avg_hit, 0.001))
	return hits / hero_stats["atk_speed"] + SPACING / (RUN_SPEED + ENEMY_WALK)


## Gold earned while away, farming the current stage. Capped at OFFLINE_CAP_HOURS.
static func offline_gold(hero_stats: Dictionary, stage: int, seconds: float) -> float:
	var t := clampf(seconds, 0.0, Balance.OFFLINE_CAP_HOURS * 3600.0)
	var per_kill: float = Balance.enemy_gold(stage) * hero_stats["gold_find"]
	return floor(t / seconds_per_kill(hero_stats, stage) * per_kill)

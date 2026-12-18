class_name Combat
extends RefCounted
## The battle simulation, with no graphics. The battle view calls step() every
## frame and turns the returned events into animations, numbers and sounds.
##
## Positions are in art pixels, measured from the hero (hero is at x = 0,
## enemies approach from positive x).
##
## Enemies come in packs of 2-3, one enemy every SPAWN_GAP seconds on average.
## The hero's attacks are swings: a "swing" event starts one and its "hit"
## comes a wind-up later, so the drawn slash lands with the damage. He runs
## straight through enemies that one hit kills, and stops only for tougher
## ones. A boss or the Trial rival he charges to meet, and stops only when it
## is in reach.
##
## Events: swing, hit, kill, stage_clear, hero_hit, hero_died, hero_revived,
## boss_spawned, boss_failed, skill, heal, buff_end, trial_spawned,
## promoted, trial_failed, level_up.

const RUN_SPEED := 60.0 ## How fast the world scrolls while the hero runs.
const ENEMY_WALK := 40.0 ## Enemies' own speed toward the hero.
const BOSS_WALK := 33.0 ## Bosses and the Trial rival stride in slowly while the hero charges to meet them.
const SPAWN_X := 185.0 ## Where new enemies appear (just off the right edge).
const ATTACK_RANGE := 32.0 ## Melee distance.
const SPACING := 34.0 ## Gap between queued enemies.
const SPAWN_GAP := 2.5 ## Average seconds per new enemy: a pack of N comes N x this after the last.
const PACK := [2, 3] ## Fewest and most enemies in a pack.
const SWING_WINDUP := 0.1 ## Seconds from the start of a swing to its hit.
const WINDUP_SHARE := 0.3 ## Fast attacks shorten the wind-up to this share of the time between swings.
const MAX_ALIVE := 3
const ENEMY_ATTACK_INTERVAL := 1.3
const ENEMY_FIRST_STRIKE := 0.5 ## Seconds from reaching the knight to an ordinary enemy's first blow.
const BOSS_ATTACK_INTERVAL := 1.0
const RESPAWN_TIME := 2.0
const KINDS := ["ghoul", "wraith"]
const HEAL_BELOW := 0.6 ## Healing skills wait until HP drops below this fraction.

var stats := {} ## Hero stats from Stats.compute().
var hero_hp := 0.0
var enemies: Array[Dictionary] = [] ## Sorted by x, nearest first.
var running := true ## True while the hero is running (no enemy in range).
var distance := 0.0 ## Total distance run, for scrolling the background.
var boss_active := false
var boss_timer := 0.0
var dead_timer := 0.0 ## > 0 while the hero is down.
var trial_active := false ## Promotion trial duel in progress.
var trial_timer := 0.0
var skills: Array[Dictionary] = [] ## [{"id", "level", "cd"}] equipped skills and their cooldowns.
var buffs: Array[Dictionary] = [] ## [{"id", "stat", "value", "time"}] active buffs.
var swing := {} ## The swing under way: {"enemy": id, "time": seconds until it hits}, or empty.

var _attack_cd := 0.0
var _spawn_cd := 0.0
var _next_id := 1
var _boss_requested := false
var _trial_requested := false


func _init(hero_stats: Dictionary) -> void:
	stats = hero_stats
	hero_hp = stats["hp"]
	_sync_skills()


## Call when the hero's stats change (upgrades, gear, skills). Keeps the same HP fraction.
func set_stats(new_stats: Dictionary) -> void:
	var ratio := hero_hp / maxf(stats["hp"], 1.0)
	stats = new_stats
	hero_hp = clampf(ratio, 0.0, 1.0) * stats["hp"]
	_sync_skills()


## Rebuilds the skill list from stats["skills"], keeping cooldowns of skills that stay equipped.
func _sync_skills() -> void:
	var old := {}
	for sk in skills:
		old[sk["id"]] = sk["cd"]
	skills.clear()
	for sk in stats.get("skills", []):
		var cd: float = old.get(sk["id"], _cooldown(sk["id"]) * 0.5) # new skills come half charged
		skills.append({"id": sk["id"], "level": sk["level"], "cd": cd})


func _cooldown(id: String) -> float:
	return SkillDB.info(id)["cooldown"] * (1.0 - stats.get("cdr", 0.0))


## Player tapped "Challenge boss": the boss comes once the stage's kills are done.
func request_boss() -> void:
	_boss_requested = true


## True when the stage's kills are done and the boss waits for the player's
## tap (with auto-boss on, it comes by itself).
func can_challenge(state: PlayerState) -> bool:
	return state.kills >= Balance.KILLS_PER_STAGE and not boss_active and not trial_active \
		and not _boss_requested and not state.settings.get("auto_boss", false)


## Moves the knight to any stage reached so far (cleared stages and the next
## one). Starts the stage afresh; a boss fight in progress is dropped. Refused
## during a promotion trial. Returns whether the knight moved.
func go_to_stage(state: PlayerState, stage: int) -> bool:
	if trial_active or stage < 0 or stage > state.best_stage:
		return false
	if stage == state.stage:
		return true
	state.stage = stage
	state.kills = 0
	enemies.clear()
	swing = {}
	_spawn_cd = 0.0
	boss_active = false
	boss_timer = 0.0
	_boss_requested = false
	return true


## Player tapped "Begin trial": the next spawn is the rival knight.
func request_trial() -> void:
	_trial_requested = true


func step(dt: float, state: PlayerState, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var events: Array[Dictionary] = []

	if dead_timer > 0.0:
		dead_timer -= dt
		if dead_timer <= 0.0:
			hero_hp = stats["hp"]
			_spawn_cd = 0.0 # the road was cleared: send the next pack at once
			events.append({"type": "hero_revived"})
		return events

	hero_hp = minf(stats["hp"], hero_hp + stats["regen"] * dt)
	_tick_buffs(dt, events)
	for sk in skills:
		sk["cd"] -= dt # cooldowns run even while walking between fights
	_attack_cd -= dt
	_spawn_cd -= dt
	_spawn(state, rng, events)
	_move(dt)

	if not enemies.is_empty() and enemies[0]["x"] <= _reach(enemies[0]):
		_cast_skills(state, rng, events)
	_hero_attacks(dt, state, rng, events)
	if not enemies.is_empty() and enemies[0]["x"] <= ATTACK_RANGE and not _runs_through(enemies[0]):
		_enemy_attacks(dt, enemies[0], state, events)

	if boss_active:
		boss_timer -= dt
		if boss_timer <= 0.0:
			_fail_boss(state, events, "time")
	if trial_active:
		trial_timer -= dt
		if trial_timer <= 0.0:
			_fail_trial(events, "time")
	return events


# --- Spawning ----------------------------------------------------------------

func _spawn(state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if boss_active or trial_active:
		return
	if _trial_requested and Promotion.can_attempt(state):
		enemies.clear()
		_spawn_trial(state, events)
		return
	_trial_requested = false
	var needed := Balance.KILLS_PER_STAGE - state.kills
	if needed <= 0 and (_boss_requested or state.settings.get("auto_boss", false)):
		if enemies.is_empty(): # let the last enemies fall first
			_spawn_boss(state, events)
		return
	# Until the kills are done, spawn just enough of them; after that keep farming.
	if enemies.size() >= MAX_ALIVE or (needed > 0 and enemies.size() >= needed):
		return
	if _spawn_cd > 0.0 or (not enemies.is_empty() and enemies[-1]["x"] > SPAWN_X - SPACING):
		return
	# A pack, lined up from the edge outward; smaller if the field or the stage has no room for it.
	var count := mini(rng.randi_range(PACK[0], PACK[1]), MAX_ALIVE - enemies.size())
	if needed > 0:
		count = mini(count, needed - enemies.size())
	_spawn_cd = SPAWN_GAP * count
	var st := state.stage
	for i in count:
		var e := _make_enemy(KINDS[rng.randi() % KINDS.size()], Balance.enemy_hp(st),
			Balance.enemy_atk(st), Balance.enemy_gold(st), false)
		e["x"] = SPAWN_X + i * SPACING
		enemies.append(e)


func _spawn_boss(state: PlayerState, events: Array[Dictionary]) -> void:
	var st := state.stage
	var boss := _make_enemy(KINDS[st % KINDS.size()], Balance.enemy_hp(st) * Balance.BOSS_HP_MULT,
		Balance.enemy_atk(st) * Balance.BOSS_ATK_MULT, Balance.enemy_gold(st) * Balance.BOSS_GOLD_MULT, true)
	enemies.append(boss)
	boss_active = true
	boss_timer = Balance.BOSS_TIME
	_boss_requested = false
	events.append({"type": "boss_spawned", "enemy": boss["id"]})


func _spawn_trial(state: PlayerState, events: Array[Dictionary]) -> void:
	var t := Promotion.trial_enemy(state.rank + 1)
	var rival := _make_enemy("rival", t["hp"], t["atk"], 0.0, false)
	rival["trial"] = true
	rival["attack_cd"] = BOSS_ATTACK_INTERVAL
	enemies.append(rival)
	trial_active = true
	trial_timer = Promotion.TRIAL_TIME
	_trial_requested = false
	hero_hp = stats["hp"] # start the duel fresh
	events.append({"type": "trial_spawned", "enemy": rival["id"], "rank": state.rank + 1})


func _make_enemy(kind: String, hp: float, atk: float, gold: float, boss: bool) -> Dictionary:
	var e := {
		"id": _next_id, "kind": kind, "x": SPAWN_X, "hp": hp, "max_hp": hp,
		"atk": atk, "gold": gold, "boss": boss, "trial": false,
		"attack_cd": BOSS_ATTACK_INTERVAL if boss else ENEMY_FIRST_STRIKE,
	}
	_next_id += 1
	return e


func _move(dt: float) -> void:
	running = enemies.is_empty() or enemies[0]["x"] > ATTACK_RANGE or _runs_through(enemies[0])
	var scroll := RUN_SPEED * dt if running else 0.0
	distance += scroll
	for i in enemies.size():
		var e := enemies[i]
		e["x"] -= scroll + _walk(e) * dt
		var min_x: float = ATTACK_RANGE if i == 0 else enemies[i - 1]["x"] + SPACING * 0.85
		e["x"] = maxf(e["x"], min_x)


# --- Hero offense -------------------------------------------------------------

func _buff_total(stat: String) -> float:
	var t := 0.0
	for b in buffs:
		if b["stat"] == stat:
			t += b["value"]
	return t


func _eff_atk() -> float:
	return stats["atk"] * (1.0 + _buff_total("atk"))


func _eff_crit_rate() -> float:
	return minf(stats["crit_rate"] + _buff_total("crit_rate"), 1.0)


func _roll_hit(mult: float, rng: RandomNumberGenerator) -> Array:
	var crit := rng.randf() < _eff_crit_rate()
	return [_eff_atk() * mult * (stats["crit_dmg"] if crit else 1.0), crit]


static func _walk(e: Dictionary) -> float:
	return BOSS_WALK if e["boss"] or e["trial"] else ENEMY_WALK


func _swing_interval() -> float:
	return 1.0 / (stats["atk_speed"] * (1.0 + _buff_total("atk_speed")))


## Seconds from the start of a swing to its hit.
func _windup() -> float:
	return minf(SWING_WINDUP, WINDUP_SHARE * _swing_interval())


## How close an enemy must be for a swing to start: where it will be in
## melee range by the time the blade lands.
func _reach(e: Dictionary) -> float:
	return ATTACK_RANGE + ((RUN_SPEED if running else 0.0) + _walk(e)) * _windup()


## True if the hero keeps running into this enemy: an ordinary enemy that one
## plain hit kills, with a swing at it under way or ready to start.
func _runs_through(e: Dictionary) -> bool:
	if e["boss"] or e["trial"] or e["hp"] > _eff_atk():
		return false
	return swing.get("enemy", -1) == e["id"] or (swing.is_empty() and _attack_cd <= 0.0)


## Lands the swing under way once its wind-up is over, or starts the next one
## when the front enemy will be in reach.
func _hero_attacks(dt: float, state: PlayerState, rng: RandomNumberGenerator,
		events: Array[Dictionary]) -> void:
	if not swing.is_empty():
		swing["time"] -= dt
		if swing["time"] > 0.0:
			return
		var id: int = swing["enemy"]
		swing = {}
		for e in enemies:
			if e["id"] == id: # gone if a skill got there first
				var hit := _roll_hit(1.0, rng)
				_damage(e, hit[0], hit[1], false, state, events)
				break
		# Fall through: with long steps (the year sim) the next swing may be due already.
	if enemies.is_empty() or enemies[0]["x"] > _reach(enemies[0]):
		_attack_cd = maxf(_attack_cd, 0.0) # no saving up swings between fights
		return
	if _attack_cd > 0.0:
		return
	_attack_cd += _swing_interval()
	var w := _windup()
	swing = {"enemy": enemies[0]["id"], "time": w}
	events.append({"type": "swing", "enemy": enemies[0]["id"], "windup": w})


func _damage(enemy: Dictionary, dmg: float, crit: bool, skill: bool, state: PlayerState,
		events: Array[Dictionary]) -> void:
	enemy["hp"] -= dmg
	events.append({"type": "hit", "enemy": enemy["id"], "dmg": dmg, "crit": crit, "skill": skill})
	if enemy["hp"] <= 0.0 and enemies.has(enemy):
		_kill(enemy, state, events)


func _cast_skills(state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	for sk in skills:
		if sk["cd"] > 0.0 or enemies.is_empty():
			continue
		var info := SkillDB.info(sk["id"])
		if info["kind"] == "heal" and hero_hp > stats["hp"] * HEAL_BELOW:
			continue
		sk["cd"] = _cooldown(sk["id"])
		var p := SkillDB.power(sk["id"], sk["level"]) / 100.0
		events.append({"type": "skill", "id": sk["id"]})
		match info["kind"]:
			"strike":
				var target: Dictionary = enemies[0]
				for i in info["hits"]:
					if not enemies.has(target):
						break
					var hit := _roll_hit(p * stats["skill_dmg"], rng)
					_damage(target, hit[0], hit[1], true, state, events)
			"aoe":
				for e in enemies.duplicate():
					if e["x"] < SPAWN_X:
						var hit := _roll_hit(p * stats["skill_dmg"], rng)
						_damage(e, hit[0], hit[1], true, state, events)
			"heal":
				var amount: float = stats["hp"] * p
				hero_hp = minf(stats["hp"], hero_hp + amount)
				events.append({"type": "heal", "amount": amount})
			"buff":
				buffs = buffs.filter(func(b): return b["id"] != sk["id"]) # recast refreshes
				buffs.append({"id": sk["id"], "stat": info["stat"], "value": p, "time": info["duration"]})


func _tick_buffs(dt: float, events: Array[Dictionary]) -> void:
	for b in buffs:
		b["time"] -= dt
	var expired := buffs.filter(func(b): return b["time"] <= 0.0)
	for b in expired:
		buffs.erase(b)
		events.append({"type": "buff_end", "id": b["id"]})


func _kill(enemy: Dictionary, state: PlayerState, events: Array[Dictionary]) -> void:
	enemies.erase(enemy)
	if enemy["trial"]:
		trial_active = false
		state.rank += 1
		events.append({"type": "kill", "enemy": enemy["id"], "gold": 0.0, "boss": false})
		events.append({"type": "promoted", "rank": state.rank})
		return
	var gold: float = enemy["gold"] * stats["gold_find"]
	state.gold += gold
	var exp_gain: float = Balance.kill_exp(state.stage) * (Balance.BOSS_EXP_MULT if enemy["boss"] else 1.0) \
		* stats.get("exp_find", 1.0)
	events.append({"type": "kill", "enemy": enemy["id"], "gold": gold, "exp": exp_gain, "boss": enemy["boss"]})
	var from_level := state.hero_level
	if HeroLevel.add_exp(state, exp_gain) > 0:
		events.append({"type": "level_up", "from": from_level, "level": state.hero_level})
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
	else:
		state.kills = mini(state.kills + 1, Balance.KILLS_PER_STAGE)


# --- Hero defense --------------------------------------------------------------

func _enemy_attacks(dt: float, enemy: Dictionary, state: PlayerState, events: Array[Dictionary]) -> void:
	enemy["attack_cd"] -= dt
	if enemy["attack_cd"] > 0.0:
		return
	enemy["attack_cd"] += BOSS_ATTACK_INTERVAL if (enemy["boss"] or enemy["trial"]) else ENEMY_ATTACK_INTERVAL
	hero_hp -= enemy["atk"]
	events.append({"type": "hero_hit", "enemy": enemy["id"], "dmg": enemy["atk"]})
	if hero_hp <= 0.0:
		hero_hp = 0.0
		dead_timer = RESPAWN_TIME
		buffs.clear()
		swing = {}
		events.append({"type": "hero_died"})
		if boss_active:
			_fail_boss(state, events, "defeat")
		if trial_active:
			_fail_trial(events, "defeat")
		enemies.clear()


func _fail_boss(state: PlayerState, events: Array[Dictionary], reason: String) -> void:
	boss_active = false
	enemies = enemies.filter(func(e): return not e["boss"])
	if state.settings.get("auto_boss", false):
		state.kills = 0 # earn another attempt
	# Otherwise the kills stay done: keep farming and challenge again when ready.
	events.append({"type": "boss_failed", "reason": reason})


func _fail_trial(events: Array[Dictionary], reason: String) -> void:
	trial_active = false
	enemies = enemies.filter(func(e): return not e["trial"])
	events.append({"type": "trial_failed", "reason": reason})


# --- Estimates (offline earnings, pacing) --------------------------------------

## Seconds per normal enemy on `stage`: the fight and the next enemy's walk
## up, but never less than the gap between spawns.
static func seconds_per_kill(hero_stats: Dictionary, stage: int) -> float:
	var interval: float = 1.0 / hero_stats["atk_speed"]
	var fight := maxf(Balance.enemy_hp(stage) / maxf(hero_stats["dps"], 0.001), interval)
	return maxf(SPAWN_GAP, fight + SPACING / (RUN_SPEED + ENEMY_WALK))


## Normal kills made while away, farming the current stage, capped at `cap_hours`.
static func offline_kills(hero_stats: Dictionary, stage: int, seconds: float,
		cap_hours := Balance.OFFLINE_CAP_HOURS) -> float:
	var t := clampf(seconds, 0.0, cap_hours * 3600.0)
	return t / seconds_per_kill(hero_stats, stage)


## Gold earned while away, farming the current stage, capped at `cap_hours`.
static func offline_gold(hero_stats: Dictionary, stage: int, seconds: float,
		cap_hours := Balance.OFFLINE_CAP_HOURS) -> float:
	return floor(offline_kills(hero_stats, stage, seconds, cap_hours) * Balance.enemy_gold(stage) * hero_stats["gold_find"])


## EXP earned while away, the same way as offline_gold.
static func offline_exp(hero_stats: Dictionary, stage: int, seconds: float,
		cap_hours := Balance.OFFLINE_CAP_HOURS) -> float:
	return floor(offline_kills(hero_stats, stage, seconds, cap_hours) * Balance.kill_exp(stage) * hero_stats["exp_find"])

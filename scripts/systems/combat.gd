class_name Combat
extends RefCounted
## The battle simulation, with no graphics. The battle view calls step() every
## frame and turns the returned events into animations, numbers and sounds.
##
## Positions are in art pixels, measured from the hero (hero is at x = 0,
## enemies ahead of him at positive x).
##
## A stage is played in laps: Balance.WAVES waves, then a treasure chest the
## knight opens, then a fade to black, and the next lap (the next stage after a
## boss falls). A wave is a line of enemies who stand and wait on the road,
## SPACING apart; he runs into it and cuts through, and the next one comes into
## sight once it's cleared. Balance.wave_size says how many there are, and
## the wave's health, blows and pay are shared among them. A boss fight or the
## Trial has the road to itself, with no chest: asking for one cuts in with a fade, and
## a lost one goes back to the wave he left.
## He's at full HP after each fade; skill cooldowns and buffs carry over. If he falls to a wave,
## what's left of it waits for him to get up.
## Each skill sees the enemies within its own reach (reach_px) and casts by kind: strikes and
## buffs wait for an enemy a plain blow won't kill, a boss or the Trial monster; area
## skills for 2+ enemies; the heal for low HP (SkillDB).
## The hero's attacks are swings: a "swing" event starts one and its "hit"
## comes a wind-up later, so the drawn slash lands with the damage. He runs
## straight through enemies that one hit kills, and stops only for tougher
## ones. Bosses and Trial monsters stride in, and he charges to meet them.
##
## Events: swing, hit, kill, wave_cleared, chest_spawned, chest_opened, run_reset, stage_clear, hero_hit, hero_died, hero_revived,
## boss_spawned, boss_failed, skill, dash, heal, status, buff_end, trial_spawned,
## promoted, trial_failed, level_up, fury and twist (a Trial monster's second phase), break (a special broken), thrown (he's thrown back).

const RUN_SPEED := 120.0 ## How fast he runs, in art px a second: half a screen. No stage, rank or gear changes it, only skills (run_speed, rush).
const BOSS_WALK := 33.0 ## Bosses and the Trial monster stride in slowly while the hero charges to meet them.
const SPAWN_X := 185.0 ## Where a boss or the first of a wave appears (just off the right edge).
const ATTACK_RANGE := 32.0 ## Melee distance.
const SPACING := 34.0 ## Gap between the enemies of a wave.
const SWING_WINDUP := 0.1 ## Seconds from the start of a swing to its hit.
const WINDUP_SHARE := 0.3 ## Fast attacks shorten the wind-up to this share of the time between swings.
const ENEMY_ATTACK_INTERVAL := 1.3
const ENEMY_FIRST_STRIKE := 0.5 ## Seconds from reaching the knight to an ordinary enemy's first blow.
const BOSS_ATTACK_INTERVAL := 1.0 ## A boss's or Trial monster's blows are this far apart on average: a little closer, with a longer gap before the special.
const SPAR_SECONDS := 15.0 ## A sparring fight lasts about this long without skills...
const SPAR_BLOW := 0.02 ## ...a blow takes this share of the knight's HP...
const SPAR_HIT := 0.1 ## ...and no hit of his takes more than this share of the monster's, so it lasts long enough to see.
const SPECIAL_EVERY := 3 ## Every so many blows a boss's or Trial monster's is its special attack.
const SPECIAL_MULT := 1.4 ## It hits this much harder; the others a little softer, so the average is the boss's attack.
const SPECIAL_WINDUP := 1.2 ## Seconds it winds up a special, for all to see. A big hit, a stun or a parry breaks it...
const SPECIAL_GAP := 1.4 ## ...and the seconds from the blow before it.
const STAGGER_TIME := 1.5 ## A broken special leaves it staggering this long, neither walking nor striking...
const STAGGER_VULN := 0.3 ## ...and taking this much more damage.
const INTRO_TIME := 3.0 ## Seconds a Trial monster's entrance takes. The fight, its timer and the cooldowns wait for it...
const INTRO_WALK := 1.7 ## ...as it comes in this long, and then roars...
const INTRO_X := 90.0 ## ...standing here.
const FURY_AT := 0.5 ## A Trial monster turns furious at this share of its health, which no blow takes it past...
const FURY_EVERY := 2 ## ...and from then on every second blow is its special. Its blows add up to the same.
const FURY_THROW := 34.0 ## Its roar throws him back this far at least, in art px...
const ROAR_TIME := 1.0 ## ...and it does nothing else this long.
const TWIST_LIFTED := 6.0 ## Seconds a broken special takes its twist away (Promotion.TWISTS).
const ECHO_GAP := 0.22 ## Seconds between the strikes of a special that strikes three times.
const THROW_TIME := 0.15 ## Seconds he's in the air when a special that lands throws him back.
const RESPAWN_TIME := 2.0
const HEAL_BELOW := 0.6 ## Healing skills cast below this HP fraction.
const SKILL_RANGE := 150.0 ## Skills reach enemies this close: well inside the screen (its edge is ~178).
const REACH_SLACK := 8.0 ## A reach covers this much more than its steps, so an enemy counts just before he gets to it.
const DASH_RECOVER := 0.25 ## Seconds after a dash before his next swing, for the thrust to be seen.
const BLOW_SOON := 0.3 ## A skill timed to stop a blow casts this many seconds before it lands...
const BLOW_WAIT := 3.0 ## ...or once it has waited this long beside a tough enemy.
const BUFF_WAIT := 4.0 ## A big hit waits up to this many seconds for a buff that raises it.
const CHARGE_USED := 0.75 ## Moonwell waits until this share of the cooldown it can take off would be used...
const CHARGE_WAIT := 5.0 ## ...or until it has waited this long in a fight.
const WOUND_BELOW := 0.7 ## Bloodrite waits until he has less than this share of his HP...
const WOUND_WAIT := 5.0 ## ...or until it has waited this long beside a tough enemy.
const PRICE_ABOVE := 0.5 ## AUTO pays HP for Abyssal Pact only above this share of it...
const PRICE_WAIT := 4.0 ## ...and holds it up to this many seconds for a big hit to be ready.
const STACK_WAIT := 1.5 ## A big hit waits for the last stack of a passive that raises it if it's this many seconds away or less.
const SUN_WAIT := 2.0 ## Area skills wait up to this many seconds for Black Sun to bunch a pack up.
const SUN_PULL := 220.0 ## Art px a second it drags enemies...
const SUN_GATHER := 0.5 ## ...so within this many seconds they're all there.
const SUN_LIFT := 0.45 ## Seconds he holds his weapon up to it.
const SUN_GAP := 10.0 ## Gap between the enemies it holds.
const SPREAD := 90.0 ## Art px a second enemies crowded together move apart.
const LEAD_WAIT := 4.0 ## Heartfire waits up to this many seconds for a buff or a big hit to go in before.
const WAVE_SPEED := 250.0 ## Art px a second a wave (Ember Wave) runs along the road.
const WAVE_START := 18.0 ## Where it starts, just ahead of him.
const CUT_GAP := 0.08 ## Seconds between the cuts of a strike that opens them one by one.
const PARRY_SLACK := 0.1 ## A parry this close to ready counts as ready, or a boss's specials, as far apart as its cooldown, would slip by.
const STACK_HOLD := 4.0 ## Seconds without landing a swing before a passive's stacks start to fade...
const STACK_FADE := 0.5 ## ...one every so many seconds.
const DOT_TICK := 0.5 ## Seconds between bleed and burn ticks.
const CLEAVE_REACH := ATTACK_RANGE + SPACING * 1.5 ## How far behind the target a cleaving swing reaches.
const ECHO_DELAY := 0.35 ## Seconds from a hit to its echo (the Form).
const CHEST_X := SPAWN_X + 4.0 ## Where the run's treasure chest appears: just off the right edge, so the road brings it in.
const RUN_LINGER := 0.5 ## Seconds from a run's end (chest opened, boss beaten) to the start of the fade.
const FADE_TIME := 0.7 ## The fade between runs: half out to black, then the reset, then half back in.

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
var skills: Array[Dictionary] = [] ## [{"id", "level", "cd"}] the skills that fight now and their cooldowns: the Farming set, or the Bosses set in a boss fight or Trial.
var resting: Array[Dictionary] = [] ## The other set's skills that aren't in this one. Their cooldowns run on.
var boss_set := false ## True while the Bosses set fights: from the black before the fight to the black after it.
var buffs: Array[Dictionary] = [] ## [{"id", "stat", "value", "time"}] active buffs.
var stacks := {} ## Skill id -> stacks its passive has built (SkillDB "stacks").
var swings_landed := 0 ## Swings landed so far, for "every Nth swing" passives.
var recover_time := 0.0 ## Seconds of healing left from a cast that heals over time (Second Wind)...
var recover_rate := 0.0 ## ...and the HP a second it gives.
var swing := {} ## The swing under way: {"enemy": id, "time": seconds until it hits}, or empty.
var raised := {} ## A slow blow under way (SkillDB "windup"): {"id", "enemy", "time": seconds until it lands, "mult"}, or empty.
var cuts := {} ## A draw whose cuts are still opening (SkillDB "beat"): {"id", "level", "mult", "enemies": ids in reach at the draw, "next": number of the next cut, "time": seconds until it}, or empty.
var wave := {} ## A wave on the road (SkillDB "rolls"): {"id", "level", "mult", "x": how far it has come, "hit": ids of those it has passed}, or empty.
var tear := {} ## A tear in the air (SkillDB "collapse"): {"id", "mult", "enemy", "x": where it hangs, "at": the distance run then, "time": seconds until it closes}, or empty.
var sun := {} ## A sun over the road (SkillDB "pulls"): {"id", "level", "mult", "time": seconds until it falls, "held": ids of the enemies it holds}, or empty.
var rush := {} ## A charge under way (SkillDB "rush"): {"id", "mult", "ground": how much further it goes, "stopped": he has met one still standing, "ahead": how far past him its blow has gone since, "hit": ids of those it has hit}, or empty.
var intro := 0.0 ## Seconds left of a Trial monster's entrance.
var hero_burn := {} ## A Trial monster's fire on him: {left (seconds), dps}.
var thrown := 0.0 ## Seconds he's still in the air, thrown back by a special.
var follow_up := 0.0 ## How much harder his next swing hits after a parry (Riposte), as a fraction.
var forms: Array = [] ## The Forms he fights with now (Forms): the Farming set's, or the Bosses set's.
var last_stand := 0.0 ## Seconds left of the strength a Last Stand gave him.
var lap_over := false ## The lap's chest is open and the fade hasn't come yet (state.waves is back at 0 already).
var runs := 0 ## Fades so far: one after each lap and each fight.
var fade_timer := 0.0 ## > 0 while a run ends: the fade plays over its last FADE_TIME seconds.

var _attack_cd := 0.0
var _heat := 0.0 ## Seconds of fighting toward Cinderbrand's next stack.
var _idle_time := 0.0 ## Seconds since a swing last landed.
var _passive_rng := RandomNumberGenerator.new() ## Riposte's crit rolls when no rng is passed in (tests).
var _cast_requested := "" ## A skill the player tapped, cast on the next step (request_cast).
var _next_id := 1
var _damage_casts := 0 ## Damage skills cast so far, for Echo.
var _echoing := {} ## The skills whose cast under way strikes a second time: id -> true.
var _echoes: Array[Dictionary] = [] ## Hits still to come from them: [{"enemy", "dmg", "crit", "in": seconds}].
var _chained := false ## The next skill he uses comes back sooner (Chain Casting).
var _stood := false ## He has made his Last Stand in this fight, or lap.
var _boss_requested := false
var _trial_requested := false
var _spar_rank := 0 ## The Trial to try out (the cheat); 0 for the real one.
var _run_over := false ## The chest is out, or the boss beaten or lost: no more spawns until the reset.
var _fresh := true ## No enemy has come since the fade, so a fight asked for can start without a fade.


func _init(hero_stats: Dictionary) -> void:
	stats = hero_stats
	hero_hp = stats["hp"]
	_passive_rng.seed = 1
	_sync_skills()


## Call when the hero's stats change (upgrades, gear, skills). Keeps the same HP fraction.
func set_stats(new_stats: Dictionary) -> void:
	var ratio := hero_hp / maxf(stats["hp"], 1.0)
	stats = new_stats
	hero_hp = clampf(ratio, 0.0, 1.0) * stats["hp"]
	_sync_skills()


## Rebuilds both skill lists from the stats, keeping the cooldowns of skills that stay equipped in either set.
func _sync_skills() -> void:
	var old := {}
	for sk in skills + resting:
		old[sk["id"]] = sk["cd"]
	var farming: Array = stats.get("skills", [])
	var bosses: Array = stats.get("boss_skills", farming)
	forms = stats.get("boss_forms" if boss_set else "forms", [])
	skills.clear()
	resting.clear()
	for sk in bosses if boss_set else farming:
		skills.append(_charged(sk, old))
	for sk in farming if boss_set else bosses:
		if not skills.any(func(o): return o["id"] == sk["id"]):
			resting.append(_charged(sk, old))
	for id in stacks.keys():
		if not skills.any(func(sk): return sk["id"] == id):
			stacks.erase(id)


## An equipped skill with the cooldown it had, or half charged if it's new.
func _charged(sk: Dictionary, old: Dictionary) -> Dictionary:
	return {"id": sk["id"], "level": sk["level"], "cd": old.get(sk["id"], _cooldown(sk["id"]) * 0.5)}


## Changes to the Bosses set or back. Cooldowns carry over, so a change never makes a skill ready sooner; the stacks of
## passives that leave are lost.
func _use_set(boss: bool) -> void:
	_stood = false
	if boss != boss_set:
		boss_set = boss
		_sync_skills()


func _cooldown(id: String) -> float:
	var slower := Forms.pct("slow_burn", 1) if has_form("slow_burn") and SkillDB.big_hit(id) else 0.0
	return SkillDB.info(id)["cooldown"] * (1.0 - stats.get("cdr", 0.0)) * (1.0 + slower)


## True while he fights with a Form.
func has_form(id: String) -> bool:
	return id in forms


## What the damage of the skill `id` is multiplied by now.
func _skill_dmg(id: String) -> float:
	var out: float = stats["skill_dmg"]
	if SkillDB.big_hit(id):
		out *= stats.get("big_dmg", 1.0) * (1.0 + Forms.pct("slow_burn") if has_form("slow_burn") else 1.0)
	return out * (1.0 + Forms.pct("kindled") if has_form("kindled") and hero_hp > stats["hp"] * Forms.pct("kindled", 1) else 1.0)


## How long a buff of his lasts.
func buff_time(id: String) -> float:
	return SkillDB.info(id)["duration"] * stats.get("buff_time", 1.0)


## Player tapped "Challenge boss": the wave under way fades out and the boss comes.
func request_boss() -> void:
	_boss_requested = true


## True when the player can call the stage's boss: at any time, unless a fight
## is under way or already asked for.
func can_challenge() -> bool:
	return not boss_active and not trial_active and not _boss_requested


## Moves the knight to any stage reached so far (cleared stages and the next
## one). Starts the stage afresh; a boss fight in progress is dropped. Refused
## during a promotion trial. Returns whether the knight moved.
func go_to_stage(state: PlayerState, stage: int) -> bool:
	if trial_active or stage < 0 or stage > state.best_stage:
		return false
	if stage == state.stage:
		return true
	state.stage = stage
	state.waves = 0
	state.lap_done = false
	boss_active = false
	boss_timer = 0.0
	_boss_requested = false
	fade_timer = 0.0
	var hp := hero_hp
	_reset_run([])
	hero_hp = hp # travel doesn't heal: only a run's end does
	return true


## Player tapped "Begin trial": the wave under way fades out and its monster comes.
func request_trial() -> void:
	_trial_requested = true
	_spar_rank = 0


## A fair fight with the monster of any rank's Trial, for nothing (the cheat).
func request_sparring(rank: int) -> void:
	_trial_requested = true
	_spar_rank = rank


func step(dt: float, state: PlayerState, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var events: Array[Dictionary] = []

	if fade_timer > 0.0:
		var before := fade_timer
		fade_timer = maxf(fade_timer - dt, 0.0)
		if before > FADE_TIME * 0.5 and fade_timer <= FADE_TIME * 0.5:
			_reset_run(events) # the screen is black

	if dead_timer > 0.0:
		dead_timer -= dt
		if dead_timer <= 0.0:
			hero_hp = stats["hp"]
			events.append({"type": "hero_revived"})
		return events

	if not trial_active or enemies.is_empty():
		intro = 0.0
	if intro > 0.0:
		_tick_intro(dt)
		return events

	hero_hp = minf(stats["hp"], hero_hp + stats["regen"] * _mending() * dt)
	_tick_buffs(dt, events)
	_tick_stacks(dt)
	_tick_heat(dt, events)
	_tick_statuses(dt, state, events)
	_tick_fury(dt, state, events)
	if dead_timer > 0.0:
		return events # its fire was his end
	_tick_held(dt)
	last_stand = maxf(last_stand - dt, 0.0)
	for sk in skills + resting:
		sk["cd"] -= dt # cooldowns run even while walking between fights
	_attack_cd -= dt
	thrown = maxf(thrown - dt, 0.0)
	_spawn(state, rng, events)
	_move(dt)

	if _run_over:
		raised = {}
		cuts = {}
		wave = {}
		tear = {}
		sun = {}
		rush = {}
		_echoes.clear()
	else:
		_tick_rush(dt, state, rng, events)
		_tick_wave(dt, state, rng, events)
		_tick_tear(dt, state, rng, events)
		_tick_sun(dt, state, rng, events)
		_tick_cuts(dt, state, rng, events)
		_land_raised(dt, state, rng, events)
		_tick_echoes(dt, state, events)
		_cast_skills(state, rng, events)
	if not rushing():
		_hero_attacks(dt, state, rng, events)
	if not enemies.is_empty() and enemies[0]["x"] <= ATTACK_RANGE and not _runs_through(enemies[0]) \
			and not enemies[0]["chest"] and not _run_over: # no blows once the run is fading out
		_enemy_attacks(dt, enemies[0], state, events, rng)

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
	if boss_active or trial_active or _run_over:
		return
	if state.waves >= Balance.WAVES and enemies.is_empty():
		_run_over = true # every wave of the lap is down
		_spawn_chest(events)
		return
	var trial := _trial_requested and (_spar_rank > 0 or Promotion.can_attempt(state))
	if not trial:
		_trial_requested = false
	# A tap on Challenge cuts in at any time. Auto-boss comes after a full lap's chest.
	var boss: bool = not trial and (_boss_requested or (_fresh and state.lap_done and state.settings.get("auto_boss", false)))
	if trial or boss:
		if not _fresh and fade_timer > 0.0:
			enemies.clear() # still fading in: the wave goes, and the fight comes in its place
			_drop_blows()
		elif not _fresh:
			_end_run(0.0) # the fight starts once the screen is black
			return
		if trial:
			_spawn_trial(state, events)
		else:
			_spawn_boss(state, events)
		return
	if enemies.is_empty():
		_spawn_wave(state, rng)


## The stage's next wave: a line of enemies standing on the road from just off the right edge outward.
func _spawn_wave(state: PlayerState, rng: RandomNumberGenerator) -> void:
	_fresh = false
	var st := state.stage
	var size := Balance.wave_size(st)
	var pay := Balance.wave_pay(st) / size
	var kinds: Array = Biomes.for_stage(st)["enemies"]
	for i in size:
		var e := _make_enemy(kinds[rng.randi() % kinds.size()], Balance.wave_hp(st) / size,
			Balance.wave_atk(st) / size, Balance.enemy_gold(st) * pay, false)
		e["exp"] = Balance.kill_exp(st) * pay
		e["x"] = SPAWN_X + i * SPACING
		enemies.append(e)


func _spawn_boss(state: PlayerState, events: Array[Dictionary]) -> void:
	var st := state.stage
	var boss := _make_enemy(Biomes.for_stage(st)["boss"], Balance.boss_hp(st),
		Balance.boss_atk(st), Balance.enemy_gold(st) * Balance.BOSS_GOLD_MULT, true)
	boss["exp"] = Balance.kill_exp(st) * Balance.BOSS_EXP_MULT
	boss.merge({"layers": Balance.boss_layers(st), "throw": Balance.boss_throw(st)}, true)
	enemies.append(boss)
	_fresh = false
	boss_active = true
	boss_timer = Balance.BOSS_TIME
	_boss_requested = false
	_use_set(true)
	events.append({"type": "boss_spawned", "enemy": boss["id"]})


func _spawn_trial(state: PlayerState, events: Array[Dictionary]) -> void:
	var rank := _spar_rank if _spar_rank > 0 else state.rank + 1
	var t := Promotion.trial_enemy(rank)
	if _spar_rank > 0:
		# Without crits: with late rings one is worth hundreds of blows, and the monster would outlast a knight who had none.
		var steady := Stats.against_boss(stats).merged({"crit_dmg": 1.0}, true)
		t = {"hp": Stats.estimated_dps(steady) * SPAR_SECONDS, "atk": stats["hp"] * SPAR_BLOW}
	var monster := _make_enemy(Promotion.monster(rank), t["hp"], t["atk"], 0.0, false)
	monster["trial"] = true
	monster["rank"] = rank
	monster["layers"] = Balance.boss_layers(Promotion.required_stage(rank))
	monster["throw"] = Balance.boss_throw(Promotion.required_stage(rank))
	monster["spar"] = _spar_rank > 0
	monster["attack_cd"] = BOSS_ATTACK_INTERVAL
	enemies.append(monster)
	_fresh = false
	trial_active = true
	trial_timer = Promotion.TRIAL_TIME
	_trial_requested = false
	hero_hp = stats["hp"] # start the duel fresh
	_use_set(true)
	events.append({"type": "trial_spawned", "enemy": monster["id"], "rank": rank})
	intro = INTRO_TIME
	running = false


func _make_enemy(kind: String, hp: float, atk: float, gold: float, boss: bool) -> Dictionary:
	var e := {
		"id": _next_id, "kind": kind, "x": SPAWN_X, "hp": hp, "max_hp": hp,
		"atk": atk, "gold": gold, "exp": 0.0, "boss": boss, "trial": false, "chest": false, "blows": 0,
		"attack_cd": BOSS_ATTACK_INTERVAL if boss else ENEMY_FIRST_STRIKE,
		"dots": [], "stun": 0.0, "vuln": 0.0, "vuln_time": 0.0, "stagger": 0.0, "layers": 1, "throw": 0.0,
		"fury": false, "roar": 0.0, "lifted": 0.0, "ward": 0.0, "charge": 0.0, "echo": {},
	}
	_next_id += 1
	return e


## The lap's treasure chest stands on the road ahead, for the knight to open as he comes up to it.
func _spawn_chest(events: Array[Dictionary]) -> void:
	var chest := _make_enemy("chest", 0.0, 0.0, 0.0, false)
	chest["chest"] = true
	chest["x"] = CHEST_X
	enemies.append(chest)
	events.append({"type": "chest_spawned", "enemy": chest["id"]})


## Clears the road: no more spawns, and after `delay` seconds the fade.
func _end_run(delay: float) -> void:
	_run_over = true
	fade_timer = maxf(fade_timer, delay + FADE_TIME)


## Starts afresh behind the black of the fade: an empty road and full HP. The lap goes on at the wave it had come to.
## Skill cooldowns and buffs carry over.
func _reset_run(events: Array[Dictionary]) -> void:
	enemies.clear()
	_drop_blows()
	lap_over = false
	_run_over = false
	_fresh = true
	hero_hp = stats["hp"]
	_use_set(false) # a boss or Trial that comes now takes its own at once
	runs += 1
	events.append({"type": "run_reset"})


## Lets go of every blow under way.
func _drop_blows() -> void:
	swing = {}
	raised = {}
	cuts = {}
	wave = {}
	tear = {}
	sun = {}
	rush = {}
	hero_burn = {}
	thrown = 0.0
	follow_up = 0.0
	_echoes.clear()


## How dark the fade between runs is now: 0 (none) to 1 (black).
func fade_alpha() -> float:
	if fade_timer <= 0.0 or fade_timer > FADE_TIME:
		return 0.0
	return 1.0 - absf(2.0 * fade_timer / FADE_TIME - 1.0)


## True while a charge (Breakthrough, Cinder Step) carries him along.
func rushing() -> bool:
	return not rush.is_empty() and not rush["stopped"]


## How fast he runs now, in art px a second: a skill (Frenzy) and a Form (Long Stride) make him faster.
func run_speed() -> float:
	var faster := Forms.pct("long_stride") if has_form("long_stride") else 0.0
	for b in buffs:
		faster += SkillDB.info(b["id"]).get("run", 0.0) / 100.0
	return RUN_SPEED * (1.0 + faster)


func _move(dt: float) -> void:
	if rushing():
		running = true
		return # _tick_rush moves him
	# Once the lap or the fight is over the knight stands and waits for the fade.
	running = not (_run_over and enemies.is_empty()) and not _still() and thrown <= 0.0 and (enemies.is_empty()
		or enemies[0]["x"] > ATTACK_RANGE or _runs_through(enemies[0]))
	var scroll := run_speed() * dt if running else 0.0
	distance += scroll
	for i in enemies.size():
		var e := enemies[i]
		var from: float = e["x"]
		if held(e):
			var place := ATTACK_RANGE + i * SUN_GAP
			e["x"] = maxf(move_toward(from - scroll, place, SUN_PULL * dt), ATTACK_RANGE)
			continue
		e["x"] -= scroll + _walk(e) * dt
		if i == 0:
			e["x"] = maxf(e["x"], ATTACK_RANGE)
		else: # enemies the sun has crowded together move apart, not jump
			e["x"] = maxf(e["x"], minf(enemies[i - 1]["x"] + SPACING * 0.85, from + SPREAD * dt))


# --- Hero offense -------------------------------------------------------------

## True while he stands still for a draw (Moonlit Flurry).
func _still() -> bool:
	return not raised.is_empty() and SkillDB.info(raised["id"]).has("beat")


func _buff_total(stat: String) -> float:
	var t := 0.0
	for b in buffs:
		if b["stat"] == stat:
			t += b["value"]
	return t


## ATK the passives' stacks add now, as a fraction.
func _stack_total() -> float:
	var t := 0.0
	for id in stacks:
		if SkillDB.effect(id).get("kind", "") == "stacks": # Vigil's guard and Battle Tempo's quicken instead
			t += stacks[id] * SkillDB.effect(id)["pct"] / 100.0
	for sk in skills:
		if SkillDB.info(sk["id"]).get("trigger", "") == "heat":
			t += stacks.get(sk["id"], 0) * SkillDB.power(sk["id"], sk["level"]) / 100.0
	return t


## How hot the "heat" passive `id` (Cinderbrand) has made his blade, 0 to 1.
func heat(id: String) -> float:
	return stacks.get(id, 0) / float(SkillDB.info(id)["max"])


## Attack speed that Battle Tempo's stacks add now, as a fraction.
func _tempo_speed() -> float:
	var t := 0.0
	for id in stacks:
		if SkillDB.effect(id).get("kind", "") == "tempo":
			t += stacks[id] * SkillDB.effect(id)["pct"] / 100.0
	return t


## True while the "tempo" passive `id` has all its stacks.
func full_tempo(id: String) -> bool:
	return stacks.get(id, 0) >= SkillDB.effect(id)["max"]


## What a plain swing deals before crits: harder in a Frenzy and at full tempo.
func _swing_atk() -> float:
	var harder := _buff_total("swing")
	for sk in skills:
		if SkillDB.effect(sk["id"]).get("kind", "") == "tempo" and full_tempo(sk["id"]):
			harder += SkillDB.power(sk["id"], sk["level"]) / 100.0
	return _eff_atk() * (1.0 + harder)


## The share of a blow that gets through to him (Vigil).
func _guard() -> float:
	var t := 0.0
	for sk in skills:
		if SkillDB.info(sk["id"]).get("trigger", "") == "guard":
			t += stacks.get(sk["id"], 0) * SkillDB.power(sk["id"], sk["level"]) / 100.0
	return maxf(1.0 - t, 0.0)


func _eff_atk() -> float:
	return stats["atk"] * (1.0 + _buff_total("atk") + _stack_total()) * (1.0 + Forms.pct("last_stand", 1) if last_stand > 0.0 else 1.0)


func _eff_crit_rate() -> float:
	return minf(stats["crit_rate"] + _buff_total("crit_rate"), 1.0)


func _roll_hit(mult: float, rng: RandomNumberGenerator) -> Array:
	return _roll(_eff_atk() * mult, rng)


func _roll(dmg: float, rng: RandomNumberGenerator) -> Array:
	var crit := rng.randf() < _eff_crit_rate()
	return [dmg * (stats["crit_dmg"] if crit else 1.0), crit]


## Only bosses and Trial monsters walk: the rest stand and wait for him.
static func _walk(e: Dictionary) -> float:
	return BOSS_WALK if (e["boss"] or e["trial"]) and e.get("stun", 0.0) <= 0.0 else 0.0


func _swing_interval() -> float:
	var faster := _buff_total("atk_speed") + _tempo_speed()
	for b in buffs:
		faster += SkillDB.info(b["id"]).get("speed", 0.0) / 100.0
	return 1.0 / (stats["atk_speed"] * (1.0 + faster))


## Seconds from the start of a swing to its hit.
func _windup() -> float:
	return minf(SWING_WINDUP, WINDUP_SHARE * _swing_interval())


## How close an enemy must be for a swing to start: where it will be in
## melee range by the time the blade lands.
func _reach(e: Dictionary) -> float:
	return ATTACK_RANGE + ((run_speed() if running else 0.0) + _walk(e)) * _windup()


## True if the hero keeps running into this enemy: an ordinary enemy that one
## plain hit kills, with a swing at it under way or ready to start.
func _runs_through(e: Dictionary) -> bool:
	if e["boss"] or e["trial"] or e["hp"] > _swing_atk():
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
		for i in enemies.size():
			var e := enemies[i]
			if e["id"] == id: # gone if a skill got there first
				var behind: Dictionary = enemies[i + 1] if i + 1 < enemies.size() else {}
				var hit := _roll(_swing_atk() * (1.0 + follow_up), rng)
				var at := events.size()
				var dealt := _damage(e, hit[0], hit[1], false, state, events)
				for sk in skills:
					if SkillDB.effect(sk["id"]).get("kind", "") == "white_hot" and heat(sk["id"]) >= 1.0:
						_apply_effect(SkillDB.effect(sk["id"]), e, dealt, events)
				if follow_up > 0.0 and at < events.size():
					events[at]["opening"] = true # for the view
				follow_up = 0.0
				var left: float = hit[0] - dealt
				if has_form("follow_through") and not enemies.has(e) and left > 0.0 and not behind.is_empty() \
						and not behind["chest"] and behind["x"] <= CLEAVE_REACH and enemies.has(behind):
					at = events.size()
					_damage(behind, left, hit[1], false, state, events)
					events[at]["form"] = "follow_through"
				if has_form("flowing_blade"):
					for sk in skills:
						sk["cd"] -= Forms.n("flowing_blade")
				swings_landed += 1
				_idle_time = 0.0
				_swing_passives(e, state, rng, events)
				var cleave := _buff_effect("cleave_through")
				if not cleave.is_empty() and not behind.is_empty() and not behind["chest"] \
						and behind["x"] <= CLEAVE_REACH and enemies.has(behind):
					var hit2 := _roll(_swing_atk() * cleave["pct"] / 100.0, rng)
					_damage(behind, hit2[0], hit2[1], false, state, events)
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


## Deals `dmg` (raised by armor break) and returns the HP it took (no overkill),
## before armor break, for bleed or burn to work from. `dot` names
## a bleed or burn tick, `by` the skill whose hit it is, which may break a special being wound up and strike again (Echo).
func _damage(enemy: Dictionary, dmg: float, crit: bool, skill: bool, state: PlayerState,
		events: Array[Dictionary], dot := "", by := "") -> float:
	if enemy["chest"]:
		_open_chest(enemy, state, events)
		return 0.0
	var hp_before: float = enemy["hp"]
	var raised := dmg * _exposed(enemy)
	var warded := minf(enemy["ward"], raised)
	enemy["ward"] -= warded
	var taken := raised - warded
	enemy["hp"] -= minf(taken, enemy["max_hp"] * SPAR_HIT) if enemy.get("spar", false) else taken
	if has_form("killing_blow") and not enemy["boss"] and not enemy["trial"] and enemy["hp"] < enemy["max_hp"] * Forms.pct("killing_blow", 1):
		enemy["hp"] = 0.0
	var enraged: bool = enemy["trial"] and not enemy["fury"] and enemy["hp"] <= enemy["max_hp"] * FURY_AT
	if enraged:
		enemy["hp"] = enemy["max_hp"] * FURY_AT
	var ev := {"type": "hit", "enemy": enemy["id"], "dmg": raised, "crit": crit, "skill": skill}
	if dot != "":
		ev["dot"] = dot
	events.append(ev)
	if _echoing.has(by):
		_echoes.append({"enemy": enemy["id"], "dmg": dmg * Forms.pct("echo", 1), "crit": crit, "in": ECHO_DELAY})
	if crit and has_form("open_wounds"):
		enemy["wounds"] = mini(enemy.get("wounds", 0) + 1, int(Forms.n("open_wounds", 1)))
	if enemy.has("ember"):
		enemy["ember"]["stored"] += hp_before - maxf(enemy["hp"], 0.0)
	if crit:
		var crit_heal := _buff_effect("crit_heal")
		if not crit_heal.is_empty():
			_heal(stats["hp"] * crit_heal["pct"] / 100.0, events, true)
	if enraged:
		_enrage(enemy, events)
	elif enemy["hp"] <= 0.0 and enemies.has(enemy) and twist(enemy) == "rise" and not enemy.has("risen"):
		_rise(enemy, events)
	elif enemy["hp"] <= 0.0 and enemies.has(enemy):
		if enemy.has("ember"):
			_burst_ember(enemy, true, state, events)
		_kill(enemy, state, events)
	elif by != "" and SkillDB.breaks(by) and winding(enemy):
		_break(enemy, events)
	return minf(taken, maxf(hp_before, 0.0)) / (raised / dmg) if raised > 0.0 else 0.0


## How much harder hits on it land: armor break, a stagger, Courage against a boss, his Forms, and a hide of ice against them.
func _exposed(e: Dictionary) -> float:
	var hide := 1.0 - (_twist_pct(e) if twist(e) == "hide" else 0.0)
	if e["boss"] or e["trial"]:
		hide *= stats.get("boss_dmg", 1.0)
	hide *= 1.0 + Forms.pct("open_wounds") * e.get("wounds", 0)
	if has_form("killing_blow") and (e["boss"] or e["trial"]) and e["hp"] < e["max_hp"] * Forms.pct("killing_blow", 1):
		hide *= 1.0 + Forms.pct("killing_blow")
	return hide * (1.0 + (e["vuln"] if e["vuln_time"] > 0.0 else 0.0)) * (1.0 + (STAGGER_VULN if e["stagger"] > 0.0 else 0.0))


## How far `steps` of reach go, in art px: 1 is sword reach, each more another enemy's space.
static func reach_px(steps: int) -> float:
	if steps >= SkillDB.SCREEN_REACH:
		return SKILL_RANGE
	return minf(ATTACK_RANGE + (steps - 1) * SPACING + REACH_SLACK, SKILL_RANGE)


## Enemies within `steps` of reach (everything on screen by default), nearest first. Never the chest.
func _in_sight(steps := SkillDB.SCREEN_REACH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in enemies:
		if not e["chest"] and e["x"] <= reach_px(steps):
			out.append(e)
	return out


## True for an enemy that hasn't come within sword reach yet.
func _out_of_sword_reach(e: Dictionary) -> bool:
	return e["x"] > reach_px(1)


## True for an enemy worth a skill: a boss, the Trial monster, or one a plain blow won't kill.
func _tough(e: Dictionary) -> bool:
	return e["boss"] or e["trial"] or e["hp"] > _swing_atk()


## The toughest enemy in `sight` worth a skill, or {}.
func _toughest(sight: Array[Dictionary]) -> Dictionary:
	var best := {}
	for e in sight:
		if _tough(e) and (best.is_empty() or e["hp"] > best["hp"]):
			best = e
	return best


## Casts each ready skill whose moment has come (see SkillDB for the rules), and
## first the one the player tapped (request_cast), whatever the rules would hold it for.
## Buffs go before the rest, so that what's cast with them gets them (Abyssal Pact first of all, as its price feeds Bloodrite), then Heartfire, so that its ember does. With the AUTO switch off
## (settings "auto_skills") only taps cast. Nothing casts while he raises a slow blow, and a tap waits for it.
func _cast_skills(state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if not raised.is_empty() or rushing() or thrown > 0.0:
		return
	var asked := _cast_requested
	_cast_requested = ""
	for sk in skills:
		if sk["id"] == asked and can_cast_now(asked):
			_try_cast(sk, true, state, rng, events)
	if not state.settings.get("auto_skills", true):
		return
	var is_buff := func(sk): return SkillDB.info(sk["id"])["kind"] == "buff"
	var leads := func(sk): return SkillDB.info(sk["id"]).get("timing", "") == "lead"
	var pays := func(sk): return SkillDB.info(sk["id"]).get("timing", "") == "price"
	for sk in skills.filter(pays) + skills.filter(func(o): return is_buff.call(o) and not pays.call(o)) + skills.filter(leads) \
			+ skills.filter(func(o): return not is_buff.call(o) and not leads.call(o)):
		if sk["cd"] > 0.0:
			continue
		if _in_sight().is_empty() or not raised.is_empty() or rushing():
			return
		_try_cast(sk, false, state, rng, events)


## The player tapped a skill's icon: it casts on the next step, if it's still ready then.
## Returns false (and asks nothing) when it can't cast now.
func request_cast(id: String) -> bool:
	if not can_cast_now(id):
		return false
	_cast_requested = id
	return true


## True if tapping the equipped skill `id` would cast it now: off cooldown, a castable
## kind, the knight up and fighting with an enemy in sight, and the skill has something
## to do (the heal: HP to restore; support: a skill to charge).
func can_cast_now(id: String) -> bool:
	var sk := {}
	for o in skills:
		if o["id"] == id:
			sk = o
	if sk.is_empty() or sk["cd"] > 0.0 or dead_timer > 0.0 or _run_over \
			or _in_sight(SkillDB.sees(id)).is_empty():
		return false
	match SkillDB.info(id)["kind"]:
		"passive", "innate":
			return false
		"heal":
			return hero_hp < stats["hp"]
		"support":
			return not _waiting(sk).is_empty()
	return true


## True when a support skill (Moonwell) would use most of its charge: most of the cooldown it can take
## off the other skills is there to take.
func _charge_worth(sk: Dictionary) -> bool:
	var share := SkillDB.power(sk["id"], sk["level"]) / 100.0
	var used := 0.0
	var most := 0.0
	for o in skills:
		if o != sk and SkillDB.casts(o["id"]):
			var charge := _cooldown(o["id"]) * share
			most += charge
			used += clampf(o["cd"], 0.0, charge)
	return used >= most * CHARGE_USED


## The other equipped skills waiting on a cooldown (what a support skill charges).
func _waiting(sk: Dictionary) -> Array:
	return skills.filter(func(o): return o != sk and o["cd"] > 0.0 \
		and SkillDB.info(o["id"])["kind"] != "passive")


## Casts `sk` if its moment has come, or with `forced` (a tap) whenever it has something to
## hit or do. Returns whether it cast.
func _try_cast(sk: Dictionary, forced: bool, state: PlayerState, rng: RandomNumberGenerator,
		events: Array[Dictionary]) -> bool:
	var sight := _in_sight(SkillDB.sees(sk["id"]))
	var info := SkillDB.info(sk["id"])
	if info["kind"] == "passive" or sight.is_empty():
		return false
	var eff := SkillDB.effect(sk["id"])
	var p := SkillDB.power(sk["id"], sk["level"]) / 100.0
	var target := _toughest(sight)
	var charges := SkillDB.charges(sk["id"])
	if info.get("aim", "") == "nearest":
		target = sight[0] if forced or charges or _tough(sight[0]) or _out_of_sword_reach(sight[0]) else {}
	if info.get("timing", "") == "blow" and not forced and not target.is_empty() \
			and not _about_to_strike(target) and sk.get("held", 0.0) < BLOW_WAIT:
		return false
	var big := sight.any(func(e): return e["boss"] or e["trial"])
	if not forced and (big or info["kind"] == "strike") and _big_hit_waits(sk):
		return false
	if not forced and info["kind"] == "aoe" and not charges and _sun_coming(sk, sight):
		return false
	if info.get("timing", "") == "lead" and not forced and _lead_waits(sk):
		return false
	if info.get("timing", "") in ["wound", "price"] and not forced and _own_wait(sk) > 0.0:
		return false
	if forced and target.is_empty(): # a tap aims at the toughest enemy, tough or not
		target = sight[0]
		for e in sight:
			if e["hp"] > target["hp"]:
				target = e
	match info["kind"]:
		"strike":
			if target.is_empty():
				return false
			if info.has("windup"):
				_raise(sk, target, events)
				return true
			p *= _begin_cast(sk, events)
			if info.get("dash", false):
				_dash_to(target, events)
			_strike(sk["id"], info, eff, p, target, state, rng, events)
		"aoe":
			if sight.size() < 2 and not big and not forced and not charges:
				return false
			p *= _begin_cast(sk, events)
			if info.has("rush"):
				_start_rush(sk, p, sight[0])
				return true
			if info.has("pulls"):
				sun = {"id": sk["id"], "level": sk["level"], "mult": p / (SkillDB.power(sk["id"], sk["level"]) / 100.0),
					"time": info["pulls"], "held": []}
				swing = {} # he lifts his weapon to it
				_attack_cd = maxf(_attack_cd, SUN_LIFT)
				_hold_in_sun()
				return true
			if info.get("rolls", false):
				wave = {"id": sk["id"], "level": sk["level"], "mult": p / (SkillDB.power(sk["id"], sk["level"]) / 100.0),
					"x": WAVE_START, "hit": []}
				return true
			for i in int(info.get("hits", 1)):
				for e in sight:
					if not enemies.has(e):
						continue
					var hit := _roll_hit(p * SkillDB.ramp(sk["id"], i) * _skill_dmg(sk["id"]), rng)
					var at := events.size()
					var dealt := _damage(e, hit[0], hit[1], true, state, events, "", sk["id"])
					events[at]["round"] = i # for the view to spread the rounds out
					_apply_effect(eff, e, dealt, events)
		"heal":
			if hero_hp < stats["hp"] * (1.0 if forced else HEAL_BELOW):
				_begin_cast(sk, events)
				_heal(stats["hp"] * p, events)
				if eff.get("kind") == "recover":
					recover_time = eff["time"]
					recover_rate = stats["hp"] * p / eff["time"]
			else:
				return false
		"support":
			var waiting := _waiting(sk)
			if target.is_empty() or waiting.is_empty():
				return false
			if not forced and not _charge_worth(sk) and sk.get("held", 0.0) < CHARGE_WAIT:
				return false
			_begin_cast(sk, events)
			for o in waiting:
				o["cd"] = maxf(o["cd"] - _cooldown(o["id"]) * p, 0.0)
		"buff":
			if target.is_empty():
				return false
			_begin_cast(sk, events)
			p = SkillDB.buff_power(sk["id"], sk["level"], hero_hp / stats["hp"]) / 100.0
			if info.has("wounded"):
				events[-1]["value"] = p # for the view to tell how strong it came out
			buffs = buffs.filter(func(b): return b["id"] != sk["id"]) # recast refreshes
			buffs.append({"id": sk["id"], "stat": info["stat"], "value": p, "time": buff_time(sk["id"])})
			match eff.get("kind", ""):
				"flinch":
					for e in sight:
						_interrupt(e)
						events.append({"type": "status", "enemy": e["id"], "status": "flinch", "time": 0.0})
				"hp_cost":
					var cost: float = hero_hp * eff["pct"] / 100.0
					hero_hp -= cost
					events.append({"type": "hp_cost", "amount": cost})
		_:
			return false
	return true


## Every-Nth-swing passives, after a swing landed on `target` (which may have died).
func _swing_passives(target: Dictionary, state: PlayerState, rng: RandomNumberGenerator,
		events: Array[Dictionary]) -> void:
	for sk in skills:
		var info := SkillDB.info(sk["id"])
		if info.get("trigger", "") != "swing_n" or swings_landed % int(info["every"]) != 0:
			continue
		var eff := SkillDB.effect(sk["id"])
		if eff.get("kind", "") == "tempo": # no hit of its own: he only quickens
			if not full_tempo(sk["id"]):
				stacks[sk["id"]] = stacks.get(sk["id"], 0) + 1
				events.append({"type": "skill", "id": sk["id"], "passive": true})
			continue
		var sight := _in_sight(SkillDB.reach(sk["id"]))
		var hits: Array = [target] if enemies.has(target) else sight.slice(0, 1)
		if hits.is_empty():
			continue
		events.append({"type": "skill", "id": sk["id"], "passive": true})
		var p := SkillDB.power(sk["id"], sk["level"]) / 100.0
		for e in hits:
			if enemies.has(e):
				var hit := _roll_hit(p * _skill_dmg(sk["id"]), rng)
				_damage(e, hit[0], hit[1], true, state, events)
		if eff.get("kind", "") == "stacks":
			stacks[sk["id"]] = mini(stacks.get(sk["id"], 0) + 1, eff["max"])


## The equipped parry (Riposte) that turns this blow aside, or {}: any blow of an ordinary enemy's,
## but of a boss's or Trial monster's only the special.
func _parry(attacker: Dictionary) -> Dictionary:
	if (attacker["boss"] or attacker["trial"]) and not is_special(attacker):
		return {}
	for sk in skills:
		if SkillDB.info(sk["id"]).get("trigger", "") == "parry" and sk["cd"] <= PARRY_SLACK:
			return sk
	return {}


## The thrust that follows a parry, and the opening it leaves for his next swing.
func _counter(sk: Dictionary, attacker: Dictionary, state: PlayerState, events: Array[Dictionary],
		rng: RandomNumberGenerator) -> void:
	sk["cd"] = _cooldown(sk["id"])
	events.append({"type": "skill", "id": sk["id"], "passive": true})
	var hit := _roll_hit(SkillDB.power(sk["id"], sk["level"]) / 100.0 * _skill_dmg(sk["id"]), rng)
	_damage(attacker, hit[0], hit[1], true, state, events)
	follow_up = SkillDB.effect(sk["id"])["pct"] / 100.0


## Guarding passives (Vigil): a blow he stood through makes the next ones hurt less.
func _guard_passives() -> void:
	for sk in skills:
		var info := SkillDB.info(sk["id"])
		if info.get("trigger", "") == "guard":
			stacks[sk["id"]] = mini(stacks.get(sk["id"], 0) + 1, info["max"])


## True for an enemy whose next blow is worth stopping and lands within BLOW_SOON. Of a boss's or
## Trial monster's, only the special is.
func _about_to_strike(e: Dictionary) -> bool:
	return until_blow(e) <= BLOW_SOON and (is_special(e) or not (e["boss"] or e["trial"]))


## True while a big hit should wait: a buff that would raise it is nearly ready, none is up yet, and
## it hasn't waited BUFF_WAIT already.
func _buff_coming(sk: Dictionary) -> bool:
	var raises := func(id: String): return SkillDB.info(id).get("stat", "") in ["atk", "crit_rate"]
	if buffs.any(func(b): return raises.call(b["id"])):
		return false
	var left: float = BUFF_WAIT - sk.get("held", 0.0)
	return left > 0.0 and skills.any(func(o): return raises.call(o["id"]) and maxf(o["cd"], 0.0) + _own_wait(o, sk) <= left)


## Seconds a buff would still wait for its own moment, 0 for one that waits for nothing: Bloodrite for a wound, or for
## the pact whose price gives him one, and Abyssal Pact for a big hit, though never while he has too little HP to
## pay (INF). `asking` is the big hit that waits for it, and so comes as soon as it does.
func _own_wait(sk: Dictionary, asking := {}) -> float:
	match SkillDB.info(sk["id"]).get("timing", ""):
		"wound":
			var left := maxf(WOUND_WAIT - sk.get("held", 0.0), 0.0)
			if hero_hp >= stats["hp"] * WOUND_BELOW:
				return left
			for o in skills: # hurt already: only a pact about to go is worth a wait
				if SkillDB.info(o["id"]).get("timing", "") == "price" and hero_hp > stats["hp"] * PRICE_ABOVE \
						and maxf(o["cd"], 0.0) <= left:
					return maxf(o["cd"], 0.01)
		"price":
			if hero_hp <= stats["hp"] * PRICE_ABOVE:
				return INF
			var left: float = PRICE_WAIT - sk.get("held", 0.0)
			if left <= 0.0 or not asking.is_empty():
				return 0.0
			var next := INF
			for o in skills:
				if SkillDB.big_hit(o["id"]):
					next = minf(next, maxf(o["cd"], 0.0))
			return next if next <= left else 0.0
	return 0.0


## True while a big hit should wait for something that raises it and is nearly there. What it waits for adds up to
## no more than BUFF_WAIT.
func _big_hit_waits(sk: Dictionary) -> bool:
	if SkillDB.info(sk["id"]).get("timing", "") == "buff" and (_buff_coming(sk) or _moon_coming(sk) or _break_coming(sk)):
		return true
	return SkillDB.big_hit(sk["id"]) and _stack_coming(sk)


## True while Void Rend should wait for the other Rend's armor break.
func _break_coming(sk: Dictionary) -> bool:
	if SkillDB.effect(sk["id"]).get("kind", "") != "collapse" or enemies.any(func(e): return e["vuln_time"] > 0.0):
		return false
	var left: float = BUFF_WAIT - sk.get("held", 0.0)
	return left > 0.0 and skills.any(func(o): return SkillDB.effect(o["id"]).get("kind", "") == "armor_break" and o["cd"] <= left)


## True while a passive that raises his ATK (Cinderbrand, Heavy Blow) gets its last stack within STACK_WAIT.
func _stack_coming(sk: Dictionary) -> bool:
	var left := minf(BUFF_WAIT - sk.get("held", 0.0), STACK_WAIT)
	if left <= 0.0 or _idle_time >= STACK_HOLD:
		return false
	for o in skills:
		var info := SkillDB.info(o["id"])
		var filled: int = stacks.get(o["id"], 0)
		if info.get("trigger", "") == "heat" and filled == int(info["max"]) - 1 and info["every"] - _heat <= left:
			return true
		if SkillDB.effect(o["id"]).get("kind", "") == "stacks" and filled == int(SkillDB.effect(o["id"])["max"]) - 1:
			var swings: int = int(info["every"]) - swings_landed % int(info["every"])
			if maxf(_attack_cd, 0.0) + _windup() + (swings - 1) * _swing_interval() <= left:
				return true
	return false


## True while an area skill should wait for Black Sun to bunch up the pack in `sight`, or for the pack it's dragging in to be there.
func _sun_coming(sk: Dictionary, sight: Array[Dictionary]) -> bool:
	if SkillDB.info(sk["id"]).has("pulls") or not _in_sight().any(func(e): return not e["boss"] and not e["trial"]):
		return false
	if not sun.is_empty():
		return sun["time"] > SkillDB.info(sun["id"])["pulls"] - SUN_GATHER
	var left: float = SUN_WAIT - sk.get("held", 0.0)
	return left > 0.0 and sight.size() > 1 and skills.any(func(o): return SkillDB.info(o["id"]).has("pulls") and o["cd"] <= left)


## True while Heartfire should wait: a buff or another big hit comes within the LEAD_WAIT that's left, and
## neither a buff is up nor a big hit about to go. With nothing on the way it doesn't wait.
func _lead_waits(sk: Dictionary) -> bool:
	var raises := func(id: String): return SkillDB.info(id).get("stat", "") in ["atk", "crit_rate", "swing"]
	if buffs.any(func(b): return raises.call(b["id"])):
		return false
	var left: float = LEAD_WAIT - sk.get("held", 0.0)
	if left <= 0.0:
		return false
	var coming := false
	for o in skills:
		if o["id"] == sk["id"]:
			continue
		if raises.call(o["id"]):
			coming = coming or maxf(o["cd"], 0.0) + _own_wait(o, sk) <= left
		elif SkillDB.big_hit(o["id"]) and o["cd"] <= left:
			if o["cd"] <= 0.0 and not _big_hit_waits(o):
				return false
			coming = true
	return coming


## True while a big hit should wait for the moon: the next skill he casts fills it, and one other than
## a big hit is ready within the BUFF_WAIT that's left.
func _moon_coming(sk: Dictionary) -> bool:
	var left: float = BUFF_WAIT - sk.get("held", 0.0)
	if left <= 0.0 or not _uses_moon(sk["id"]):
		return false
	var filling := func(o): return SkillDB.info(o["id"]).get("trigger", "") == "moon" \
		and stacks.get(o["id"], 0) == int(SkillDB.info(o["id"])["every"]) - 1
	return skills.any(filling) and skills.any(func(o): return o["cd"] <= left and SkillDB.casts(o["id"]) \
		and SkillDB.info(o["id"])["kind"] != "heal" and not _uses_moon(o["id"]))


## True if the skill `id` uses up a full moon: a big hit, or any damage skill when no big hit is equipped.
func _uses_moon(id: String) -> bool:
	return SkillDB.big_hit(id) or SkillDB.deals(id) and not skills.any(func(o): return SkillDB.big_hit(o["id"]))


## True while the "moon" passive `id` is full.
func full_moon(id: String) -> bool:
	return stacks.get(id, 0) >= SkillDB.info(id)["every"]


## A skill is cast: it uses up a full moon if it can, and fills it by one step if not.
## Returns how much harder the cast hits.
func _cast_moon(id: String, events: Array[Dictionary]) -> float:
	for sk in skills:
		if SkillDB.info(sk["id"]).get("trigger", "") != "moon":
			continue
		if not full_moon(sk["id"]):
			stacks[sk["id"]] = stacks.get(sk["id"], 0) + 1
			if full_moon(sk["id"]):
				events.append({"type": "skill", "id": sk["id"], "passive": true})
		elif _uses_moon(id):
			stacks.erase(sk["id"])
			return 1.0 + SkillDB.power(sk["id"], sk["level"]) / 100.0
	return 1.0


## Counts how long each skill that waits for its moment has waited, ready, beside a tough enemy.
func _tick_held(dt: float) -> void:
	for sk in skills:
		if not SkillDB.info(sk["id"]).has("timing") and not SkillDB.deals(sk["id"]):
			continue
		if sk["cd"] > 0.0:
			sk["held"] = 0.0
		elif SkillDB.info(sk["id"])["kind"] == "aoe": # beside enough for it to cast
			var sight := _in_sight(SkillDB.reach(sk["id"]))
			if sight.size() > 1 or sight.any(func(e): return e["boss"] or e["trial"]):
				sk["held"] = sk.get("held", 0.0) + dt
		elif not _toughest(_in_sight(SkillDB.reach(sk["id"]))).is_empty():
			sk["held"] = sk.get("held", 0.0) + dt


## Starts the cast of `sk` and returns how much harder a full moon makes it.
func _begin_cast(sk: Dictionary, events: Array[Dictionary]) -> float:
	_start_cooldown(sk, events)
	var mult := _cast_moon(sk["id"], events)
	events.append({"type": "skill", "id": sk["id"], "moonlit": mult > 1.0})
	return mult


## A cast sets a skill's cooldown going, and counts for the Forms that go by casts.
func _start_cooldown(sk: Dictionary, events: Array[Dictionary]) -> void:
	var id: String = sk["id"]
	sk["cd"] = _cooldown(id)
	if _chained:
		sk["cd"] /= 1.0 + Forms.pct("chain_casting")
		_chained = false
	elif has_form("chain_casting"):
		_chained = SkillDB.big_hit(id)
	_echoing.erase(id)
	if SkillDB.deals(id):
		_damage_casts += 1
		if has_form("echo") and _damage_casts % int(Forms.n("echo")) == 0:
			_echoing[id] = true
			events.append({"type": "form", "id": "echo"})


## The second hits of an echoing skill: on the same enemy, or if it has fallen on the nearest one.
func _tick_echoes(dt: float, state: PlayerState, events: Array[Dictionary]) -> void:
	for echo in _echoes.duplicate():
		echo["in"] -= dt
		if echo["in"] > 0.0:
			continue
		_echoes.erase(echo)
		var target := {}
		for e in _in_sight():
			if target.is_empty() or e["id"] == echo["enemy"]:
				target = e
		if not target.is_empty():
			var at := events.size()
			_damage(target, echo["dmg"], echo["crit"], true, state, events)
			events[at]["form"] = "echo"


## A slow blow: he raises his weapon now and brings it down after its windup, walking on toward the
## enemy meanwhile (or standing still for a draw). A swing under way is let go.
func _raise(sk: Dictionary, target: Dictionary, events: Array[Dictionary]) -> void:
	var info := SkillDB.info(sk["id"])
	var time: float = info["windup"]
	_start_cooldown(sk, events)
	var mult := _cast_moon(sk["id"], events)
	raised = {"id": sk["id"], "enemy": target["id"], "time": time, "mult": mult}
	swing = {}
	_attack_cd = time + info.get("beat", DASH_RECOVER)
	events.append({"type": "raise", "id": sk["id"], "time": time, "moonlit": mult > 1.0})


## Brings the raised blow down on its target, or if that fell on the toughest enemy still in reach.
## With no one left to hit it's ready again, and so is the moon it used.
func _land_raised(dt: float, state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if raised.is_empty():
		return
	raised["time"] -= dt
	if raised["time"] > 0.0:
		return
	var blow := raised
	raised = {}
	for sk in skills: # none if it was taken off meanwhile
		if sk["id"] != blow["id"]:
			continue
		var sight := _in_sight(SkillDB.reach(sk["id"]))
		if sight.is_empty():
			sk["cd"] = 0.0
			if blow["mult"] > 1.0:
				for o in skills:
					if SkillDB.info(o["id"]).get("trigger", "") == "moon":
						stacks[o["id"]] = SkillDB.info(o["id"])["every"]
			return
		var target: Dictionary = sight.reduce(func(a, b): return b if b["hp"] > a["hp"] else a)
		for e in sight:
			if e["id"] == blow["enemy"]:
				target = e
		events.append({"type": "skill", "id": sk["id"], "raised": true, "moonlit": blow["mult"] > 1.0})
		var info := SkillDB.info(sk["id"])
		if info.has("beat"):
			sight.sort_custom(func(a, b): return a["hp"] > b["hp"])
			cuts = {"id": sk["id"], "level": sk["level"], "mult": blow["mult"], "next": 0, "time": info["beat"],
				"enemies": sight.map(func(e): return e["id"])}
			return
		var p: float = SkillDB.power(sk["id"], sk["level"]) / 100.0 * blow["mult"]
		if SkillDB.effect(sk["id"]).get("kind", "") == "collapse":
			tear = {"id": sk["id"], "mult": p, "enemy": target["id"], "x": target["x"], "at": distance, "time": SkillDB.effect(sk["id"])["time"]}
		_strike(sk["id"], info, SkillDB.effect(sk["id"]), p, target, state, rng, events)
		return


## After a draw: opens its cuts one by one, going round the enemies who were in reach of it (or, once
## they've all fallen, whoever is now). The last goes to the toughest of them.
func _tick_cuts(dt: float, state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if cuts.is_empty():
		return
	cuts["time"] -= dt
	var id: String = cuts["id"]
	var count := int(SkillDB.info(id)["hits"])
	while not cuts.is_empty() and cuts["time"] <= 0.0:
		var in_reach := _in_sight(SkillDB.reach(id))
		var order: Array[Dictionary] = []
		for enemy_id in cuts["enemies"]: # in the order of the draw, so that they take turns
			for e in enemies:
				if e["id"] == enemy_id:
					order.append(e)
		if order.is_empty():
			order = in_reach
		if order.is_empty():
			cuts = {}
			return
		var n: int = cuts["next"]
		var last := n == count - 1
		var e: Dictionary = order[n % order.size()]
		if last:
			e = order.reduce(func(a, b): return b if b["hp"] > a["hp"] else a)
		var mult: float = SkillDB.power(id, cuts["level"]) / 100.0 * SkillDB.ramp(id, n) * cuts["mult"] * _skill_dmg(id)
		cuts["next"] = n + 1
		cuts["time"] += CUT_GAP
		if last:
			cuts = {}
		var hit := _roll_hit(mult, rng)
		var at := events.size()
		_damage(e, hit[0], hit[1], true, state, events, "", id)
		events[at].merge({"cut": n, "last": last, "id": id})


## A wave rolls down the road and hits each enemy as it gets to it, up to its skill's reach.
func _tick_wave(dt: float, state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if wave.is_empty():
		return
	var w := wave
	var id: String = w["id"]
	w["x"] += WAVE_SPEED * dt
	for e in _in_sight(SkillDB.reach(id)):
		if e["x"] > w["x"] or e["id"] in w["hit"] or not enemies.has(e):
			continue
		w["hit"].append(e["id"])
		var hit := _roll_hit(SkillDB.power(id, w["level"]) / 100.0 * w["mult"] * _skill_dmg(id), rng)
		var at := events.size()
		var dealt := _damage(e, hit[0], hit[1], true, state, events, "", id)
		events[at].merge({"wave": w["hit"].size(), "id": id})
		_apply_effect(SkillDB.effect(id), e, dealt, events)
	if w["x"] >= reach_px(SkillDB.reach(id)):
		wave = {}


## The tear a strike left (Void Rend) closes on its enemy, twice as hard on one low on HP. If that enemy has fallen, it
## closes on the nearest one within a step of it, if any. Rolled now, with the buffs of now.
func _tick_tear(dt: float, state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if tear.is_empty():
		return
	tear["time"] -= dt
	var target := {}
	for e in enemies:
		if e["id"] == tear["enemy"]:
			target = e
			tear.merge({"x": e["x"], "at": distance}, true)
	if target.is_empty(): # it hangs in its place on the road
		tear["x"] -= distance - tear["at"]
		tear["at"] = distance
	if tear["time"] > 0.0:
		return
	var t := tear
	tear = {}
	if target.is_empty():
		for e in _in_sight():
			if absf(e["x"] - t["x"]) <= SPACING + REACH_SLACK \
					and (target.is_empty() or absf(e["x"] - t["x"]) < absf(target["x"] - t["x"])):
				target = e
	events.append({"type": "collapse", "id": t["id"], "x": t["x"], "enemy": target.get("id", -1)})
	if target.is_empty():
		return
	var eff := SkillDB.effect(t["id"])
	var low: bool = target["hp"] < target["max_hp"] * eff["below"] / 100.0
	var hit := _roll_hit(t["mult"] * eff["mult"] * (eff["low"] if low else 1.0) * _skill_dmg(t["id"]), rng)
	var at := events.size()
	_damage(target, hit[0], hit[1], true, state, events, "", t["id"])
	events[at].merge({"collapse": true, "low": low})


## True for an enemy the sun holds: it neither walks nor strikes.
func held(e: Dictionary) -> bool:
	return not sun.is_empty() and e["id"] in sun["held"]


## The sun takes hold of every ordinary enemy in reach that it hasn't yet, and each loses its blow.
func _hold_in_sun() -> void:
	for e in _in_sight(SkillDB.reach(sun["id"])):
		if not e["boss"] and not e["trial"] and not held(e):
			sun["held"].append(e["id"])
			_interrupt(e)


## The sun hangs over the road (_move drags the enemies it holds), then falls on everyone in sight, harder
## the more there are.
func _tick_sun(dt: float, state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if sun.is_empty():
		return
	_hold_in_sun()
	sun["time"] -= dt
	if sun["time"] > 0.0:
		return
	var w := sun
	sun = {}
	var id: String = w["id"]
	var eff := SkillDB.effect(id)
	var caught := _in_sight(SkillDB.reach(id))
	var count := 0
	for e in caught:
		count += int(eff["boss"]) if e["boss"] or e["trial"] else 1
	var mult: float = SkillDB.power(id, w["level"]) / 100.0 * w["mult"] * _skill_dmg(id) * (1.0 + maxi(count - 1, 0) * eff["pct"] / 100.0)
	events.append({"type": "sunfall", "id": id, "enemies": caught.map(func(e): return e["id"])})
	for i in caught.size():
		if enemies.has(caught[i]): # a bursting ember may have felled it
			var hit := _roll_hit(mult, rng)
			var at := events.size()
			_damage(caught[i], hit[0], hit[1], true, state, events, "", id)
			events[at]["bunched"] = i # for the view to spread the numbers out


## The ember in `e` bursts for its share of the damage taken in: on it when its time is up, or if it's
## falling (`early`) on those within a step of it.
func _burst_ember(e: Dictionary, early: bool, state: PlayerState, events: Array[Dictionary]) -> void:
	var dmg: float = e["ember"]["stored"] * e["ember"]["pct"] / 100.0
	e.erase("ember")
	events.append({"type": "ember", "enemy": e["id"], "early": early})
	var near: Array[Dictionary] = [e]
	if early:
		near = enemies.filter(func(o): return o != e and not o["chest"] and absf(o["x"] - e["x"]) <= SPACING + REACH_SLACK)
	for o in near:
		if enemies.has(o) and dmg > 0.0 and o["hp"] > 0.0: # not one that is falling and set this off
			# Armor break and staggers raised what the ember took in already.
			var at := events.size()
			_damage(o, dmg / (1.0 if early else _exposed(o)), false, true, state, events)
			events[at]["burst"] = true


## A dash: the knight covers the ground to `target` at once and stands in sword reach of it, the
## road (and everyone on it) coming that much nearer. A swing under way is let go, and the next one
## comes as soon as the thrust is done.
func _dash_to(target: Dictionary, events: Array[Dictionary]) -> void:
	var ground := maxf(target["x"] - ATTACK_RANGE, 0.0)
	distance += ground
	for e in enemies:
		e["x"] -= ground
	swing = {}
	_attack_cd = minf(maxf(_attack_cd, 0.0), DASH_RECOVER)
	events.append({"type": "dash", "enemy": target["id"], "ground": ground})


## He sets off on a charge at `first` and through those behind it, as many as its reach counts. A swing under way is let go.
func _start_rush(sk: Dictionary, p: float, first: Dictionary) -> void:
	swing = {}
	rush = {"id": sk["id"], "mult": p, "stopped": false, "ahead": 0.0, "hit": [],
		"ground": maxf(first["x"] - ATTACK_RANGE, 0.0) + (SkillDB.reach(sk["id"]) - 1) * SPACING + REACH_SLACK}


## The charge: he runs down the line and hits each enemy as he gets to it, straight over those who fall. At the first one
## still standing he stops, and only the blow goes on, to the rest of those in its reach.
func _tick_rush(dt: float, state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	if rush.is_empty():
		return
	var r := rush
	var go: float = SkillDB.info(r["id"])["rush"] * dt
	while not r["stopped"]:
		if enemies.is_empty():
			_end_rush(state, rng, events)
			return
		var e := enemies[0]
		var gap := maxf(e["x"] - ATTACK_RANGE, 0.0)
		var step := minf(gap, minf(go, r["ground"]))
		distance += step
		for o in enemies:
			o["x"] -= step
		r["ground"] -= step
		go -= step
		if step < gap:
			if r["ground"] <= 0.0:
				_end_rush(state, rng, events)
			return
		_rush_hit(e, state, rng, events)
		if enemies.has(e):
			r["stopped"] = true
			_attack_cd = minf(maxf(_attack_cd, 0.0), DASH_RECOVER)
	r["ahead"] += go
	var left := false
	for e in enemies.duplicate():
		var gap: float = e["x"] - ATTACK_RANGE
		if e["id"] in r["hit"] or gap > r["ground"]:
			continue
		if gap <= r["ahead"]:
			_rush_hit(e, state, rng, events)
		else:
			left = true
	if not left:
		_end_rush(state, rng, events)


## The charge gets to `e`. One it fells brings it back sooner (Breakthrough).
func _rush_hit(e: Dictionary, state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	var eff := SkillDB.effect(rush["id"])
	rush["hit"].append(e["id"])
	var hit := _roll_hit(rush["mult"] * _skill_dmg(rush["id"]), rng)
	var at := events.size()
	_damage(e, hit[0], hit[1], true, state, events, "", rush["id"])
	events[at].merge({"rush": rush["hit"].size(), "id": rush["id"]})
	if eff.get("kind", "") != "breach" or enemies.has(e):
		return
	rush["cut"] = rush.get("cut", 0.0) + eff["cut"]
	if rush["cut"] <= eff["most"]:
		for sk in skills:
			if sk["id"] == rush["id"]:
				sk["cd"] = maxf(sk["cd"] - eff["cut"], 0.0)


## The charge is done, and Cinder Step's fire bursts where he stands, on those within a step.
func _end_rush(state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	var r := rush
	rush = {}
	var eff := SkillDB.effect(r["id"])
	if eff.get("kind", "") != "cinders":
		return
	events.append({"type": "cinders", "id": r["id"], "count": r["hit"].size()})
	var mult: float = r["mult"] * _skill_dmg(r["id"]) * eff["pct"] / 100.0 * (1.0 + eff["each"] / 100.0 * r["hit"].size())
	for e in _in_sight(2):
		if enemies.has(e): # a bursting ember may have felled it
			var hit := _roll_hit(mult, rng)
			var at := events.size()
			_damage(e, hit[0], hit[1], true, state, events, "", r["id"])
			events[at]["blast"] = true


## A strike's hits on `target`.
func _strike(id: String, info: Dictionary, eff: Dictionary, p: float, target: Dictionary,
		state: PlayerState, rng: RandomNumberGenerator, events: Array[Dictionary]) -> void:
	var e := target
	for i in info["hits"]:
		if not enemies.has(e):
			break
		var mult: float = p * _skill_dmg(id)
		if eff.get("kind") == "opener" and _out_of_sword_reach(e):
			mult *= 1.0 + eff["pct"] / 100.0
		var hit := _roll_hit(mult, rng)
		var d := _damage(e, hit[0], hit[1], true, state, events, "", id)
		_apply_effect(eff, e, d, events)


## The second effects that land on an enemy hit for `dealt`.
func _apply_effect(eff: Dictionary, e: Dictionary, dealt: float, events: Array[Dictionary]) -> void:
	if not enemies.has(e):
		return
	match eff.get("kind", ""):
		"bleed", "burn", "white_hot":
			var kind: String = "burn" if eff["kind"] == "white_hot" else eff["kind"]
			var dps: float = dealt * eff["pct"] / 100.0 / eff["time"]
			var dot := {"kind": kind, "dps": 0.0, "time": 0.0, "tick": DOT_TICK}
			for d in e["dots"]:
				if d["kind"] == kind:
					dot = d
			if dps < dot["dps"]:
				return # the stronger one burns on
			if not dot in e["dots"]:
				e["dots"].append(dot)
			dot["dps"] = dps # the old one's ticks go on, so quick swings can't put them off
			dot["time"] = eff["time"]
			events.append({"type": "status", "enemy": e["id"], "status": kind, "time": eff["time"]})
		"ember":
			e["ember"] = {"time": eff["time"], "full": eff["time"], "pct": eff["pct"], "stored": 0.0}
			events.append({"type": "status", "enemy": e["id"], "status": "ember", "time": eff["time"]})
		"armor_break":
			e["vuln"] = eff["pct"] / 100.0
			e["vuln_time"] = eff["time"]
			events.append({"type": "status", "enemy": e["id"], "status": "armor_break", "time": eff["time"]})
		"stun":
			_interrupt(e)
			e["stun"] = eff["time"]
			events.append({"type": "status", "enemy": e["id"], "status": "stun", "time": eff["time"]})
		"knockback":
			e["x"] += eff["dist"]
			e["attack_cd"] = maxf(e["attack_cd"], ENEMY_FIRST_STRIKE)
			enemies.sort_custom(func(a, b): return a["x"] < b["x"])
			events.append({"type": "status", "enemy": e["id"], "status": "knockback", "time": 0.0})


## An enemy loses the blow it was winding up, if any, and starts on the next from the beginning.
func _interrupt(e: Dictionary) -> void:
	if until_blow(e) <= BLOW_SOON or winding(e):
		e["blows"] += 1
	e["attack_cd"] = maxf(e["attack_cd"], _blow_interval(e))


## Heals the hero. A `quiet` heal (one per crit) has no sound.
func _heal(amount: float, events: Array[Dictionary], quiet := false) -> void:
	if amount <= 0.0:
		return
	amount *= _mending() * stats.get("healing", 1.0)
	hero_hp = minf(stats["hp"], hero_hp + amount)
	events.append({"type": "heal", "amount": amount, "quiet": quiet})


## The second effect of an active buff of that kind, or {}.
func _buff_effect(kind: String) -> Dictionary:
	for b in buffs:
		var eff := SkillDB.effect(b["id"])
		if eff.get("kind") == kind:
			return eff
	return {}


## Ticks his recovery (a small heal a second) and each enemy's stun, armor break, bleed and burn.
func _tick_statuses(dt: float, state: PlayerState, events: Array[Dictionary]) -> void:
	if recover_time > 0.0:
		var seconds := ceilf(recover_time) - ceilf(maxf(recover_time - dt, 0.0))
		recover_time = maxf(recover_time - dt, 0.0)
		if seconds > 0.0 and hero_hp < stats["hp"]:
			_heal(recover_rate * seconds, events, true)
	for e in enemies.duplicate():
		if e["chest"]:
			continue
		e["stun"] = maxf(e["stun"] - dt, 0.0)
		e["vuln_time"] = maxf(e["vuln_time"] - dt, 0.0)
		e["stagger"] = maxf(e["stagger"] - dt, 0.0)
		for d in e["dots"].duplicate():
			var step := minf(dt, d["time"])
			d["time"] -= step
			d["tick"] -= step
			d["owed"] = d.get("owed", 0.0) + d["dps"] * step
			if (d["tick"] <= 0.0 or d["time"] <= 0.0) and enemies.has(e):
				d["tick"] += DOT_TICK
				_damage(e, d["owed"], false, true, state, events, d["kind"])
				d["owed"] = 0.0
			if d["time"] <= 0.0:
				e["dots"].erase(d)
		if e.has("ember") and enemies.has(e):
			e["ember"]["time"] -= dt
			if e["ember"]["time"] <= 0.0:
				_burst_ember(e, false, state, events)


## Passives' stacks hold while his swings keep landing, then fade one by one.
func _tick_stacks(dt: float) -> void:
	_idle_time += dt
	if stacks.is_empty():
		return
	while _idle_time >= STACK_HOLD + STACK_FADE:
		_idle_time -= STACK_FADE
		for id in stacks.keys():
			if SkillDB.info(id).get("trigger", "") == "moon":
				continue # it waits for the skill it's meant for
			stacks[id] -= 1
			if stacks[id] <= 0:
				stacks.erase(id)


## Every few seconds of fighting heat his blade by one stack (Cinderbrand). A pause between packs doesn't
## stop it, no more than it fades the stacks.
func _tick_heat(dt: float, events: Array[Dictionary]) -> void:
	for sk in skills:
		var info := SkillDB.info(sk["id"])
		if info.get("trigger", "") != "heat":
			continue
		if _idle_time >= STACK_HOLD or stacks.get(sk["id"], 0) >= info["max"]:
			_heat = 0.0
			return
		_heat += dt
		if _heat >= info["every"]:
			_heat -= info["every"]
			stacks[sk["id"]] = stacks.get(sk["id"], 0) + 1
			events.append({"type": "skill", "id": sk["id"], "passive": true})


func _tick_buffs(dt: float, events: Array[Dictionary]) -> void:
	for b in buffs:
		b["time"] -= dt
	var expired := buffs.filter(func(b): return b["time"] <= 0.0)
	for b in expired:
		buffs.erase(b)
		events.append({"type": "buff_end", "id": b["id"]})


func _kill(enemy: Dictionary, state: PlayerState, events: Array[Dictionary]) -> void:
	enemies.erase(enemy)
	_reap(events)
	if enemy["trial"]:
		trial_active = false
		events.append({"type": "kill", "enemy": enemy["id"], "gold": 0.0, "boss": false})
		if not enemy["spar"]:
			state.rank += 1
			events.append({"type": "promoted", "rank": state.rank})
		_end_run(RUN_LINGER)
		return
	var gold: float = enemy["gold"] * stats["gold_find"]
	state.gold += gold
	var exp_gain: float = enemy["exp"] * stats.get("exp_find", 1.0)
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
		state.waves = 0
		state.lap_done = false
		events.append({"type": "stage_clear", "stage": state.stage, "reward": reward})
		_end_run(RUN_LINGER)
	elif enemies.is_empty():
		state.waves = mini(state.waves + 1, Balance.WAVES)
		events.append({"type": "wave_cleared", "wave": state.waves})


## The knight's blow opens the chest: a few waves' worth of gold and EXP, and the lap is done.
func _open_chest(chest: Dictionary, state: PlayerState, events: Array[Dictionary]) -> void:
	enemies.erase(chest)
	var pay := Balance.wave_pay(state.stage) * chest_waves(stats)
	var gold: float = Balance.enemy_gold(state.stage) * pay * stats["gold_find"]
	var exp_gain: float = Balance.kill_exp(state.stage) * pay * stats.get("exp_find", 1.0)
	state.gold += gold
	state.waves = 0
	state.lap_done = true
	lap_over = true
	events.append({"type": "chest_opened", "enemy": chest["id"], "gold": gold, "exp": exp_gain})
	var from_level := state.hero_level
	if HeroLevel.add_exp(state, exp_gain) > 0:
		events.append({"type": "level_up", "from": from_level, "level": state.hero_level})
	_end_run(RUN_LINGER)


## What a lap's chest pays, in waves.
static func chest_waves(hero_stats: Dictionary) -> float:
	return Balance.CHEST_WAVES * (1.0 + Forms.pct("breaker", 1) if "breaker" in hero_stats.get("forms", []) else 1.0)


# --- Hero defense --------------------------------------------------------------

## Whether an enemy's next blow is the special attack that bosses and Trial monsters have. A Trial monster's comes a blow
## sooner: with the softer blows on both sides of it, a short Trial hits as hard as if all its blows were the same.
static func is_special(e: Dictionary) -> bool:
	if e["fury"]:
		return int(e["blows"]) % FURY_EVERY == FURY_EVERY - 1
	return (e["boss"] or e["trial"]) and int(e["blows"]) % SPECIAL_EVERY == SPECIAL_EVERY - (2 if e["trial"] else 1)


## A round of its blows ends with a special: how many there are in it.
static func _round(e: Dictionary) -> int:
	return FURY_EVERY if e["fury"] else SPECIAL_EVERY


static func _blow_mult(e: Dictionary) -> float:
	if not e["boss"] and not e["trial"]:
		return 1.0
	return (SPECIAL_MULT if is_special(e) else (_round(e) - SPECIAL_MULT) / (_round(e) - 1)) * (1.0 + e["charge"])


## Seconds until an enemy's next blow lands, or INF while none is coming (BattleView winds it up).
func until_blow(e: Dictionary) -> float:
	if enemies.is_empty() or enemies[0] != e or e["x"] > ATTACK_RANGE or e["stun"] > 0.0 or e["roar"] > 0.0 \
			or held(e) or dead_timer > 0.0:
		return INF
	return e["attack_cd"]


## True while it winds up its special, for all to see.
func winding(e: Dictionary) -> bool:
	return is_special(e) and until_blow(e) <= SPECIAL_WINDUP


## Reaper: a felled enemy or a broken special gives him back some of his HP.
func _reap(events: Array[Dictionary]) -> void:
	if has_form("reaper") and hero_hp > 0.0 and hero_hp < stats["hp"]:
		_heal(stats["hp"] * Forms.pct("reaper"), events, true)


## Its special is broken: it loses it if it hasn't landed yet, and staggers.
func _break(e: Dictionary, events: Array[Dictionary]) -> void:
	if winding(e):
		e["blows"] += 1
		e["attack_cd"] = _blow_interval(e)
	var time := STAGGER_TIME * (Forms.n("breaker") if has_form("breaker") else 1.0)
	e["stun"] = maxf(e["stun"], time)
	e["stagger"] = time
	e.merge({"lifted": TWIST_LIFTED, "ward": 0.0, "charge": 0.0, "echo": {}}, true)
	events.append({"type": "break", "enemy": e["id"]})
	_reap(events)


## A special he took on his feet throws him back down the road, and the swing under way is lost.
func _throw_back(e: Dictionary, events: Array[Dictionary], least := 0.0) -> void:
	var ground := maxf(e["throw"], least)
	if ground <= 0.0:
		return
	distance -= ground
	for o in enemies:
		o["x"] += ground
	if not wave.is_empty():
		wave["x"] += ground
	swing = {}
	thrown = THROW_TIME
	events.append({"type": "thrown", "enemy": e["id"], "ground": ground})


## Seconds from an enemy's last blow to its next.
static func _blow_interval(e: Dictionary) -> float:
	if not e["boss"] and not e["trial"]:
		return ENEMY_ATTACK_INTERVAL
	return SPECIAL_GAP if is_special(e) else (_round(e) * BOSS_ATTACK_INTERVAL - SPECIAL_GAP) / (_round(e) - 1)


func _enemy_attacks(dt: float, enemy: Dictionary, state: PlayerState, events: Array[Dictionary],
		rng: RandomNumberGenerator = null) -> void:
	if enemy["stun"] > 0.0 or enemy["roar"] > 0.0 or held(enemy):
		return
	enemy["attack_cd"] -= dt
	if enemy["attack_cd"] > 0.0:
		return
	var special := is_special(enemy)
	var parry := _parry(enemy)
	var dmg: float = enemy["atk"] * _blow_mult(enemy) * _guard()
	if not parry.is_empty():
		dmg *= 1.0 - SkillDB.info(parry["id"])["blocks"] / 100.0
	enemy["blows"] += 1
	enemy["attack_cd"] += _blow_interval(enemy)
	hero_hp -= dmg
	events.append({"type": "hero_hit", "enemy": enemy["id"], "dmg": dmg, "special": special,
		"parried": not parry.is_empty()})
	_make_stand(events)
	if hero_hp > 0.0:
		_guard_passives()
		if not parry.is_empty():
			_counter(parry, enemy, state, events, rng if rng else _passive_rng)
			if special and enemies.has(enemy):
				_break(enemy, events)
		elif special and twist(enemy) == "triple":
			enemy["echo"] = {"left": 2, "in": ECHO_GAP, "dmg": dmg * _twist_pct(enemy)} # the last one throws him
		elif special:
			_twist_lands(enemy, dmg, events)
			_throw_back(enemy, events)
	_check_fall(enemy, state, events)


## Last Stand: once a fight (or a lap), a blow that would fell him leaves him standing, and stronger for a while.
func _make_stand(events: Array[Dictionary]) -> void:
	if hero_hp <= 0.0 and has_form("last_stand") and not _stood:
		_stood = true
		hero_hp = stats["hp"] * Forms.pct("last_stand")
		last_stand = Forms.n("last_stand", 2)
		events.append({"type": "form", "id": "last_stand"})


## He falls if he has no health left. A lost boss fight or Trial fades back into the lap.
func _check_fall(enemy: Dictionary, state: PlayerState, events: Array[Dictionary]) -> void:
	if hero_hp <= 0.0:
		hero_hp = 0.0
		dead_timer = RESPAWN_TIME
		stacks.clear()
		buffs.clear()
		recover_time = 0.0
		last_stand = 0.0
		_drop_blows()
		events.append({"type": "hero_died"})
		var duel := boss_active or trial_active
		if boss_active:
			_fail_boss(state, events, "defeat")
		if trial_active:
			_fail_trial(events, "defeat")
		if duel: # a lost fight fades back into the lap, black just as the knight gets up
			_end_run(RESPAWN_TIME - FADE_TIME * 0.5)
			enemies.clear()
		else: # the wave waits for him to get up, and starts its blow afresh
			enemy["attack_cd"] = ENEMY_FIRST_STRIKE


# --- Trial monsters: the entrance, fury and twists -----------------------------

## The monster comes in and roars, and the knight stands and watches.
func _tick_intro(dt: float) -> void:
	intro = maxf(intro - dt, 0.0)
	running = intro <= 0.0
	enemies[0]["x"] = lerpf(SPAWN_X, INTRO_X, clampf((INTRO_TIME - intro) / INTRO_WALK, 0.0, 1.0))
	if intro <= 0.0:
		enemies[0]["x"] = INTRO_X


## A tap: the rest of the entrance is skipped.
func skip_intro() -> void:
	if intro > 0.0:
		_tick_intro(intro)


## True while a Trial monster roars, at the end of its entrance or as it turns furious.
func roaring(e: Dictionary) -> bool:
	return e["roar"] > 0.0 or (intro > 0.0 and e["trial"] and INTRO_TIME - intro >= INTRO_WALK)


## A furious monster's twist on the fight (Promotion.TWISTS), or "" while it has none or a broken special has taken it away.
static func twist(e: Dictionary) -> String:
	if not e["fury"] or e["lifted"] > 0.0:
		return ""
	return Promotion.TWISTS.get(e["kind"], {}).get("kind", "")


static func _twist_pct(e: Dictionary) -> float:
	return Promotion.TWISTS[e["kind"]]["pct"] / 100.0


## Half its health is gone: it roars, throws him back and turns furious.
func _enrage(e: Dictionary, events: Array[Dictionary]) -> void:
	e["fury"] = true
	_roar(e, events)
	events.append({"type": "fury", "enemy": e["id"], "rank": e["rank"]})


## It gets up once more.
func _rise(e: Dictionary, events: Array[Dictionary]) -> void:
	e["hp"] = e["max_hp"] * _twist_pct(e)
	e["risen"] = true
	e["dots"] = []
	e.erase("ember")
	_roar(e, events)
	events.append({"type": "twist", "enemy": e["id"], "kind": "rise"})


func _roar(e: Dictionary, events: Array[Dictionary]) -> void:
	e.merge({"roar": ROAR_TIME, "stun": 0.0, "stagger": 0.0, "blows": 0, "echo": {}}, true)
	e["attack_cd"] = _blow_interval(e)
	_throw_back(e, events, FURY_THROW)


## What its twist adds to a special that landed for `dmg`.
func _twist_lands(e: Dictionary, dmg: float, events: Array[Dictionary]) -> void:
	var on := twist(e)
	match on:
		"heads": e["hp"] = minf(e["hp"] + e["max_hp"] * _twist_pct(e), e["max_hp"] * FURY_AT)
		"storm": e["charge"] += _twist_pct(e)
		"burn": hero_burn = {"left": Promotion.TWISTS[e["kind"]]["secs"], "dps": dmg * _twist_pct(e) / Promotion.TWISTS[e["kind"]]["secs"]}
		"ward": e["ward"] = e["max_hp"] * _twist_pct(e)
		"drain":
			for sk in skills:
				if sk["cd"] > 0.0:
					sk["cd"] += Promotion.TWISTS[e["kind"]]["secs"]
		"devour": trial_timer -= Promotion.TWISTS[e["kind"]]["secs"]
		_: return
	events.append({"type": "twist", "enemy": e["id"], "kind": on})


## How much of a heal reaches him.
func _mending() -> float:
	if trial_active and not enemies.is_empty() and twist(enemies[0]) == "tide":
		return 1.0 - _twist_pct(enemies[0])
	return 1.0


func _tick_fury(dt: float, state: PlayerState, events: Array[Dictionary]) -> void:
	if not trial_active or enemies.is_empty():
		return
	var e := enemies[0]
	e["roar"] = maxf(e["roar"] - dt, 0.0)
	e["lifted"] = maxf(e["lifted"] - dt, 0.0)
	if twist(e) == "regrow":
		e["hp"] = minf(e["hp"] + e["max_hp"] * _twist_pct(e) * dt, e["max_hp"] * FURY_AT)
	if not hero_burn.is_empty():
		hero_hp -= hero_burn["dps"] * minf(dt, hero_burn["left"])
		_make_stand(events)
		hero_burn["left"] -= dt
		if hero_burn["left"] <= 0.0:
			hero_burn = {}
	if not e["echo"].is_empty():
		e["echo"]["in"] -= dt
		if e["echo"]["in"] <= 0.0:
			var echo: Dictionary = e["echo"]
			echo["left"] -= 1
			echo["in"] += ECHO_GAP
			hero_hp -= echo["dmg"]
			events.append({"type": "hero_hit", "enemy": e["id"], "dmg": echo["dmg"], "special": true, "parried": false})
			_make_stand(events)
			if echo["left"] <= 0:
				e["echo"] = {}
				if hero_hp > 0.0:
					_throw_back(e, events)
	_check_fall(e, state, events)


func _fail_boss(state: PlayerState, events: Array[Dictionary], reason: String) -> void:
	boss_active = false
	enemies = enemies.filter(func(e): return not e["boss"])
	if state.settings.get("auto_boss", false):
		state.lap_done = false # another lap earns another attempt
	events.append({"type": "boss_failed", "reason": reason})
	_end_run(RUN_LINGER)


func _fail_trial(events: Array[Dictionary], reason: String) -> void:
	trial_active = false
	enemies = enemies.filter(func(e): return not e["trial"])
	events.append({"type": "trial_failed", "reason": reason})
	_end_run(RUN_LINGER)


# --- Estimates (offline earnings, pacing) --------------------------------------

const STEP_ON := 0.15 ## Seconds he loses on the way to each enemy he swings at, however weak they are.
const SKILLS_COUNT := 0.7 ## Share of his skills' damage that counts against a line: the rest falls on enemies already nearly dead, or waits for its moment.


## Seconds per wave on `stage`: the run up to it and the fight through the line, which his swings and his skills share. Fitted to
## live laps of the year sim's knights with all kinds of skills. A swing that goes through to the next enemy saves him part of the
## step there, and what a skill fells costs him no swing at all.
## He gets ready for the next swing after the last while he runs up to the next wave.
static func seconds_per_wave(hero_stats: Dictionary, stage: int) -> float:
	var size := Balance.wave_size(stage)
	var hp := Balance.wave_hp(stage) / size
	if Stats.has_form(hero_stats, "killing_blow"):
		hp *= 1.0 - Forms.pct("killing_blow", 1)
	var parts := Stats.damage_parts(hero_stats, hp, size)
	var by_swings: float = 1.0 / (hp / maxf(parts["swings"], 0.001) + STEP_ON / (1.0 + parts["cleave"]))
	var by_skills: float = parts["skills"] * SKILLS_COUNT / hp
	return size / (by_swings + by_skills) - 1.0 / hero_stats["atk_speed"] \
		+ (SPAWN_X - ATTACK_RANGE) / (RUN_SPEED * (1.0 + Stats.run_bonus(hero_stats)))


## Seconds a lap takes beyond its waves: the run to the chest, a moment there and the fade.
static func lap_break() -> float:
	return (CHEST_X - ATTACK_RANGE) / RUN_SPEED + RUN_LINGER + FADE_TIME * 0.5


## Seconds for a whole lap of a stage: its waves, its chest and the fade.
static func seconds_per_lap(hero_stats: Dictionary, stage: int) -> float:
	return Balance.WAVES * seconds_per_wave(hero_stats, stage) + lap_break()


## Kills' worth of gold and EXP (Balance.enemy_gold, kill_exp) per second while farming a stage, the chests included.
static func farm_rate(hero_stats: Dictionary, stage: int) -> float:
	return (Balance.WAVES + chest_waves(hero_stats)) * Balance.wave_pay(stage) / seconds_per_lap(hero_stats, stage)


## Kills' worth of gold and EXP earned while away, farming the current stage (chests
## included), capped at `cap_hours`.
static func offline_kills(hero_stats: Dictionary, stage: int, seconds: float,
		cap_hours := Balance.OFFLINE_CAP_HOURS) -> float:
	var t := clampf(seconds, 0.0, cap_hours * 3600.0)
	return t * farm_rate(hero_stats, stage)


## Gold earned while away, farming the current stage, capped at `cap_hours`.
static func offline_gold(hero_stats: Dictionary, stage: int, seconds: float,
		cap_hours := Balance.OFFLINE_CAP_HOURS) -> float:
	return floor(offline_kills(hero_stats, stage, seconds, cap_hours) * Balance.enemy_gold(stage) * hero_stats["gold_find"])


## EXP earned while away, the same way as offline_gold.
static func offline_exp(hero_stats: Dictionary, stage: int, seconds: float,
		cap_hours := Balance.OFFLINE_CAP_HOURS) -> float:
	return floor(offline_kills(hero_stats, stage, seconds, cap_hours) * Balance.kill_exp(stage) * hero_stats["exp_find"])

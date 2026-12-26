class_name Stats
extends RefCounted
## Turns a PlayerState into final combat stats.


## Total % bonus for one gear stat: the equipped item plus every owned item's owned effect.
static func gear_pct(state: PlayerState, slot: String) -> float:
	var total := 0.0
	for rank in Balance.RANKS:
		if not state.items.has(GearDB.item_id(slot, rank)):
			continue
		var effect := Armory.effect_of(state, slot, rank)
		total += effect * Balance.OWNED_EFFECT_RATIO
		if state.equipped[slot] == rank:
			total += effect
	return total


## `bonus` multiplies Gold and EXP: the Fireside's rest, for a stretch it covers (Fireside.bonus).
static func compute(state: PlayerState, bonus := 1.0) -> Dictionary:
	var g := state.growth
	var rank_mult := Promotion.multiplier(state.rank)
	var atk_pct: float = gear_pct(state, "weapon") + Balance.POWER_TRAINING_PCT * state.training["power"] \
		+ Techniques.total(state, "atk_pct") + skill_owned_pct(state) + HeroLevel.pct(state, "might")
	var hp_pct: float = gear_pct(state, "armor") + Balance.VITALITY_TRAINING_PCT * state.training["vitality"] \
		+ Techniques.total(state, "hp_pct") + HeroLevel.pct(state, "fortitude")

	var s := {}
	s["atk"] = (Balance.BASE_ATK + Balance.ATK_PER_LEVEL * g["atk"]) * (1.0 + atk_pct / 100.0) * rank_mult
	s["hp"] = (Balance.BASE_HP + Balance.HP_PER_LEVEL * g["hp"]) * (1.0 + hp_pct / 100.0) * rank_mult
	s["regen"] = (Balance.BASE_REGEN + Balance.REGEN_PER_LEVEL * g["regen"]) * (1.0 + hp_pct / 100.0) * rank_mult \
		* (1.0 + Techniques.total(state, "regen_pct") / 100.0)
	s["crit_rate"] = minf(Balance.BASE_CRIT_RATE + Balance.CRIT_RATE_PER_LEVEL * g["crit_rate"]
		+ Techniques.total(state, "crit_rate") / 100.0, 1.0)
	s["crit_dmg"] = Balance.BASE_CRIT_DMG + Balance.CRIT_DMG_PER_LEVEL * g["crit_dmg"] \
		+ (gear_pct(state, "ring") + Techniques.total(state, "crit_dmg_pct")) / 100.0
	s["atk_speed"] = Balance.BASE_ATK_SPEED * (1.0 + Balance.ATK_SPEED_PER_LEVEL * g["atk_speed"]) \
		* (1.0 + Techniques.total(state, "atk_speed_pct") / 100.0)
	s["gold_find"] = (1.0 + (gear_pct(state, "amulet") + Techniques.total(state, "gold_pct")
		+ HeroLevel.pct(state, "fortune")) / 100.0) * bonus
	s["exp_find"] = (1.0 + HeroLevel.pct(state, "fortune") / 100.0) * bonus
	s["skill_dmg"] = 1.0 + (Techniques.total(state, "skill_pct") + innate_pct(state)) / 100.0
	s["cdr"] = minf(Techniques.total(state, "cdr") / 100.0, 0.5) ## Fraction cooldowns are shortened by.
	s["skills"] = loadout(state)
	s["boss_skills"] = loadout(state, true)
	s["dps"] = estimated_dps(against_boss(s)) # one enemy to fight for long: a boss
	s["power"] = combat_power(s)
	return s


## ATK % from every owned skill's owned effect.
static func skill_owned_pct(state: PlayerState) -> float:
	var t := 0.0
	for id in state.skills:
		t += SkillDB.owned_atk_pct(id, state.skills[id]["level"])
	return t


## Skill damage % from owned innate skills (Void Heart), which need no slot.
static func innate_pct(state: PlayerState) -> float:
	var t := 0.0
	for id in state.skills:
		if not SkillDB.slotted(id):
			t += SkillDB.power(id, state.skills[id]["level"])
	return t


## The equipped skills of a set (Farming, or Bosses) as [{"id", "level"}], in slot order.
static func loadout(state: PlayerState, boss := false) -> Array:
	return with_levels(state, SkillBook.active(state, boss))


## Skill ids as [{"id", "level"}].
static func with_levels(state: PlayerState, ids: Array) -> Array:
	return ids.map(func(id): return {"id": id, "level": state.skills[id]["level"]})


## `s` with the Bosses set as its skills, for estimates of a boss fight or a Trial.
static func against_boss(s: Dictionary) -> Dictionary:
	return s.merged({"skills": s["boss_skills"]}, true)


## Average damage per normal hit, counting crits.
static func avg_hit(s: Dictionary) -> float:
	return s["atk"] * (1.0 + s["crit_rate"] * (s["crit_dmg"] - 1.0))


const EXECUTE_SHARE := 0.3 ## Share of an executing skill's (Void Rend's) casts that land on an enemy low enough.
const OPENER_SHARE := 0.3 ## Share of a first-strike skill's casts that land on an enemy still out of sword reach.

const LINE_PARRIES := 0.4 ## Share of the time a parry finds a blow to turn against a line, which mostly falls before it strikes.


## Rough single-target damage per second including skills (for offline gold,
## combat power and the pacing simulation; the battle itself casts for real).
## With `foe_hp` it's against a line of `crowd` enemies with that much health each: a blow does no more than the
## enemy has left, and an area skill hits all of those it reaches.
static func estimated_dps(s: Dictionary, foe_hp := INF, crowd := 1) -> float:
	var parts := damage_parts(s, foe_hp, crowd)
	return parts["swings"] + parts["skills"]


## The same in its parts: {"swings", "skills": damage a second from each, "cleave": the share of each swing that also hits the next enemy}.
static func damage_parts(s: Dictionary, foe_hp := INF, crowd := 1) -> Dictionary:
	var hit := avg_hit(s)
	var atk_buff := 0.0
	var speed_buff := 0.0
	var crit_buff := 0.0
	var skill_dps := 0.0
	var landed := [] ## The damage skills' casts: [id, damage of each of its hits against a plain one's, hits, casts a second].
	var vuln := 0.0 ## Average extra damage taken from armor break and embers.
	var swing_bonus := 0.0 ## How much harder plain swings hit (Battle Tempo), as a fraction.
	var frenzy := [0.0, 0.0, 0.0] ## Its share of the time, how much harder his swings hit in it and how much faster they come, as fractions.
	var cleave := 0.0 ## Share of each swing that also hits the next enemy of a line (Frenzy), on average.
	var swing_proc := 0.0 ## Extra hits (in % ATK) every-Nth-swing passives add to each swing.
	var moon := {} ## The equipped Full Moon, or {}.
	var casts := 0.0 ## Skills cast a second (what fills the moon)...
	var big := [0.0, 0.0] ## ...and its big hits: a second, and what they deal.
	var any := [0.0, 0.0] ## The same of all damage skills, which use the moon when there's no big hit.
	var charge := 0.0 ## Support skills: share of each skill's cooldown refunded per second.
	for sk in s["skills"]:
		var info := SkillDB.info(sk["id"])
		if info["kind"] == "support":
			charge += SkillDB.power(sk["id"], sk["level"]) / 100.0 / (info["cooldown"] * (1.0 - s["cdr"]))
	for sk in s["skills"]:
		var info := SkillDB.info(sk["id"])
		if info["kind"] == "passive":
			var pp := SkillDB.power(sk["id"], sk["level"]) / 100.0
			match info["trigger"]:
				"swing_n" when SkillDB.effect(sk["id"]).get("kind", "") == "tempo":
					swing_bonus += pp * (SkillDB.TEMPO_SHARE if foe_hp == INF else 1.0) # he goes from line to line at full tempo
					speed_buff += SkillDB.tempo_speed(sk["id"])
				"moon": moon = sk
				"heat":
					atk_buff += SkillDB.heat_bonus(sk["id"], sk["level"])
					skill_dps += hit * SkillDB.heat_burn(sk["id"]) / 100.0 if foe_hp == INF else 0.0 # a line dies before it burns
				"swing_n":
					swing_proc += pp / info["every"]
					atk_buff += SkillDB.stack_bonus(sk["id"], s["atk_speed"])
				# Assumes the knight is struck all the time, as against a boss or a tough pack:
				# on stages where he runs through one-blow enemies Riposte adds less than this.
				"parry": skill_dps += minf(hit * (pp * s["skill_dmg"] + SkillDB.effect(sk["id"])["pct"] / 100.0), foe_hp) \
					* minf(1.0 / Combat.ENEMY_ATTACK_INTERVAL, 1.0 / (info["cooldown"] * (1.0 - s["cdr"]))) \
					* (1.0 if foe_hp == INF else LINE_PARRIES)
			continue
		if info["kind"] in ["support", "heal"]: # a heal's casts depend on the fight: not counted
			casts += 1.0 / (info["cooldown"] * (1.0 - s["cdr"])) if info["kind"] == "support" else 0.0
			continue
		# A support skill refunds charge x cd seconds a second: casts come (1 + charge x cd) as often.
		var cd: float = info["cooldown"] * (1.0 - s["cdr"])
		cd /= 1.0 + charge * cd
		if foe_hp < INF and SkillDB.effect(sk["id"]).get("kind", "") == "breach": # it comes back sooner for each it fells
			var breach := SkillDB.effect(sk["id"])
			if hit * s["skill_dmg"] * SkillDB.power(sk["id"], sk["level"]) / 100.0 >= foe_hp:
				cd -= minf(mini(crowd, SkillDB.reach(sk["id"])) * breach["cut"], breach["most"])
		var p := SkillDB.power(sk["id"], sk["level"]) / 100.0
		var eff := SkillDB.effect(sk["id"])
		var extra := 1.0 ## Second effects that add damage to the cast itself.
		match eff.get("kind", ""):
			"bleed", "burn": extra += eff["pct"] / 100.0
			"hunger": extra += (eff["boss"] - 1.0) * eff["pct"] / 100.0 # one boss: the estimate is for a single target
			"opener": extra += eff["pct"] / 100.0 * OPENER_SHARE
			"cinders": extra += eff["pct"] / 100.0 * (1.0 + eff["each"] / 100.0) if foe_hp == INF else 0.0 # a line has mostly fallen by then
			"armor_break" when foe_hp < INF: skill_dps += foe_hp * (1.0 - 1.0 / (1.0 + eff["pct"] / 100.0)) / cd # one enemy of the line falls sooner
			"armor_break": vuln += eff["pct"] / 100.0 * minf(eff["time"] / cd, 1.0)
			"ember": vuln += SkillDB.ember_share(sk["id"], cd) if foe_hp == INF else 0.0 # it falls before the ember bursts
		casts += 1.0 / cd
		match info["kind"]:
			"strike", "aoe":
				landed.append([sk["id"], p * s["skill_dmg"] * extra, SkillDB.hit_total(sk["id"]), 1.0 / cd])
			"buff":
				var uptime := minf(info["duration"] / cd, 1.0)
				p = SkillDB.buff_power(sk["id"], sk["level"], SkillDB.WOUND_SHARE) / 100.0
				match info["stat"]:
					"atk": atk_buff += p * uptime
					"atk_speed": speed_buff += p * uptime
					"crit_rate": crit_buff += p * uptime
					"swing": # harder and faster at the same time
						var faster: float = info["speed"] / 100.0
						if foe_hp < INF:
							frenzy = [uptime, p, faster]
							cleave += eff["pct"] / 100.0 * uptime if crowd > 1 else 0.0
						else:
							speed_buff += faster * uptime
							swing_bonus += p * uptime * (1.0 + faster) / (1.0 + faster * uptime)
	var crit_rate := minf(s["crit_rate"] + crit_buff, 1.0)
	var buffed_hit: float = s["atk"] * (1.0 + atk_buff) * (1.0 + crit_rate * (s["crit_dmg"] - 1.0))
	var buff_ratio := buffed_hit / hit if hit > 0.0 else 1.0 # skills hit harder while buffs are up too
	for cast in landed:
		var dealt: float = hit * cast[1] * cast[2]
		if foe_hp < INF:
			dealt = _dealt_to_line(cast[0], cast[1], cast[2], buffed_hit / (1.0 + crit_rate * (s["crit_dmg"] - 1.0)), crit_rate, s["crit_dmg"],
				foe_hp, crowd) / maxf(buff_ratio, 0.001)
		skill_dps += dealt * cast[3]
		for tally in [any, big] if SkillDB.big_hit(cast[0]) else [any]:
			tally[0] += cast[3]
			tally[1] += dealt * cast[3]
	if not moon.is_empty() and any[0] > 0.0:
		var spent: Array = big if big[0] > 0.0 else any
		var full: float = casts / (SkillDB.info(moon["id"])["every"] + 1.0) # the cast that uses it doesn't fill it
		skill_dps += spent[1] * minf(full / spent[0], 1.0) * SkillDB.power(moon["id"], moon["level"]) / 100.0
	var swing_dps: float = buffed_hit * s["atk_speed"] * (1.0 + speed_buff)
	var proc_dps: float = swing_dps * swing_proc * s["skill_dmg"]
	swing_dps *= 1.0 + swing_bonus
	if foe_hp < INF:
		var plain: float = s["atk"] * (1.0 + atk_buff) * (1.0 + swing_bonus + swing_proc * s["skill_dmg"])
		var falls: float = (1.0 - frenzy[0]) * (1.0 + speed_buff) / swings_to_kill(foe_hp / maxf(plain, 0.001), crit_rate, s["crit_dmg"])
		if frenzy[0] > 0.0: # in it he fells some at a blow that take him two outside it: an average blow would hide that
			plain += s["atk"] * (1.0 + atk_buff) * frenzy[1]
			falls += frenzy[0] * (1.0 + speed_buff + frenzy[2]) / swings_to_kill(foe_hp / maxf(plain, 0.001), crit_rate, s["crit_dmg"]) \
				* (1.0 + cleave / frenzy[0])
		swing_dps = s["atk_speed"] * falls * foe_hp
		proc_dps = 0.0
	return {"swings": (swing_dps + proc_dps) * (1.0 + vuln), "skills": skill_dps * buff_ratio * (1.0 + vuln),
		"cleave": cleave}


## About how many seconds he stands against a boss or Trial monster whose blows average `atk`, up to `limit`: his HP against
## its blows, with what his skills (s["skills"]) turn aside and heal.
static func lasts(s: Dictionary, atk: float, limit: float) -> float:
	const VIGIL_SHARE := 0.8 # of its full guard, while it fills
	var hp: float = s["hp"]
	var taken := 1.0 # share of its blows that gets through
	var slowed := 1.0 # how much longer a round of its blows takes, as it staggers
	var heals: float = s["regen"]
	for sk in s["skills"]:
		var info := SkillDB.info(sk["id"])
		var p := SkillDB.power(sk["id"], sk["level"]) / 100.0
		var cd: float = maxf(info["cooldown"] * (1.0 - s["cdr"]), 0.1)
		var eff := SkillDB.effect(sk["id"])
		match info.get("trigger", info["kind"]):
			"guard": taken *= 1.0 - minf(p * info["max"], 0.9) * VIGIL_SHARE
			"parry": # it turns the special of each round aside, and the monster staggers
				taken *= 1.0 - Combat.SPECIAL_MULT * info["blocks"] / 100.0 / Combat.SPECIAL_EVERY
				slowed += Combat.STAGGER_TIME / (Combat.SPECIAL_EVERY * Combat.BOSS_ATTACK_INTERVAL)
			"heal": heals += hp * p * (2.0 if eff.get("kind", "") == "recover" else 1.0) / cd
		match eff.get("kind", ""):
			"stun": slowed += eff["time"] / cd
			"crit_heal": heals += hp * eff["pct"] / 100.0 * s["atk_speed"] * minf(s["crit_rate"] + p, 1.0) * minf(info["duration"] / cd, 1.0)
			"hp_cost": hp *= 1.0 - eff["pct"] / 100.0
	var lost := atk * taken / (slowed * Combat.BOSS_ATTACK_INTERVAL) - heals
	return limit if lost * limit <= hp else hp / lost


## How much faster he runs on average with his skills (Frenzy), as a fraction.
static func run_bonus(s: Dictionary) -> float:
	var out := 0.0
	for sk in s["skills"]:
		var info := SkillDB.info(sk["id"])
		if info.has("run"):
			out += info["run"] / 100.0 * minf(info["duration"] / (info["cooldown"] * (1.0 - s["cdr"])), 1.0)
	return out


## Swings it takes on average to fell an enemy with `hp` times a plain hit's health, whose last blow and crits are partly wasted.
## Late in the year a crit is worth hundreds of plain hits, so an enemy with a little more health than one takes two.
static func swings_to_kill(hp: float, crit_rate: float, crit_dmg: float) -> float:
	const STEPS := 60 # its health is counted in this many steps at most...
	const MANY := 6 # ...unless it takes this many crits: then what's wasted is about half a blow, a crit's share weighing more
	if hp > STEPS and hp > MANY * crit_dmg:
		var average := 1.0 + crit_rate * (crit_dmg - 1.0)
		return hp / average + (1.0 + crit_rate * (crit_dmg * crit_dmg - 1.0)) / (2.0 * average * average)
	var step := maxf(hp / STEPS, 1.0)
	var plain := 1.0 / step # ...so a plain hit takes one off, or has this chance to
	var crit := crit_dmg / step
	var left := hp / step
	var needed := [0.0] # by steps left
	for i in range(1, ceili(left) + 1):
		var after_crit := left - ceili(left) + i - crit # `left` is what the last step stands for
		needed.append((1.0 + (1.0 - crit_rate) * plain * needed[i - 1] + crit_rate * needed[maxi(ceili(after_crit - 0.0001), 0)])
			/ (1.0 - (1.0 - crit_rate) * (1.0 - plain)))
	return maxf(needed[-1], 1.0)


## What a cast of the damage skill `id` takes off a line of `crowd` enemies with `foe_hp` each: `share` x a plain hit
## (`plain`) for each of `hits`, no more than there is.
static func _dealt_to_line(id: String, share: float, hits: float, plain: float, crit_rate: float, crit_dmg: float,
		foe_hp: float, crowd: int) -> float:
	var info := SkillDB.info(id)
	var reach := SkillDB.reach(id) if info.has("rush") else mini(SkillDB.reach(id), SkillDB.SCREEN_REACH - 1) # four of a line are on screen
	# It's cast anywhere from the first of the line to the last: the average it finds within its reach.
	var in_reach := float(crowd + 1) / 2.0 if reach >= crowd else reach * (crowd - (reach - 1) / 2.0) / crowd
	var whole := plain * share * hits
	if info["kind"] == "aoe":
		if crowd < 2 and not info.has("rush"):
			return 0.0
		if info.has("pulls"):
			whole *= 1.0 + (in_reach - 1) * SkillDB.effect(id)["pct"] / 100.0
		return in_reach * ((1.0 - crit_rate) * minf(whole, foe_hp) + crit_rate * minf(whole * crit_dmg, foe_hp))
	var most: float = foe_hp * (in_reach if info.has("beat") else 1.0) # a draw's cuts go round
	return (1.0 - crit_rate) * minf(whole, most) + crit_rate * minf(whole * crit_dmg, most)


## One number summarizing strength: damage per second plus a share of HP.
static func combat_power(s: Dictionary) -> float:
	return floor(s["dps"] * 10.0 + s["hp"])


## A stat from compute() as the player reads it: "2.07K", "8.2%", "723%", "1.00/s".
static func text(stat: String, value: float) -> String:
	match stat:
		"crit_rate": return "%.1f%%" % (value * 100.0)
		"crit_dmg": return percent(value * 100.0)
		"atk_speed": return "%.2f/s" % value
		"regen": return short(value) + "/s"
		"gold_find", "exp_find": return "+" + percent(value * 100.0 - 100.0)
	return short(value)


## A whole percentage, shortened once it gets long: "854%", "150K%".
static func percent(p: float) -> String:
	return ("%d" % roundi(p) if absf(p) < 10000.0 else short(p)) + "%"


## "before → after" for an upgrade preview. When the two read the same once rounded
## (a small step on a big number), it's "before (+gain%)" instead.
static func change_text(stat: String, before: float, after: float) -> String:
	var a := text(stat, before)
	var b := text(stat, after)
	if a == b and before > 0.0:
		return "%s (+%s%%)" % [a, String.num((after / before - 1.0) * 100.0, 2)]
	return "%s → %s" % [a, b]


## Short, readable big numbers: 1234 -> "1.23K", 5e9 -> "5.00B".
static func short(n: float) -> String:
	var units := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var i := 0
	var v := absf(n)
	while v >= 1000.0 and i < units.size() - 1:
		v /= 1000.0
		i += 1
	var sign := "-" if n < 0 else ""
	if i == 0:
		return sign + str(int(floor(v)))
	return sign + ("%.2f" % v if v < 10 else ("%.1f" % v if v < 100 else "%d" % int(v))) + units[i]

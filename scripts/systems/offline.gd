class_name Offline
extends RefCounted
## Offline earnings: the Gold and EXP the knight earns while the game isn't running. Paid at a cold
## start (time since the last save) and on coming back to a game the phone kept in memory but froze
## in the background (the gap between two frames, found by `gap`).

const MIN_SECONDS := 60.0 ## A shorter absence (a quick look at another app) pays nothing.

var _last_frame := 0.0 ## Unix time of the last frame seen, 0 before the first.


## Seconds since the last call, or 0 on the first. Called every frame, so it only grows past a
## frame's length when the game wasn't running: time that the live battle never played.
func gap(now: float) -> float:
	var seconds := now - _last_frame if _last_frame > 0.0 else 0.0
	_last_frame = now
	return maxf(seconds, 0.0) # a clock set back pays nothing


## Pays `state` for `seconds` away until `now` (unix time), up to its rank's cap (`Promotion.offline_hours`).
## The Fireside's rest counts only for the part of it that fell in the paid time. Returns what was paid, for the Welcome back screen ({gold, exp, seconds, from_level}), or {} if nothing was.
static func collect(state: PlayerState, seconds: float, now := 0.0) -> Dictionary:
	if seconds <= MIN_SECONDS:
		return {}
	var cap := Promotion.offline_hours(state.rank)
	var stats := Stats.compute(state)
	var paid := minf(seconds, cap * 3600.0)
	var rested := Fireside.rested_during(state, now - seconds, paid) if now > 0.0 else 0.0
	var worth := paid + rested * Fireside.REST_BONUS
	var gold := Combat.offline_gold(stats, state.stage, worth, INF)
	if gold <= 0:
		return {}
	var exp_gain := Combat.offline_exp(stats, state.stage, worth, INF)
	var from_level := state.hero_level
	state.gold += gold
	HeroLevel.add_exp(state, exp_gain)
	return {"gold": gold, "exp": exp_gain, "seconds": paid, "from_level": from_level}

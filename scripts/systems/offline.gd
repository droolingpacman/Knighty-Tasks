class_name Offline
extends RefCounted
## Offline earnings: the Gold and EXP the knight earns while the game isn't running. Worked out at a cold
## start (time since the last save) and on coming back to a game the phone kept in memory but froze
## in the background (the gap between two frames, found by `gap`). They wait in the save (PlayerState.spoils)
## until the player taps the sack over the battle (SpoilsButton).

const MIN_SECONDS := 60.0 ## A shorter absence (a quick look at another app) earns nothing.

var _last_frame := 0.0 ## Unix time of the last frame seen, 0 before the first.


## Seconds since the last call, or 0 on the first. Called every frame, so it only grows past a
## frame's length when the game wasn't running: time that the live battle never played.
func gap(now: float) -> float:
	var seconds := now - _last_frame if _last_frame > 0.0 else 0.0
	_last_frame = now
	return maxf(seconds, 0.0) # a clock set back earns nothing


## How many more seconds away the sack has room for: its rank's cap (`Promotion.offline_hours`) counts for everything waiting.
static func room(state: PlayerState) -> float:
	return maxf(Promotion.offline_hours(state.rank) * 3600.0 - state.spoils["seconds"], 0.0)


static func is_waiting(state: PlayerState) -> bool:
	return state.spoils["gold"] > 0.0


## Adds what `seconds` away until `now` (unix time) earned to what waits, as far as there's room. The Fireside's rest
## counts only for the part of it that fell in the time that earned. Returns whether anything was added.
static func gather(state: PlayerState, seconds: float, now := 0.0) -> bool:
	if seconds <= MIN_SECONDS:
		return false
	var counted := minf(seconds, room(state))
	var rested := Fireside.rested_during(state, now - seconds, counted) if now > 0.0 else 0.0
	var worth := counted + rested * Fireside.REST_BONUS
	var stats := Stats.compute(state)
	var gold := Combat.offline_gold(stats, state.stage, worth, INF)
	if gold <= 0.0:
		return false
	state.spoils["gold"] += gold
	state.spoils["exp"] += Combat.offline_exp(stats, state.stage, worth, INF)
	state.spoils["seconds"] += counted
	return true


## Pays everything that waits and empties the sack. Returns what was paid ({gold, exp, seconds, from_level}), or {} if nothing waited.
static func collect(state: PlayerState) -> Dictionary:
	if not is_waiting(state):
		return {}
	var paid := state.spoils.duplicate()
	paid["from_level"] = state.hero_level
	for key in state.spoils:
		state.spoils[key] = 0.0
	state.gold += paid["gold"]
	HeroLevel.add_exp(state, paid["exp"])
	return paid

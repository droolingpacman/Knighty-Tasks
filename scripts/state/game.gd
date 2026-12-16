extends Node
## Autoload "Game": owns the PlayerState and the battle simulation, saves and
## loads, and tells the UI when things change.

signal changed ## Currencies, upgrades or gear changed: refresh UI.
signal look_changed ## Appearance or equipped gear look changed: rebuild hero palette.
signal combat_events(events: Array) ## Fired every frame with Combat events.
signal offline_reward(gold: float, seconds: float) ## Shown once after loading.

const SAVE_PATH := "user://save.json"
const AUTOSAVE_SECONDS := 20.0

var state := PlayerState.new_game()
var combat: Combat
var rng := RandomNumberGenerator.new()

var _autosave_timer := 0.0
var _pending_offline := {}


func _ready() -> void:
	rng.randomize()
	load_game()
	combat = Combat.new(Stats.compute(state))


func _process(delta: float) -> void:
	var events := combat.step(delta, state, rng)
	if not events.is_empty():
		combat_events.emit(events)
		for e in events:
			if e["type"] in ["kill", "stage_clear"]:
				changed.emit()
				break
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_SECONDS:
		_autosave_timer = 0.0
		save_game()
	if not _pending_offline.is_empty() and is_inside_tree():
		offline_reward.emit(_pending_offline["gold"], _pending_offline["seconds"])
		_pending_offline = {}


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		save_game()


## Call after anything that changes stats (upgrades, gear).
func stats_changed() -> void:
	combat.set_stats(Stats.compute(state))
	changed.emit()


func gear_changed() -> void:
	stats_changed()
	look_changed.emit()


func save_game() -> void:
	state.last_seen = int(Time.get_unix_time_from_system())
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state.to_dict()))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file unreadable; starting fresh.")
		return
	state = PlayerState.from_dict(data)
	var away := Time.get_unix_time_from_system() - state.last_seen
	if state.last_seen > 0 and away > 60:
		var gold := Combat.offline_gold(Stats.compute(state), state.stage, away)
		if gold > 0:
			state.gold += gold
			_pending_offline = {"gold": gold, "seconds": minf(away, Balance.OFFLINE_CAP_HOURS * 3600)}


## Wipes progress (used by the settings screen and for testing).
func reset_game() -> void:
	state = PlayerState.new_game()
	combat = Combat.new(Stats.compute(state))
	save_game()
	gear_changed()

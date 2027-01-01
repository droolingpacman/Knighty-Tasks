extends Node
## Autoload "Game": owns the PlayerState and the battle simulation, saves and
## loads, and tells the UI when things change.

signal changed ## Currencies, upgrades or gear changed: refresh UI.
signal look_changed ## Appearance or equipped gear look changed: rebuild hero palette.
signal combat_events(events: Array) ## Fired every frame with Combat events.
signal journal_changed ## A task was added, edited or logged.
signal favor_claimed(reward: Dictionary) ## One of Vesper's Favors paid out: {"stars", "scrolls"}.
signal promoted(rank: int) ## Won a rank: its screen comes up (PromotionScreen).
signal toast(text: String, color: Color) ## Short message shown over the battle.

const SAVE_PATH := "user://save.json"
const JOURNAL_PATH := "user://journal.json" ## Real-life history: kept apart from game progress.
const AUTOSAVE_SECONDS := 20.0
const SAVER_FPS := 60 ## Most frames a second with Settings › Battery saver on.
const MAX_STEP := 0.25 ## Longest frame the battle plays; a longer gap earns as offline time.

var state := PlayerState.new_game()
var journal: Journal
var combat: Combat
var rng := RandomNumberGenerator.new()

var update_plan := {} ## The last update check (Updates.plan), shared with Settings.
var updater := UpdateClient.new() ## Checks and downloads for Settings, here so they go on when it's closed.

var _autosave_timer := 0.0
var _load_notes: Array[String] = [] ## What went wrong loading the saves, told once the screens are up.
var _offline := Offline.new()
var _rested := false ## Whether the fight's stats count the Fireside's rest.


func _ready() -> void:
	rng.randomize()
	add_child(updater)
	updater.checked.connect(func(plan: Dictionary): update_plan = plan)
	updater.done.connect(_on_update_downloaded)
	load_game()
	apply_frame_rate()
	load_journal()
	combat = Combat.new(current_stats())
	# Once the screens are up, announce any outfit earned while away.
	get_tree().create_timer(1.5).timeout.connect(check_outfits)
	get_tree().create_timer(1.5).timeout.connect(_tell_load_notes)
	get_tree().create_timer(4.0).timeout.connect(_check_for_update)


func _process(delta: float) -> void:
	_catch_up()
	Fireside.settle(state, Time.get_unix_time_from_system())
	if _rested != (Fireside.rest_left(state, Time.get_unix_time_from_system()) > 0.0):
		stats_changed() # it wore off
	var events := combat.step(minf(delta, MAX_STEP), state, rng)
	if not events.is_empty():
		Vesper.note_battle(state, events)
		combat_events.emit(events)
		for e in events:
			if e["type"] == "promoted":
				stats_changed()
				look_changed.emit()
				save_game()
				promoted.emit(e["rank"])
			elif e["type"] == "level_up":
				announce_level(e["from"], e["level"])
		for e in events:
			if e["type"] in ["kill", "chest_opened", "stage_clear", "trial_failed"]:
				changed.emit()
				break
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_SECONDS:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		save_game()
		schedule_reminders()
		Boot.confirm() # a quick look often ends before Boot's own timer
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		Notifier.cancel_all() # Back in the app: no "pack is full" while playing.


## Puts aside what the knight earned while the game didn't run but stayed open: Android freezes a game in the
## background without closing it, and coming back resumes it where it was. (For a game the phone closed
## instead, load_game does it at the next start.)
func _catch_up() -> void:
	var now := Time.get_unix_time_from_system()
	if Offline.gather(state, _offline.gap(now), now):
		changed.emit()
		save_game()


## Caps the frames drawn while Settings › Battery saver is on; otherwise the phone's screen sets the pace.
func apply_frame_rate() -> void:
	Engine.max_fps = SAVER_FPS if state.settings["battery_saver"] else 0


## Pays what was earned while away, and saves at once so it can't be paid twice. Returns it (Offline.collect).
func collect_spoils() -> Dictionary:
	var paid := Offline.collect(state)
	if paid.is_empty():
		return paid
	save_game()
	stats_changed()
	if paid["from_level"] < state.hero_level:
		announce_level(paid["from_level"], state.hero_level)
	return paid


## Hands the phone the next week of reminders (see Reminders).
func schedule_reminders() -> void:
	var now := int(Time.get_unix_time_from_system())
	Notifier.sync(Reminders.plan(state, journal, now, Time.get_datetime_dict_from_system(), DayKey.today()), now)


## The knight's stats right now, the Fireside's rest included.
func current_stats() -> Dictionary:
	var bonus := Fireside.bonus(state, Time.get_unix_time_from_system())
	_rested = bonus > 1.0
	return Stats.compute(state, bonus)


## Call after anything that changes stats (upgrades, gear).
func stats_changed() -> void:
	combat.set_stats(current_stats())
	changed.emit()


func gear_changed() -> void:
	stats_changed()
	look_changed.emit()


## Moves the knight to a stage already reached (the region map). Returns whether it moved.
func go_to_stage(stage: int) -> bool:
	if not combat.go_to_stage(state, stage):
		return false
	changed.emit()
	save_game()
	return true


func save_game() -> void:
	state.last_seen = int(Time.get_unix_time_from_system())
	SaveFile.write(SAVE_PATH, state.to_dict())


func load_game() -> void:
	var found := SaveFile.read(SAVE_PATH)
	if found["status"] in ["none", "lost"]:
		if found["status"] == "lost":
			_load_notes.append("Your save couldn't be read. Starting over.")
		return
	state = PlayerState.from_dict(found["data"])
	if state.damaged and found["status"] == "ok":
		state = PlayerState.from_dict(found["data"], SaveFile.read_backup(SAVE_PATH))
	_after_load(SAVE_PATH, found["status"], state.damaged, state.mended, "save")
	if state.last_seen > 0:
		var now := Time.get_unix_time_from_system()
		Fireside.settle(state, now)
		Offline.gather(state, now - state.last_seen, now)


## Keeps a file that loaded whole as the backup, and a copy of a damaged one; says so in a toast later.
func _after_load(path: String, status: String, damaged: bool, mended: bool, what: String) -> void:
	if status == "backup":
		_load_notes.append("Your %s was damaged. Went back to its last backup." % what)
	elif damaged:
		SaveFile.keep_copy(path)
		_load_notes.append(("Part of your %s was damaged. That part went back to the last backup." if mended \
			else "Part of your %s was damaged. The rest is safe.") % what)
	else:
		SaveFile.back_up(path)


func _tell_load_notes() -> void:
	for note in _load_notes:
		toast.emit(note, UITheme.GOLD)
	_load_notes.clear()


# --- Journal -------------------------------------------------------------------

func load_journal() -> void:
	var found := SaveFile.read(JOURNAL_PATH)
	if found["status"] in ["none", "lost"]:
		if found["status"] == "lost":
			_load_notes.append("Your journal couldn't be read. A copy was kept.")
		journal = Journal.new()
		save_journal()
		return
	journal = Journal.from_dict(found["data"])
	if journal.damaged and found["status"] == "ok":
		journal = Journal.from_dict(found["data"], SaveFile.read_backup(JOURNAL_PATH))
	_after_load(JOURNAL_PATH, found["status"], journal.damaged, journal.mended, "journal")


## Saved right away after every change: this is the data that matters most.
func save_journal() -> void:
	SaveFile.write(JOURNAL_PATH, journal.to_dict())


## Checks or unchecks a task on a day and pays out any reward.
func log_task(id: String, day: String, done: bool) -> void:
	var reward := journal.set_done(id, day, done, DayKey.today(), DayKey.minute_now())
	Sound.play("task_check" if done else "task_uncheck")
	save_journal()
	if not reward.is_empty():
		var exp_gain := grant_exp(HeroLevel.task_exp(state, journal.tasks[id]["tier"]))
		grant(reward)
		toast.emit("%s: %s, +%s EXP" % [journal.task_name(id), reward_text(reward), Stats.short(exp_gain)], UITheme.GOLD)
	check_outfits()
	journal_changed.emit()


## Settings › Updates: look for a new build in the background when the game starts.
## Builds made in the editor (build 0) don't check.
func _check_for_update() -> void:
	if not state.settings.get("update_check", true) or int(Boot.apk.get("build", 0)) == 0:
		return
	var client := UpdateClient.new()
	add_child(client)
	client.checked.connect(func(plan: Dictionary):
		client.queue_free()
		if plan["manifest"].is_empty() and not update_plan.is_empty():
			return # couldn't check, but Settings has meanwhile
		update_plan = plan
		if plan["action"] != "none" and not plan.get("retry", false):
			toast.emit("Update ready: see ⚙ Settings › Updates", UITheme.CYAN))
	client.check(state.settings.get("update_channel", "stable"))


## Tells how a download ended when Settings, which shows it itself, is closed.
func _on_update_downloaded(ok: bool, _text: String) -> void:
	if not ok:
		update_plan = {} # check again first: a newer build may have replaced the one it knew
	if get_tree().get_first_node_in_group(SettingsDialog.GROUP):
		return
	toast.emit("%s: see ⚙ Settings › Updates" % ("Update downloaded" if ok else "Download failed"), UITheme.CYAN if ok else UITheme.GOLD)


## Announces outfits unlocked since last time (they're earned by logging).
func check_outfits() -> void:
	for id in Outfits.unlocked(journal):
		if not id in state.outfits_seen:
			state.outfits_seen.append(id)
			toast.emit("Keepsake unlocked: %s!" % Outfits.find(id)["name"], UITheme.CYAN)
			Sound.play("unlock")
			save_game()


func claim_chest() -> void:
	if not journal.claim_chest(DayKey.today()):
		return
	Sound.play("chest")
	save_journal()
	var reward: Dictionary = Journal.CHEST_REWARD.duplicate()
	var stats := current_stats()
	var gold := Combat.offline_gold(stats, state.stage, Journal.CHEST_GOLD_MINUTES * 60.0)
	state.gold += gold
	var exp_gain := grant_exp(HeroLevel.chest_exp(state))
	grant(reward)
	toast.emit("Daily chest! %s, +%s Gold, +%s EXP" % [reward_text(reward), Stats.short(gold), Stats.short(exp_gain)],
		UITheme.CYAN)
	journal_changed.emit()


## Ends an evening's Fireside: keeps the answers, pays, and rests the knight. Returns false if `day` had one.
func finish_fireside(day: String, answers: Dictionary, note: String) -> bool:
	if not journal.add_fireside(day, answers, note):
		return false
	save_journal()
	Fireside.rest(state, Time.get_unix_time_from_system())
	stats_changed()
	grant(Fireside.reward()) # saves the game too
	Sound.play("unlock")
	toast.emit("Rested: +%d%% Gold and EXP for %d hours" % [roundi(Fireside.REST_BONUS * 100.0),
		Fireside.REST_SECONDS / 3600], UITheme.GOLD)
	journal_changed.emit()
	return true


## Adds EXP (Fortune applied), announcing any level up. Returns the EXP given.
func grant_exp(base: float) -> float:
	var amount: float = base * current_stats()["exp_find"]
	var from_level := state.hero_level
	if HeroLevel.add_exp(state, amount) > 0:
		announce_level(from_level, state.hero_level)
	return amount


## A toast and a sound for reaching a new hero level (several at once read "Level 3 → 9!").
func announce_level(from_level: int, level: int) -> void:
	var text := "Level %d!" % level if level == from_level + 1 else "Level %d → %d!" % [from_level, level]
	toast.emit(text, UITheme.GOLD)
	Sound.play("level_up")
	changed.emit()


## Claims the current Vesper's Favor when it's done: Stars, Scrolls and EXP, with a toast.
func claim_favor() -> void:
	var reward := VesperFavors.claim(state, journal)
	if reward.is_empty():
		return
	var exp_gain := grant_exp(reward["exp"])
	reward.erase("exp")
	Sound.play("unlock")
	toast.emit("Favor done! %s, +%s EXP" % [reward_text(reward), Stats.short(exp_gain)], UITheme.GOLD)
	favor_claimed.emit(reward)
	changed.emit() # saved by the autosave or on leaving the app, like other battle progress


func grant(reward: Dictionary) -> void:
	for key in reward:
		state.currencies[key] += reward[key]
	save_game()
	changed.emit()


static func reward_text(reward: Dictionary) -> String:
	var parts := []
	for key in reward:
		parts.append("+%d %s" % [reward[key], Journal.CURRENCY_NAMES.get(key, key)])
	return ", ".join(parts)


# --- Backups -------------------------------------------------------------------

## The whole game as JSON text: {"save": PlayerState, "journal": Journal}, as the saves in tests/saves are.
func backup_text() -> String:
	save_game() # up to this moment, so a restore counts the time away from here
	return JSON.stringify({"save": state.to_dict(), "journal": journal.to_dict()})


## A backup's data as {"save", "journal"}, or {} if the text isn't one. "save" is empty for a backup of the
## Ledger alone, which is what older builds made.
static func read_backup(text: String) -> Dictionary:
	var json := JSON.new() # parse_string would log an engine error for any other text
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	var save = {}
	if data.has("save") or data.has("journal"):
		save = data.get("save")
		if not save is Dictionary or not save.has("gold") or not save.has("stage") or not data.get("journal") is Dictionary:
			return {}
		data = data["journal"]
	if not data.get("tasks") is Dictionary or not data.get("logs") is Dictionary:
		return {}
	return {"save": save, "journal": data}


## Puts a backup (JSON text) in place of the game, or of the Ledger alone if that's all it holds.
## Returns false, with everything as it was, if it isn't a valid backup or can't be written.
func restore_backup(text: String) -> bool:
	var data := read_backup(text)
	if data.is_empty():
		return false
	var restored := Journal.from_dict(data["journal"])
	if data["save"].is_empty():
		restored.keep_paid(journal, DayKey.today())
		if not SaveFile.write(JOURNAL_PATH, restored.to_dict()):
			return false
		journal = restored
		journal_changed.emit()
		return true
	# Save and journal come from one moment, so what was paid since goes with the days it was paid for.
	var knight := PlayerState.from_dict(data["save"])
	for key in Cheats.KEPT_SETTINGS: # they belong to this phone
		knight.settings[key] = state.settings[key]
	if not SaveFile.write(JOURNAL_PATH, restored.to_dict()):
		return false
	if not SaveFile.write(SAVE_PATH, knight.to_dict()):
		save_journal() # the old one again: never half of each
		return false
	load_game() # as a start does: the time since the backup counts as time away
	load_journal()
	_load_notes.append("Backup restored.")
	_start_over()
	get_tree().create_timer(1.5).timeout.connect(_tell_load_notes)
	return true


## Cheats › Reset to a fresh install: deletes the save and the journal and starts over
## as a new install would (the update pack in user://update is left alone, so the build
## stays the same). Keeps Cheats.KEPT_SETTINGS.
func reset_to_fresh_install() -> void:
	Cheats.delete_files([SAVE_PATH, JOURNAL_PATH])
	var fresh := Cheats.fresh_install(state)
	state = fresh["state"]
	journal = fresh["journal"]
	save_game()
	save_journal()
	_start_over()


## Brings everything in line with a state and a journal that were just replaced. Reloads the main scene so
## every panel, the battle and the fight start fresh.
func _start_over() -> void:
	Sound.apply_volumes() # the settings were replaced too
	apply_frame_rate()
	combat = Combat.new(current_stats())
	_autosave_timer = 0.0
	if get_tree().current_scene:
		get_tree().reload_current_scene()

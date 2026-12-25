extends Node
## The Sound autoload: effects and music (made by tools/audio/*.py).
##
##   Sound.play("hit")      plays an effect from assets/audio/sfx/
##   Music follows the battle on its own: "boss" during bosses and Trials,
##   "march" otherwise, with a short crossfade. At the camp (at_camp) it's "camp",
##   with the fire crackling under it.
##
## Volumes come from Settings (0..100) and live on the "Music" and "SFX" buses.

const SFX_DIR := "res://assets/audio/sfx/%s.wav"
const MUSIC_DIR := "res://assets/audio/music/%s.ogg"
const VOICES := 12 ## Effect players shared by every sound.
const FADE := 1.2 ## Music crossfade, seconds.

## name -> [volume dB, most at once, min seconds between starts, pitch wobble].
## Frequent battle sounds are quiet and rate-limited; rare moments are loud.
const SFX := {
	"hit": [-13.0, 3, 0.06, 0.08], "crit": [-8.0, 2, 0.08, 0.05], "kill": [-11.0, 2, 0.08, 0.06],
	"hero_hit": [-12.0, 2, 0.1, 0.06], "hero_died": [-5.0, 1, 1.0, 0.0],
	"boss": [-4.0, 1, 1.0, 0.0], "boss_failed": [-6.0, 1, 1.0, 0.0],
	"roar": [-4.0, 1, 0.5, 0.06], "boss_windup": [-9.0, 1, 0.5, 0.05], "boss_break": [-6.0, 1, 0.3, 0.03], "boss_throw": [-7.0, 1, 0.3, 0.04],
	"trial": [-4.0, 1, 1.0, 0.0], "trial_failed": [-6.0, 1, 1.0, 0.0],
	# One per skill ("skill_" + id); passives that proc often are quieter.
	"skill_cleave": [-8.0, 2, 0.1, 0.04], "skill_lunge": [-8.0, 2, 0.1, 0.04], "skill_heavy_blow": [-11.0, 1, 0.3, 0.06],
	"skill_thrown_dagger": [-12.0, 2, 0.1, 0.06],
	"skill_second_wind": [-9.0, 1, 0.3, 0.0], "skill_shoulder_bash": [-8.0, 1, 0.3, 0.04], "skill_whirlwind": [-8.0, 2, 0.1, 0.04], "skill_vigil": [-14.0, 1, 3.0, 0.0],
	"skill_battle_cry": [-6.0, 1, 0.3, 0.0], "skill_rend": [-7.0, 2, 0.1, 0.04], "skill_riposte": [-10.0, 1, 0.3, 0.06], "skill_battle_tempo": [-12.0, 1, 0.3, 0.0], "skill_breakthrough": [-10.0, 1, 0.2, 0.05],
	"skill_moon_flurry": [-8.0, 1, 0.2, 0.03], "skill_frenzy": [-8.0, 1, 0.3, 0.0], "skill_moonwell": [-9.0, 1, 0.3, 0.0], "skill_full_moon": [-13.0, 1, 0.3, 0.0],
	"skill_ember_wave": [-6.0, 1, 0.2, 0.03], "skill_bloodrite": [-7.0, 1, 0.3, 0.0], "skill_cinderbrand": [-14.0, 1, 0.3, 0.04],
	"skill_heartfire": [-7.0, 1, 0.2, 0.03], "ember_burst": [-7.0, 1, 0.2, 0.04],
	"skill_cinder_step": [-7.0, 1, 0.3, 0.03], "cinder_burst": [-7.0, 1, 0.3, 0.03],
	"skill_void_rend": [-6.0, 1, 0.3, 0.0], "void_close": [-5.0, 1, 0.3, 0.0], "skill_abyssal_pact": [-6.0, 1, 0.3, 0.0],
	"skill_black_sun": [-7.0, 1, 0.3, 0.0], "sun_fall": [-5.0, 1, 0.3, 0.0], "skill_void_heart": [-13.0, 1, 1.0, 0.0],
	"heal": [-10.0, 1, 0.3, 0.0], "promoted": [-3.0, 1, 2.0, 0.0], "stage_clear": [-9.0, 1, 0.5, 0.0],
	"level_up": [-7.0, 1, 0.8, 0.0],
	"coin": [-16.0, 2, 0.08, 0.1],
	"click": [-18.0, 2, 0.03, 0.05], "task_check": [-7.0, 2, 0.05, 0.03], "task_uncheck": [-11.0, 1, 0.05, 0.0],
	"chest": [-5.0, 1, 0.5, 0.0], "summon": [-9.0, 1, 0.1, 0.0], "summon_rare": [-6.0, 1, 0.3, 0.0],
	"upgrade": [-11.0, 3, 0.04, 0.06], "merge": [-8.0, 2, 0.1, 0.03], "awaken": [-6.0, 1, 0.3, 0.0],
	"equip": [-10.0, 2, 0.05, 0.04], "unlock": [-5.0, 1, 0.5, 0.0], "deny": [-12.0, 1, 0.15, 0.0],
	"campfire": [-9.0, 1, 0.0, 0.0], # loops while at the camp
	"meow": [-10.0, 1, 0.5, 0.08], "mrrp": [-9.0, 1, 0.5, 0.06],
	"hoot": [-12.0, 1, 0.5, 0.04], "wings": [-12.0, 1, 0.5, 0.05],
}

var at_camp := false: set = _set_at_camp ## The camp is on screen: its music and fire, and none of the battle's.
var _campfire := AudioStreamPlayer.new()
var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _last := {} ## name -> time of last start
var _music: Array[AudioStreamPlayer] = []
var _track := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_campfire.bus = "SFX"
	add_child(_campfire)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)
	apply_volumes()


func _process(_delta: float) -> void:
	var c = Game.combat if Game.combat else null
	if c != null:
		set_music("camp" if at_camp else "boss" if c.boss_active or c.trial_active else "march")


func _set_at_camp(on: bool) -> void:
	if on == at_camp:
		return
	at_camp = on
	if on and _campfire.stream == null:
		var stream: AudioStreamWAV = _stream(SFX_DIR % "campfire")
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		_campfire.stream = stream
	if on:
		_campfire.volume_db = -40.0
		_campfire.play()
	var t := create_tween()
	t.tween_property(_campfire, "volume_db", SFX["campfire"][0] if on else -40.0, FADE)
	if not on:
		t.tween_callback(func():
			if not at_camp:
				_campfire.stop())


## An effect of the battle's: unheard from the camp.
func play_battle(sfx_name: String) -> void:
	if not at_camp:
		play(sfx_name)


## Plays an effect. Silently skips unknown names and sounds over their limits.
func play(sfx_name: String) -> void:
	var info: Array = SFX.get(sfx_name, [])
	if info.is_empty() or _volume("sfx_vol") <= 0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sfx_name, -10.0)) < info[2]:
		return
	var playing := 0
	var free: AudioStreamPlayer = null
	for p in _players:
		if p.playing:
			if p.get_meta("sfx", "") == sfx_name:
				playing += 1
		elif free == null:
			free = p
	if playing >= info[1] or free == null:
		return
	_last[sfx_name] = now
	free.stream = _stream(SFX_DIR % sfx_name)
	free.volume_db = info[0]
	free.pitch_scale = 1.0 + _rng.randf_range(-info[3], info[3])
	free.set_meta("sfx", sfx_name)
	free.play()


## Switches the music track with a crossfade ("" stops it).
func set_music(track: String) -> void:
	if track == _track:
		return
	_track = track
	var old := _music[0]
	var new := _music[1]
	_music.reverse()
	if track != "":
		var stream: AudioStreamOggVorbis = _stream(MUSIC_DIR % track)
		stream.loop = true
		new.stream = stream
		new.volume_db = -40.0
		new.play()
		create_tween().tween_property(new, "volume_db", 0.0, FADE)
	var t := create_tween()
	t.tween_property(old, "volume_db", -60.0, FADE)
	t.tween_callback(old.stop)


func current_track() -> String:
	return _track


## Reads Settings: music_vol and sfx_vol, 0..100 (0 mutes).
func apply_volumes() -> void:
	for pair in [["Music", "music_vol"], ["SFX", "sfx_vol"]]:
		var bus := AudioServer.get_bus_index(pair[0])
		var v := _volume(pair[1])
		AudioServer.set_bus_mute(bus, v <= 0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v / 100.0, 0.001)))


func _volume(key: String) -> float:
	if Game.state == null:
		return 70.0
	return clampf(float(Game.state.settings.get(key, 70)), 0.0, 100.0)


func _stream(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path)
	return _streams[path]

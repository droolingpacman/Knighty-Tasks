extends TestCase
## The Sound autoload (scripts/state/sound.gd) and the files it plays.


func _sound() -> Node:
	return Engine.get_main_loop().root.get_node("Sound")


func _game() -> Node:
	return Engine.get_main_loop().root.get_node("Game")


func test_every_effect_has_a_file() -> void:
	for sfx_name in _sound().SFX:
		assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % sfx_name), sfx_name)


func test_every_file_is_used() -> void:
	for f in DirAccess.get_files_at("res://assets/audio/sfx"):
		if f.ends_with(".wav"):
			assert_true(_sound().SFX.has(f.get_basename()), f)


func test_every_skill_effect_has_a_sound() -> void:
	for id in SkillDB.SKILLS:
		assert_true(_sound().SFX.has("skill_" + str(SkillDB.SKILLS[id]["fx"])), id)


func test_music_tracks_load() -> void:
	for track in ["march", "boss"]:
		var stream = load("res://assets/audio/music/%s.ogg" % track)
		assert_true(stream is AudioStreamOggVorbis, track)
		assert_true(stream.get_length() > 20.0, track)


func test_rapid_hits_are_rate_limited() -> void:
	var s := _sound()
	s._last.erase("hit")
	s.play("hit")
	s.play("hit")
	s.play("hit")
	var hits := 0
	for p in s._players:
		if p.playing and p.get_meta("sfx", "") == "hit":
			hits += 1
	assert_eq(hits, 1, "one hit per %.2fs" % s.SFX["hit"][2])
	s.play("no_such_sound") # ignored


func test_volume_settings_drive_buses() -> void:
	var g := _game()
	var before: Dictionary = g.state.settings.duplicate()
	g.state.settings["sfx_vol"] = 0
	g.state.settings["music_vol"] = 50
	_sound().apply_volumes()
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))
	assert_true(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) - linear_to_db(0.5)) < 0.01)
	g.state.settings = before
	_sound().apply_volumes()


func test_music_follows_bosses() -> void:
	var c = _game().combat
	var was: bool = c.boss_active
	c.boss_active = true
	_sound()._process(0.0)
	assert_eq(_sound().current_track(), "boss")
	c.boss_active = false
	_sound()._process(0.0)
	assert_eq(_sound().current_track(), "march")
	c.boss_active = was

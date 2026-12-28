extends TestCase
## Battle backgrounds by chapter (scripts/systems/biomes.gd).


func test_every_biome_has_its_layers() -> void:
	for b in Biomes.LIST:
		for new_look in [false, true]:
			var layers := Biomes.layers(b["id"], new_look)
			for layer in Biomes.LAYERS:
				assert_true(layers[layer] is Texture2D, "%s/%s" % [b["id"], layer])


func test_layers_share_sizes() -> void:
	# The battle view scrolls and stacks them by fixed rows, so every biome must match the first.
	var first := Biomes.layers(Biomes.LIST[0]["id"])
	for b in Biomes.LIST:
		for new_look in [false, true]:
			var layers := Biomes.layers(b["id"], new_look)
			for layer in Biomes.LAYERS:
				assert_eq(layers[layer].get_size(), first[layer].get_size(), "%s/%s" % [b["id"], layer])


func test_chapters_climb() -> void:
	assert_eq(Biomes.LIST[0]["from"], 1)
	for i in range(1, Biomes.LIST.size()):
		assert_true(Biomes.LIST[i]["from"] > Biomes.LIST[i - 1]["from"], Biomes.LIST[i]["id"])


func test_for_stage() -> void:
	assert_eq(Biomes.for_stage(0)["id"], Biomes.LIST[0]["id"])
	var per := Balance.STAGES_PER_CHAPTER
	var second: int = Biomes.LIST[1]["from"]
	assert_eq(Biomes.for_stage((second - 1) * per - 1)["id"], Biomes.LIST[0]["id"]) # last stage before it
	assert_eq(Biomes.for_stage((second - 1) * per)["id"], Biomes.LIST[1]["id"]) # its first stage
	assert_eq(Biomes.for_stage(500 * per)["id"], Biomes.LIST[-1]["id"]) # the last land goes on forever


func test_every_biome_has_tint_and_motes() -> void:
	for b in Biomes.LIST:
		assert_true(b["light"] is Color, b["id"])
		var m: Dictionary = b["motes"]
		for key in ["color", "count", "drift", "wobble", "flicker"]:
			assert_true(m.has(key), "%s motes.%s" % [b["id"], key])


func test_every_chapter_of_a_land_has_an_area() -> void:
	for i in Biomes.LIST.size():
		var b: Dictionary = Biomes.LIST[i]
		assert_true(b["areas"].size() >= 1, b["id"])
		if i + 1 < Biomes.LIST.size():
			var chapters: int = Biomes.LIST[i + 1]["from"] - b["from"]
			assert_true(b["areas"].size() >= chapters, "%s: an area for each chapter" % b["id"])


func test_place_names() -> void:
	var per := Balance.STAGES_PER_CHAPTER
	assert_eq(Biomes.place_name(0), Biomes.LIST[0]["areas"][0] + " I")
	assert_eq(Biomes.place_name(per - 1), Biomes.LIST[0]["areas"][0] + " X")
	assert_eq(Biomes.place_name(per + 2), Biomes.LIST[0]["areas"][1] + " III")
	var last: Dictionary = Biomes.LIST[-1]
	assert_eq(Biomes.area_name(900 * per), last["areas"][-1], "(the last land repeats its last area)")


func test_roman() -> void:
	var want := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XIV", "XX"]
	var got := []
	for n in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 14, 20]:
		got.append(Biomes.roman(n))
	assert_eq(got, want)


func test_land_ranges() -> void:
	assert_eq(Biomes.first_stage(0), 0)
	for i in Biomes.LIST.size() - 1:
		assert_eq(Biomes.end_stage(i), Biomes.first_stage(i + 1))
		assert_eq(Biomes.index_for_stage(Biomes.first_stage(i)), i)
		assert_eq(Biomes.index_for_stage(Biomes.end_stage(i) - 1), i)
	assert_eq(Biomes.end_stage(Biomes.LIST.size() - 1), -1)


func test_every_land_has_enemies_and_a_boss_of_its_own_that_are_drawn() -> void:
	var seen := {}
	for b in Biomes.LIST:
		assert_eq(b["enemies"].size(), 2, b["id"])
		for kind in b["enemies"] + [b["boss"]]:
			assert_true(EnemySprite.all().has(kind), "%s: %s" % [b["id"], kind])
			assert_true(ResourceLoader.exists(EnemySprite.SHEET % kind), kind)
			assert_false(seen.has(kind), "%s is in two lands" % kind)
			seen[kind] = true
			var strikes: Array = EnemySprite.all()[kind]["strike"].keys()
			assert_eq(strikes, ["attack", "special"] if kind == b["boss"] else ["attack"], kind)


func test_an_enemys_sheet_matches_its_measures() -> void:
	for kind in EnemySprite.all():
		var info: Dictionary = EnemySprite.all()[kind]
		var size: Vector2 = load(EnemySprite.SHEET % kind).get_size()
		assert_eq(size.x / info["cols"], size.y / info["rows"].size(), "%s: square frames" % kind)
		assert_true(info["rows"].has("walk") and info["rows"].has("death"), kind)
		for anim in info["strike"]:
			assert_true(info["rows"].has(anim), "%s has no %s" % [kind, anim])
			assert_true(info["strike"][anim] < info["cols"], kind)


func test_the_color_over_a_tall_view_is_plain_sky() -> void:
	# The sky's corner pixel fills the screen above it, so a star there would paint it all.
	for b in Biomes.LIST:
		for new_look in [false, true]:
			var sky: Image = Biomes.layers(b["id"], new_look)["sky"].get_image()
			var same := 0
			for x in sky.get_width():
				same += int(sky.get_pixel(x, 0).is_equal_approx(sky.get_pixel(0, 0)))
			assert_true(same > sky.get_width() / 2, "%s: a star in the corner" % b["id"])


func test_the_new_lands_show_only_when_switched_on() -> void:
	var s := PlayerState.new_game()
	assert_false(Biomes.new_look(s.settings), "the lands as they were, unless asked for")
	assert_false(Biomes.new_look(PlayerState.from_dict({"settings": {}}).settings), "(an older save)")
	s.settings["dev_lands"] = true
	assert_true(Biomes.new_look(PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).settings), "kept in the save")
	for b in Biomes.LIST:
		var id: String = b["id"]
		assert_true(Biomes.layers(id)["far"] != Biomes.layers(id, true)["far"], id)
		assert_true(Camp.night_sky(id) != Camp.night_sky(id, true), "%s: over the camp too" % id)
		assert_eq(Biomes.layers(id, true).has("books"), id == "library", id)


func test_the_library_s_books_fly_a_round_and_come_back() -> void:
	var sheet: Texture2D = Biomes.layers("library", true)["books"]
	assert_eq(Vector2i(sheet.get_size()), Vector2i(FlyingBooks.SIDE * FlyingBooks.FRAMES, FlyingBooks.SIDE * 2))
	for book in FlyingBooks.FLOCK:
		assert_true(FlyingBooks.place(book, 1.0).distance_to(FlyingBooks.place(book, 1.0 + FlyingBooks.ROUND)) < 0.01)
		assert_eq(FlyingBooks.frame(book, 0.01), FlyingBooks.frame(book, 0.01 + FlyingBooks.FRAMES * FlyingBooks.FRAME_TIME), "its covers beat on")
		for i in 40:
			var y := FlyingBooks.place(book, i * FlyingBooks.ROUND / 40.0).y
			assert_true(y > FlyingBooks.SIDE and y < 100.0, "over the fighters' heads, under the sky's edge")

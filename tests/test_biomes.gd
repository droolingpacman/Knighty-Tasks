extends TestCase
## Battle backgrounds by chapter (scripts/systems/biomes.gd).


func test_every_biome_has_its_layers() -> void:
	for b in Biomes.LIST:
		var layers := Biomes.layers(b["id"])
		for layer in Biomes.LAYERS:
			assert_true(layers[layer] is Texture2D, "%s/%s" % [b["id"], layer])


func test_layers_share_sizes() -> void:
	# The battle view scrolls and stacks them by fixed rows, so every biome must match the first.
	var first := Biomes.layers(Biomes.LIST[0]["id"])
	for b in Biomes.LIST:
		var layers := Biomes.layers(b["id"])
		for layer in Biomes.LAYERS:
			assert_eq(layers[layer].get_size(), first[layer].get_size(), "%s/%s" % [b["id"], layer])


func test_chapters_climb() -> void:
	assert_eq(Biomes.LIST[0]["from"], 1)
	for i in range(1, Biomes.LIST.size()):
		assert_true(Biomes.LIST[i]["from"] > Biomes.LIST[i - 1]["from"], Biomes.LIST[i]["id"])


func test_for_stage() -> void:
	assert_eq(Biomes.for_stage(0)["id"], "keep")
	var per := Balance.STAGES_PER_CHAPTER
	var second: int = Biomes.LIST[1]["from"]
	assert_eq(Biomes.for_stage((second - 1) * per - 1)["id"], "keep") # last stage before it
	assert_eq(Biomes.for_stage((second - 1) * per)["id"], Biomes.LIST[1]["id"]) # its first stage
	assert_eq(Biomes.for_stage(500 * per)["id"], Biomes.LIST[-1]["id"]) # the last land goes on forever


func test_every_biome_has_tint_and_motes() -> void:
	for b in Biomes.LIST:
		assert_true(b["tint"] is Color, b["id"])
		var m: Dictionary = b["motes"]
		for key in ["color", "count", "drift", "wobble", "flicker"]:
			assert_true(m.has(key), "%s motes.%s" % [b["id"], key])


func test_every_chapter_of_a_land_has_an_area() -> void:
	for i in Biomes.LIST.size():
		var b: Dictionary = Biomes.LIST[i]
		assert_true(b["areas"].size() >= 1, b["id"])
		if i + 1 < Biomes.LIST.size():
			var chapters: int = Biomes.LIST[i + 1]["from"] - b["from"]
			assert_eq(b["areas"].size(), chapters, "%s: one area per chapter" % b["id"])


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

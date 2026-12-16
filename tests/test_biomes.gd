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

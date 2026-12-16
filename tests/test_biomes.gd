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
	assert_eq(Biomes.for_stage(4 * per - 1)["id"], "keep") # last stage of chapter 4
	assert_eq(Biomes.for_stage(4 * per)["id"], "blightwood") # chapter 5
	assert_eq(Biomes.for_stage(500 * per)["id"], Biomes.LIST[-1]["id"]) # the last land goes on forever

extends TestCase
## How the hero's look becomes a palette (scripts/systems/hero_look.gd).


func test_palette_fits_and_every_material_has_a_target() -> void:
	var info := HeroLook.hero_palette()
	assert_true(info["slots"].size() <= HeroLook.PALETTE_SIZE - 1, "slots fit the palette texture")
	var to := HeroLook.targets(HeroLook.default_look(), 0, 0)
	for mat in info["refs"]:
		assert_true(to.has(mat), mat)


func test_hidden_or_missing_armor_takes_the_coat_color() -> void:
	var look := HeroLook.default_look()
	look["show_armor"] = false
	var to := HeroLook.targets(look, 0, 3)
	assert_eq(to["armor"], to["coat"])
	look["show_armor"] = true
	to = HeroLook.targets(look, 0, -1)
	assert_eq(to["armor"], to["coat"])
	to = HeroLook.targets(look, 0, 3)
	assert_eq(to["armor"], HeroLook.ARMOR_BY_GRADE[3][0])


func test_no_scarf_falls_back_to_the_coat() -> void:
	var look := HeroLook.default_look()
	look["scarf"] = HeroLook.SCARVES.size() - 1 # "None"
	var to := HeroLook.targets(look, 0, 0)
	assert_eq(to["scarf"], to["coat"])


func test_shift_moves_the_ref_onto_the_target() -> void:
	var ref := Color("#313457")
	var target := Color("#7a3e1e")
	var got := HeroLook.shift(ref, ref, target)
	assert_true(got.is_equal_approx(target), "%s vs %s" % [got, target])


func test_palette_texture_keeps_fixed_colors() -> void:
	for worn in range(-1, Balance.GRADES.size()): # His own coat, then each armor.
		var img := HeroLook.palette_texture(HeroLook.default_look(), 0, worn).get_image()
		assert_eq(img.get_width(), HeroLook.PALETTE_SIZE)
		assert_eq(img.get_pixel(0, 0).a, 0.0)
		var slots: Array = HeroLook.hero_palette(worn)["slots"]
		var checked := false
		for i in slots.size():
			if slots[i][1] == "":
				assert_true(img.get_pixel(i + 1, 0).is_equal_approx(Color(slots[i][0])), "armor %d slot %d" % [worn, i + 1])
				checked = true
		assert_true(checked, "palette %d has fixed colors" % worn)


func test_every_weapon_grade_has_a_sheet_that_fits_the_hero() -> void:
	var seen := {}
	for grade in Balance.GRADES.size():
		var sheet := HeroSprite.weapon_sheet(grade)
		assert_eq(sheet.get_size(), HeroSprite.SHEET.get_size(), "grade %d" % grade)
		seen[sheet.resource_path] = true
	assert_eq(seen.size(), Balance.GRADES.size())
	assert_eq(HeroSprite.weapon_sheet(-1), HeroSprite.weapon_sheet(0))


func test_every_armor_grade_has_a_sheet_and_a_palette_that_fits() -> void:
	var look := HeroLook.default_look()
	for grade in Balance.GRADES.size():
		var sheet := HeroSprite.body_sheet(look, grade)
		assert_true(sheet != HeroSprite.SHEET, "grade %d has its own" % grade)
		assert_eq(sheet.get_size(), HeroSprite.SHEET.get_size(), "grade %d" % grade)
		var info := HeroLook.hero_palette(grade)
		assert_true(info["slots"].size() <= HeroLook.PALETTE_SIZE - 1, "grade %d fits the palette" % grade)
		for mat in ["hair", "skin", "eyes", "blade"]:
			assert_true(info["refs"].has(mat), "grade %d still recolors %s" % [grade, mat])


func test_worn_armor_follows_the_pick() -> void:
	var look := HeroLook.default_look()
	assert_eq(HeroLook.worn_grade(look, 4), 4, "matches what's equipped")
	assert_eq(HeroLook.worn_grade(look, -1), -1, "nothing equipped: his coat")
	look["worn"] = HeroLook.WORN_COAT
	assert_eq(HeroLook.worn_grade(look, 4), -1)
	assert_eq(HeroSprite.body_sheet(look, 4), HeroSprite.SHEET)
	look["worn"] = "armor_2"
	assert_eq(HeroLook.worn_grade(look, 4), 2)
	for broken in ["armor_99", "armor_", "armor_-1", "nonsense", 3.0, null]:
		look["worn"] = broken
		assert_eq(HeroLook.worn_grade(look, 4), 4, "%s counts as matching" % str(broken))


func test_only_owned_armor_can_be_picked() -> void:
	var s := PlayerState.new()
	assert_eq(HeroLook.worn_choices(s.items), ["", "coat"])
	Armory.add_item(s, "armor", 1)
	Armory.add_item(s, "armor", 3)
	Armory.add_item(s, "armor", 22)
	Armory.add_item(s, "weapon", 12)
	assert_eq(HeroLook.worn_choices(s.items), ["", "coat", "armor_0", "armor_5"])


func test_worn_armor_is_saved_and_old_saves_match_equipped() -> void:
	var s := PlayerState.new_game()
	s.appearance["worn"] = "armor_0"
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	assert_eq(PlayerState.from_dict(d).appearance["worn"], "armor_0")
	d["appearance"].erase("worn")
	assert_eq(PlayerState.from_dict(d).appearance["worn"], HeroLook.WORN_MATCH)

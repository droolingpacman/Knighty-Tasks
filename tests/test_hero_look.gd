extends TestCase
## How the hero's look becomes a palette (scripts/systems/hero_look.gd).


## Every layer sheet the hero can show.
func _all_sheets() -> Array:
	var out := ["cape/plain", "arc", "body/coat", "hand/coat"]
	for style in HeroLook.HAIR_STYLES:
		out.append("head/" + style[1])
	for outfit in Outfits.LIST:
		var look := HeroLook.default_look()
		look["outfit"] = outfit["id"]
		for sheet in HeroLook.sheets(look, -1).values():
			if sheet != "" and not sheet in out:
				out.append(sheet)
	for grade in Balance.GRADES.size():
		out.append("body/armor_%d" % grade)
		out.append("hand/armor_%d" % grade)
	for grade in HeroLook.OWN_CAPES:
		out.append("cape/armor_%d" % grade)
	return out


func test_every_sheet_fits_and_its_materials_have_a_target() -> void:
	var to := HeroLook.targets(HeroLook.default_look(), 0, 0)
	for sheet in _all_sheets():
		var texture: Texture2D = load(HeroLook.LAYER % sheet)
		assert_eq(texture.get_size(), Vector2(HeroSprite.COLS, 3) * HeroSprite.FRAME, sheet)
		var info := HeroLook.palette_info(sheet)
		assert_true(info["slots"].size() <= HeroLook.PALETTE_SIZE - 1, "%s fits the palette texture" % sheet)
		for mat in info["refs"]:
			assert_true(to.has(mat), "%s: %s" % [sheet, mat])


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


func test_no_cape_takes_it_off() -> void:
	var look := HeroLook.default_look()
	look["scarf"] = HeroLook.CAPE_NONE
	assert_eq(HeroLook.SCARVES[HeroLook.CAPE_NONE][0], "None")
	for armor in range(-1, Balance.GRADES.size()):
		assert_eq(HeroLook.sheets(look, armor)["cape"], "", "armor %d" % armor)
	var to := HeroLook.targets(look, 0, 0)
	assert_eq(to["collar"], to["coat"])


func test_every_armor_follows_the_cape_color() -> void:
	var look := HeroLook.default_look()
	HeroLook.pick(look, "scarf", 2)
	for armor in range(-1, Balance.GRADES.size()):
		assert_eq(HeroLook.sheets(look, armor)["cape"], "cape/plain", "armor %d" % armor)
		assert_eq(HeroLook.targets(look, 0, armor)["scarf"], HeroLook.SCARVES[2][1])


func test_armors_own_cape() -> void:
	var look := HeroLook.default_look()
	HeroLook.pick(look, "scarf", 5)
	assert_eq(HeroLook.picked(look, "scarf"), 5)
	assert_true(int(look["scarf"]) < HeroLook.SCARVES.size(), "older builds can still read it")
	assert_eq(HeroLook.sheets(look, 3)["cape"], "cape/armor_3")
	assert_eq(HeroLook.sheets(look, 1)["cape"], "cape/plain", "no cape of its own: Crimson")
	HeroLook.pick(look, "scarf", 1)
	assert_eq(HeroLook.picked(look, "scarf"), 1)
	assert_eq(HeroLook.sheets(look, 3)["cape"], "cape/plain")


func test_own_cape_is_saved_and_old_saves_keep_their_color() -> void:
	var s := PlayerState.new_game()
	HeroLook.pick(s.appearance, "scarf", 5)
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	assert_eq(HeroLook.picked(PlayerState.from_dict(d).appearance, "scarf"), 5)
	d["appearance"].erase("cape_own")
	d["appearance"]["scarf"] = 3
	assert_eq(HeroLook.picked(PlayerState.from_dict(d).appearance, "scarf"), 3)


func test_hair_style_shows_and_a_broken_one_is_harmless() -> void:
	var look := HeroLook.default_look()
	for i in HeroLook.HAIR_STYLES.size():
		HeroLook.pick(look, "hair_style", i)
		assert_eq(HeroLook.sheets(look, 2)["head"], "head/" + HeroLook.HAIR_STYLES[i][1])
	look["hair_style"] = 99
	assert_true(ResourceLoader.exists(HeroLook.LAYER % HeroLook.sheets(look, 2)["head"]))


func test_every_outfit_shows_over_any_armor() -> void:
	var look := HeroLook.default_look()
	look["hair_style"] = 2
	look["scarf"] = HeroLook.CAPE_NONE
	var plain := HeroLook.sheets(look, 4)
	for outfit in Outfits.LIST:
		look["outfit"] = outfit["id"]
		var sheets := HeroLook.sheets(look, 4)
		assert_false(sheets == plain, outfit["id"])
		assert_eq(sheets["body"], plain["body"], "the armor stays")
		assert_eq(sheets["head"] == plain["head"], not outfit.get("hides_hair", false), "%s and hair" % outfit["id"])
		assert_eq(sheets["cape"] != "", outfit.has("mantle"), "%s: only mantles bring a cape" % outfit["id"])
		assert_eq(HeroLook.targets(look, 0, 4)["collar"], outfit.get("mantle", HeroLook.COATS[0][1]))
	look["outfit"] = "from_a_newer_build"
	assert_eq(HeroLook.sheets(look, 4), plain)


func test_shift_moves_the_ref_onto_the_target() -> void:
	var ref := Color("#313457")
	var target := Color("#7a3e1e")
	var got := HeroLook.shift(ref, ref, target)
	assert_true(got.is_equal_approx(target), "%s vs %s" % [got, target])


func test_palette_texture_keeps_fixed_colors() -> void:
	var to := HeroLook.targets(HeroLook.default_look(), 0, 0)
	for sheet in _all_sheets():
		var img := HeroLook.palette_texture(sheet, to).get_image()
		assert_eq(img.get_width(), HeroLook.PALETTE_SIZE)
		assert_eq(img.get_pixel(0, 0).a, 0.0)
		var slots: Array = HeroLook.palette_info(sheet)["slots"]
		for i in slots.size():
			if slots[i][1] == "":
				assert_true(img.get_pixel(i + 1, 0).is_equal_approx(Color(slots[i][0])), "%s slot %d" % [sheet, i + 1])


func test_every_weapon_has_a_sheet_that_fits_the_hero() -> void:
	var seen := {}
	for rank in Balance.RANKS:
		var sheet := HeroSprite.weapon_sheet(rank)
		assert_eq(sheet.get_size(), Vector2(HeroSprite.COLS, 3) * (HeroSprite.FRAME + 2 * HeroSprite.WEAPON_MARGIN), "rank %d" % rank)
		seen[sheet.resource_path] = true
	assert_eq(seen.size(), Balance.RANKS)
	assert_eq(HeroSprite.weapon_sheet(-1), HeroSprite.weapon_sheet(0))


func test_worn_armor_follows_the_pick() -> void:
	var look := HeroLook.default_look()
	assert_eq(HeroLook.worn_grade(look, 4), 4, "matches what's equipped")
	assert_eq(HeroLook.worn_grade(look, -1), -1, "nothing equipped: his coat")
	look["worn"] = HeroLook.WORN_COAT
	assert_eq(HeroLook.worn_grade(look, 4), -1)
	assert_eq(HeroLook.sheets(look, 4)["body"], "body/coat")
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


func test_pointed_weapons_thrust() -> void:
	var names := []
	for rank in Balance.RANKS:
		if HeroSprite.thrusts(rank):
			names.append(GearDB.NAMES["weapon"][rank])
	assert_eq(names, ["Pitchfork", "Rapier", "Partisan", "Trident", "Lance", "Riftspear"])
	var thrust: Dictionary = HeroSprite.moves()["thrust"]
	assert_eq(thrust["body"].size(), HeroSprite.ANIMS["attack"]["frames"], "it takes as long as the slash")
	assert_eq(thrust["move"].size(), HeroSprite.ANIMS["attack"]["frames"])
	var hero := HeroSprite.new()
	for rank: int in [27, 26]:
		hero.apply_look(HeroLook.default_look(), rank, -1)
		hero.play("attack", true)
		for f in HeroSprite.ANIMS["attack"]["frames"]:
			hero._frame = f
			hero._apply_frame()
			var cell := HeroSprite.FRAME + 2 * HeroSprite.WEAPON_MARGIN
			var at := Vector2i(hero._weapon.frame_coords) * cell
			var held := HeroSprite.weapon_sheet(rank).get_image().get_region(Rect2i(at, Vector2i(cell, cell)))
			assert_true(held.get_used_rect().has_area(), "rank %d holds its weapon in frame %d" % [rank, f])
			assert_eq(hero._weapon.frame_coords.y, 0 if rank == 27 else 2)
	hero.free()


func test_only_four_star_weapons_give_off_particles() -> void:
	var hero := HeroSprite.new()
	assert_eq(WeaponMotes.KINDS.size(), Balance.GRADES.size())
	for rank in Balance.RANKS:
		hero.apply_look(HeroLook.default_look(), rank, -1)
		assert_eq(WeaponMotes.has_motes(rank), rank % 4 == 3, "rank %d" % rank)
		assert_eq(hero._motes._points.size() > 5, rank % 4 == 3, "rank %d" % rank)
		if WeaponMotes.has_motes(rank):
			hero._motes._spawn()
			assert_eq(hero._motes.count(), 1, "the last weapon's are gone")
	hero.free()

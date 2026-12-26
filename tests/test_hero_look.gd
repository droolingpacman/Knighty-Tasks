extends TestCase
## How the hero's look becomes a palette (scripts/systems/hero_look.gd).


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
	assert_eq(HeroLook.sheets(look, 1)["cape"], "", "a scarf alone")
	assert_eq(HeroLook.sheets(look, -1)["cape"], "cape/plain", "his coat has none of its own: Crimson")
	assert_eq(HeroLook.targets(look, 0, -1)["collar"], HeroLook.SCARVES[0][1])
	HeroLook.pick(look, "scarf", 1)
	assert_eq(HeroLook.picked(look, "scarf"), 1)
	assert_eq(HeroLook.sheets(look, 3)["cape"], "cape/plain")


func test_every_armor_comes_with_its_own() -> void:
	assert_eq(HeroLook.OWN_COLLARS.size(), Balance.GRADES.size(), "a collar for every grade")
	var look := HeroLook.default_look()
	HeroLook.pick(look, "scarf", 5)
	var collars := {}
	for armor in Balance.GRADES.size():
		var worn := HeroLook.sheets(look, armor)
		assert_eq(worn["scarf"], "scarf/armor_%d" % armor)
		assert_true(worn["cape"] in ["", "cape/armor_%d" % armor], "%d: its own cape, or none" % armor)
		collars[HeroLook.targets(look, 0, armor)["collar"]] = true
		for layer: String in worn.values():
			assert_true(layer == "" or ResourceLoader.exists(HeroLook.rig().sheet(layer)), layer)
	assert_eq(collars.size(), Balance.GRADES.size(), "no two alike")
	assert_eq(HeroLook.sheets(look, 1)["cape"], "", "Iron comes with a scarf alone")
	assert_eq(HeroLook.sheets(look, -1)["cape"], "cape/plain", "his coat comes with none: Crimson")


func test_a_new_game_starts_in_the_armors_own() -> void:
	assert_eq(HeroLook.picked(PlayerState.new_game().appearance, "scarf"), HeroLook.SCARVES.size())
	assert_eq(HeroLook.picked(PlayerState.from_dict({}).appearance, "scarf"), 0, "a save without the choice stays Crimson")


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
		assert_eq(HeroLook.sheets(look, 2)["hair"], "hair/" + HeroLook.HAIR_STYLES[i][1])
	look["hair_style"] = 99
	assert_true(ResourceLoader.exists(HeroLook.rig().sheet(HeroLook.sheets(look, 2)["hair"])))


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
		assert_eq(sheets["hair"] == plain["hair"], not outfit.get("hides_hair", false), "%s and hair" % outfit["id"])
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
	var hero := HeroSprite.new()
	var seen := {}
	for rank in Balance.RANKS:
		var sheet := hero.weapon_sheet(rank)
		assert_eq(sheet.get_size(), Vector2(hero.rig.weapon["cols"], hero.rig.weapon["rows"]) * hero.rig.weapon["cell"], "rank %d" % rank)
		seen[sheet.resource_path] = true
	assert_eq(seen.size(), Balance.RANKS)
	assert_eq(hero.weapon_sheet(-1), hero.weapon_sheet(0))
	hero.free()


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
	var rig := HeroLook.rig()
	var names := []
	for rank in Balance.RANKS:
		if rig.stab_grips.has(str(rank)):
			names.append(GearDB.NAMES["weapon"][rank])
	assert_eq(names, ["Pitchfork", "Rapier", "Partisan", "Trident", "Lance", "Riftspear", "Dragonbreath"])
	var hero := HeroSprite.new()
	for rank: int in [27, 26]:
		hero.apply_look(HeroLook.default_look(), rank, -1)
		hero.play("attack", true)
		assert_eq(hero._shown(), "stab/two_hands" if rank == 27 else "attack/two_hands")
		for f in rig.frames(hero._shown()):
			hero._show(f)
			var cell := int(rig.weapon["cell"])
			var held := hero.weapon_sheet(rank).get_image().get_region(Rect2i(Vector2i(hero._weapon.frame_coords) * cell, Vector2i(cell, cell)))
			assert_true(held.get_used_rect().has_area(), "rank %d holds its weapon in frame %d" % [rank, f])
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


## Every look worth telling apart: each hair, armor, cape and outfit by itself.
func _looks() -> Array:
	var out := []
	for style in HeroLook.HAIR_STYLES.size():
		for cape in [0, HeroLook.CAPE_NONE, 5]:
			for outfit in [""] + Outfits.LIST.map(func(o): return o["id"]):
				var look := HeroLook.default_look()
				HeroLook.pick(look, "hair_style", style)
				HeroLook.pick(look, "scarf", cape)
				look["outfit"] = outfit
				out.append(look)
	return out


## Every sheet some look shows.
func _all_sheets() -> Array:
	var seen := {}
	for look: Dictionary in _looks():
		for armor in range(-1, Balance.GRADES.size()):
			var worn := HeroLook.sheets(look, armor)
			for slot in ["body", "legs", "face", "arc", "hand"]:
				assert_true(worn[slot] != "", "%s shows" % slot)
			for sheet: String in worn.values():
				seen[sheet] = true
	seen.erase("")
	return seen.keys()


func test_every_look_has_sheets_that_fit() -> void:
	var rig := HeroLook.rig()
	var to := HeroLook.targets(HeroLook.default_look(), 0, 0)
	for sheet: String in _all_sheets():
		var size: Vector2 = load(rig.sheet(sheet)).get_size() / Vector2(rig.cols, rig.rows)
		assert_eq(size.x, size.y, "%s: square cells" % sheet)
		assert_true(size.x >= rig.frame and int(size.x - rig.frame) % 2 == 0, "%s: as big as his frame, or evenly past it" % sheet)
		var info := HeroLook.palette_info(sheet)
		assert_true(info["slots"].size() <= HeroLook.PALETTE_SIZE - 1, "%s fits the palette texture" % sheet)
		for mat in info["refs"]:
			assert_true(to.has(mat) or rig.as_drawn.values().any(func(drawn): return drawn[0] == mat), "%s: %s" % [sheet, mat])


func test_everything_has_a_piece_of_its_own() -> void:
	var rig := HeroLook.rig()
	for armor in Balance.GRADES.size():
		for slot in ["legs", "boots", "body", "arms", "gloves"]:
			assert_true(rig.has_sheet(slot, "armor_%d" % armor), "armor_%d: %s" % [armor, slot])
	for style in HeroLook.HAIR_STYLES:
		assert_true(rig.has_sheet("hair", style[1]), style[1])
	for outfit in Outfits.LIST:
		assert_true(rig.slots.any(func(slot): return rig.has_sheet(slot, outfit["id"])), outfit["id"])
		assert_eq(rig.has_sheet("hair", outfit["id"]), outfit.get("hides_hair", false), "%s and hair" % outfit["id"])
		assert_eq(rig.has_sheet("cape", outfit["id"]), outfit.has("mantle"), "%s and the cape" % outfit["id"])
	for armor in Balance.GRADES.size():
		assert_true(rig.has_sheet("scarf", "armor_%d" % armor), "own scarf %d" % armor)


func test_the_first_hair_color_is_the_one_hes_drawn_in() -> void:
	var look := HeroLook.default_look()
	assert_false(HeroLook.targets(look, 0, 0).has("hair"), "as drawn")
	look["hair_color"] = 2
	assert_eq(HeroLook.targets(look, 0, 0).get("hair"), HeroLook.HAIR_COLORS[2][1], "any other pick recolors it")


func test_he_stands_with_a_weapon_as_it_asks_for() -> void:
	var rig := HeroLook.rig()
	for rank: String in rig.stances:
		assert_true(int(rank) < Balance.RANKS and rig.has("idle/" + rig.stances[rank]), "rank %s: %s" % [rank, rig.stances[rank]])
	for own: String in Array(rig.anims.keys()).filter(func(n): return "/" in n):
		var usual := own.get_slice("/", 0)
		assert_true(rig.has(usual), own)
		assert_eq(rig.anims[own]["loop"], rig.anims[usual]["loop"], "%s ends as the usual one does" % own)
		if rig.anims[usual].has("hit"):
			assert_true(rig.frames(own) >= rig.frames(usual), "%s: a swap to it mid-blow has a frame to show" % own)
			assert_eq(rig.hit_frame(own), rig.hit_frame(usual), "%s: the blow lands on the same one" % own)

	var hero := HeroSprite.new()
	var spear: int = 11
	hero.apply_look(HeroLook.default_look(), spear, 0)
	assert_eq(hero._shown(), "idle/two_hands", "a spear")
	hero.swing(0.2)
	assert_eq(hero._shown(), "stab/two_hands", "he stabs with it")
	hero.play("death", true)
	assert_eq(hero._shown(), "death", "what a stance has none of is done as usual")
	hero.apply_look(HeroLook.default_look(), 8, 0)
	hero.play("run", true)
	assert_eq(hero._shown(), "run", "a sword")
	hero.hide_weapon()
	assert_eq(hero._shown(), "run/empty_hands")
	hero.apply_look(HeroLook.default_look(), spear, 0)
	assert_eq(hero._shown(), "run/empty_hands", "still empty in another look")
	hero.free()


func test_every_animation_stays_in_its_sheets() -> void:
	var rig := HeroLook.rig()
	for anim: String in ["idle", "run", "attack", "thrust", "stab", "raise", "ram", "hit", "death", "cast", "sit"]:
		assert_true(rig.has(anim), anim)
	for anim: String in rig.anims:
		assert_true(rig.frames(anim) > 0 and rig.fps(anim) > 0.0, anim)
		assert_true(rig.hit_frame(anim) < rig.frames(anim), anim)
		for f in rig.frames(anim):
			var now := rig.shown(anim, f)
			assert_true(now["cell"] >= 0 and now["cell"] < rig.cols * rig.rows, anim)
			assert_true(now["arc"] >= 0 and now["arc"] < rig.cols * rig.rows, anim)
			assert_true(now["held"] >= 0 and now["held"] < int(rig.weapon["cols"]) * int(rig.weapon["rows"]), anim)


func test_he_shows_in_every_frame() -> void:
	var rig := HeroLook.rig()
	for sheet in ["legs/base", "body/base", "arms/base", "face/base", "hair/spiky", "cape/plain", "legs/armor_4", "body/armor_4", "hair/legend_helm"]:
		var img: Image = load(rig.sheet(sheet)).get_image()
		for anim: String in rig.anims:
			for f in rig.frames(anim):
				var cell := int(rig.shown(anim, f)["cell"])
				var area := Rect2i(Vector2i(cell % rig.cols, cell / rig.cols) * rig.frame, Vector2i.ONE * rig.frame)
				assert_true(img.get_region(area).get_used_rect().has_area(), "%s in %s, frame %d" % [sheet, anim, f])


func test_a_piece_without_a_sheet_falls_back_to_the_plain_one() -> void:
	var look := HeroLook.default_look()
	assert_eq(HeroLook.sheets(look, -1)["face"], "face/base", "no clothes have a face of their own")
	assert_eq(HeroLook.sheets(look, 2)["gear"], "", "nothing on his head")


func test_a_held_pose_ends_when_he_moves_on() -> void:
	var hero := HeroSprite.new()
	hero.ram(0.2)
	assert_eq(hero._shown(), "ram")
	hero._process(0.3)
	hero.play("run")
	assert_eq(hero._shown(), "run", "he runs on after a charge")
	hero.raise(1.0)
	assert_eq(hero._shown(), "raise")
	hero.bring_down()
	assert_eq(hero._shown(), "attack")
	assert_eq(hero._frame, hero.rig.hit_frame("attack"), "straight to the blow")
	hero.hold(0.5)
	assert_eq(hero._frame, hero.rig.hit_frame("thrust"), "a spin holds the full thrust")
	hero.free()


func test_he_reacts_unless_he_is_in_a_blow() -> void:
	var hero := HeroSprite.new()
	hero.apply_look(HeroLook.default_look(), 27, 4)
	assert_true(hero.react("hit"))
	assert_true(hero.busy(), "it plays to its end")
	hero.swing(0.1)
	assert_false(hero.react("cast"), "a blow comes first")
	hero.play("death")
	assert_false(hero.busy(), "he lies there until something else happens")
	hero.free()


func test_a_new_weapon_mid_pose_keeps_him_in_its_frames() -> void:
	var hero := HeroSprite.new()
	hero.apply_look(HeroLook.default_look(), 0, 0)
	hero.raise(1.0)
	for i in 20:
		hero._process(0.02)
	hero.apply_look(HeroLook.default_look(), 3, 0) # a pitchfork, in both hands: a shorter raise
	assert_eq(hero._shown(), "raise/two_hands")
	assert_true(hero._frame < hero.rig.frames(hero._shown()), "a frame it has")
	hero.free()


func test_his_blows_take_turns() -> void:
	var hero := HeroSprite.new()
	for weapon: Array in [[4, "attack", ""], [13, "attack", "/two_hands"], [18, "attack", "/heavy"], [9, "stab", ""], [27, "stab", "/two_hands"]]:
		hero.apply_look(HeroLook.default_look(), weapon[0], 0)
		hero.bring_down() # which starts the combo over
		var seen := [hero._shown()]
		for i in 3:
			hero.swing(0.1)
			seen.append(hero._shown())
		var combo := hero.rig.combos[weapon[1]] as Array
		assert_eq(combo.size(), 3)
		assert_eq(seen, [combo[0] + weapon[2], combo[1] + weapon[2], combo[2] + weapon[2], combo[0] + weapon[2]], "weapon %d" % weapon[0])
	hero.free()


func test_a_blow_lands_on_time_whichever_it_is() -> void:
	var hero := HeroSprite.new()
	for rank in Balance.RANKS:
		hero.apply_look(HeroLook.default_look(), rank, 0)
		for i in 3:
			hero.swing(0.1)
			hero._process(0.09)
			assert_true(hero._frame < hero.rig.hit_frame(hero._shown()), "%s still winds up" % hero._shown())
			hero._process(0.011)
			assert_eq(hero._frame, hero.rig.hit_frame(hero._shown()), hero._shown())
	hero.free()


func test_skills_keep_their_own_poses_in_a_combo() -> void:
	var hero := HeroSprite.new()
	hero.apply_look(HeroLook.default_look(), 18, 0)
	hero.swing(0.1)
	hero.swing(0.1)
	hero.raise(0.5)
	assert_eq(hero._shown(), "raise/heavy")
	hero.bring_down()
	assert_eq(hero._shown(), "attack/heavy", "a raised weapon comes down from above")
	hero.swing(0.1)
	hero.hold(0.5)
	assert_eq(hero._shown(), "thrust/heavy", "a spin holds it straight out")
	hero.free()


func test_only_big_axes_and_hammers_are_heavy() -> void:
	var hero := HeroSprite.new()
	var heavy := []
	for rank in Balance.RANKS:
		hero.apply_look(HeroLook.default_look(), rank, 0)
		if hero.is_heavy():
			heavy.append(GearDB.NAMES["weapon"][rank])
	assert_eq(heavy, ["Warhammer", "Crescent Axe", "Greataxe", "Thornmaul", "Starhammer", "Genesis Axe"])
	hero.free()


func test_a_heavy_weapon_rests_behind_his_head() -> void:
	var hero := HeroSprite.new()
	var rig := hero.rig
	var sorted_slots := rig.slots.duplicate()
	var sorted_carried := rig.carried_slots.duplicate()
	sorted_slots.sort()
	sorted_carried.sort()
	assert_eq(sorted_carried, sorted_slots, "the same slots in another order")
	hero.apply_look(HeroLook.default_look(), 18, 4)
	for anim in ["idle", "run"]:
		hero.play(anim, true)
		assert_true(hero._weapon.get_index() < hero._layers["face"].get_index(), "%s: behind his face" % anim)
		assert_true(hero._weapon.get_index() > hero._layers["shoulder"].get_index(), "%s: on his shoulder" % anim)
	hero.swing(0.1)
	assert_true(hero._weapon.get_index() > hero._layers["hair"].get_index(), "in front of him as he strikes")
	hero.play("idle", true)
	hero.apply_look(HeroLook.default_look(), 4, 4)
	assert_true(hero._weapon.get_index() > hero._layers["hair"].get_index(), "and with a sword")
	hero.free()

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
		if HeroLook.rig().has_sheet("cape", "armor_%d" % grade):
			out.append("cape/armor_%d" % grade)
	return out


func test_every_sheet_fits_and_its_materials_have_a_target() -> void:
	var to := HeroLook.targets(HeroLook.default_look(), 0, 0)
	for sheet in _all_sheets():
		var texture: Texture2D = load(HeroLook.rig().sheet(sheet))
		assert_eq(texture.get_size(), Vector2(HeroLook.rig().cols, HeroLook.rig().rows) * HeroLook.rig().frame, sheet)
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
	assert_eq(HeroLook.targets(look, 0, 1)["collar"], HeroLook.SCARVES[0][1])
	HeroLook.pick(look, "scarf", 1)
	assert_eq(HeroLook.picked(look, "scarf"), 1)
	assert_eq(HeroLook.sheets(look, 3)["cape"], "cape/plain")


func test_every_armor_comes_with_its_own() -> void:
	assert_eq(HeroLook.OWN_COLLARS.size(), Balance.GRADES.size(), "a collar for every grade")
	var look := HeroLook.default_look()
	HeroLook.pick(look, "scarf", 5)
	HeroLook.rig_name = HeroRig.NEW
	var collars := {}
	for armor in Balance.GRADES.size():
		var worn := HeroLook.sheets(look, armor)
		assert_eq(worn["scarf"], "scarf/armor_%d" % armor)
		assert_true(worn["cape"] in ["", "cape/armor_%d" % armor], "%d: its own cape, or none" % armor)
		collars[HeroLook.targets(look, 0, armor)["collar"]] = true
		for layer: String in SeatedHero.sheets(look, armor).values():
			assert_true(layer == "" or ResourceLoader.exists(HeroLook.rig().sheet(layer)), layer)
	assert_eq(collars.size(), Balance.GRADES.size(), "no two alike")
	assert_eq(HeroLook.sheets(look, 1)["cape"], "", "Iron comes with a scarf alone")
	assert_eq(HeroLook.sheets(look, -1)["cape"], "cape/plain", "his coat comes with none: Crimson")
	HeroLook.rig_name = HeroRig.DEFAULT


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
		assert_eq(HeroLook.sheets(look, 2)["head"], "head/" + HeroLook.HAIR_STYLES[i][1])
	look["hair_style"] = 99
	assert_true(ResourceLoader.exists(HeroLook.rig().sheet(HeroLook.sheets(look, 2)["head"])))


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
		assert_eq(hero._shown(), "stab" if rank == 27 else "attack")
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


## Runs `check` once with each rig on, by name. The old one is back on afterwards.
func _with_each_rig(check: Callable) -> void:
	for rig_name in [HeroRig.DEFAULT, HeroRig.NEW]:
		HeroLook.rig_name = rig_name
		check.call(rig_name)
	HeroLook.rig_name = HeroRig.DEFAULT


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


func test_every_look_has_sheets_that_fit_on_either_rig() -> void:
	_with_each_rig(func(name: String):
		var rig := HeroLook.rig()
		var to := HeroLook.targets(HeroLook.default_look(), 0, 0)
		var seen := {}
		for look: Dictionary in _looks():
			for armor in range(-1, Balance.GRADES.size()):
				var worn := HeroLook.sheets(look, armor)
				for slot in ["cape", "body", "arc", "hand"]:
					if slot != "cape":
						assert_true(worn[slot] != "", "%s: %s shows" % [name, slot])
				for sheet: String in worn.values():
					seen[sheet] = true
		seen.erase("")
		for sheet: String in seen:
			var size: Vector2 = load(rig.sheet(sheet)).get_size() / Vector2(rig.cols, rig.rows)
			assert_eq(size.x, size.y, "%s %s: square cells" % [name, sheet])
			assert_true(size.x >= rig.frame and int(size.x - rig.frame) % 2 == 0, "%s %s: as big as his frame, or evenly past it" % [name, sheet])
			var info := HeroLook.palette_info(sheet)
			assert_true(info["slots"].size() <= HeroLook.PALETTE_SIZE - 1, "%s %s fits the palette texture" % [name, sheet])
			for mat in info["refs"]:
				assert_true(to.has(mat) or rig.as_drawn.values().any(func(drawn): return drawn[0] == mat), "%s %s: %s" % [name, sheet, mat]))


func test_new_rig_has_a_piece_of_its_own_for_everything() -> void:
	HeroLook.rig_name = HeroRig.NEW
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
	HeroLook.rig_name = HeroRig.DEFAULT


func test_the_new_rigs_first_hair_color_is_the_one_its_drawn_in() -> void:
	var look := HeroLook.default_look()
	assert_true(HeroLook.targets(look, 0, 0).has("hair"), "the old one is recolored")
	HeroLook.rig_name = HeroRig.NEW
	assert_false(HeroLook.targets(look, 0, 0).has("hair"), "as drawn")
	look["hair_color"] = 2
	assert_eq(HeroLook.targets(look, 0, 0).get("hair"), HeroLook.HAIR_COLORS[2][1], "any other pick recolors it")
	HeroLook.rig_name = HeroRig.DEFAULT


func test_he_stands_with_a_weapon_as_it_asks_for() -> void:
	HeroLook.rig_name = HeroRig.NEW
	var rig := HeroLook.rig()
	for rank: String in rig.stances:
		assert_true(int(rank) < Balance.RANKS and rig.has("idle/" + rig.stances[rank]), "rank %s: %s" % [rank, rig.stances[rank]])
	for own: String in Array(rig.anims.keys()).filter(func(n): return "/" in n):
		var usual := own.get_slice("/", 0)
		assert_true(rig.has(usual), own)
		assert_eq(rig.anims[own]["loop"], rig.anims[usual]["loop"], "%s ends as the usual one does" % own)
		if rig.anims[usual].has("hit"):
			assert_eq(rig.frames(own), rig.frames(usual), "%s: as many frames" % own)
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

	HeroLook.rig_name = HeroRig.DEFAULT
	var walker := HeroSprite.new()
	walker.hide_weapon()
	HeroLook.rig_name = HeroRig.NEW
	walker.apply_look(HeroLook.default_look(), spear, 0)
	assert_false(walker._weapon.visible, "and when the art under him changes")
	walker.free()
	HeroLook.rig_name = HeroRig.DEFAULT


func test_every_animation_stays_in_its_sheets_on_either_rig() -> void:
	_with_each_rig(func(name: String):
		var rig := HeroLook.rig()
		for anim: String in ["idle", "run", "attack", "thrust", "stab"]:
			assert_true(rig.has(anim), "%s: %s" % [name, anim])
		for anim: String in rig.anims:
			var what := "%s %s" % [name, anim]
			assert_true(rig.frames(anim) > 0 and rig.fps(anim) > 0.0, what)
			assert_true(rig.hit_frame(anim) < rig.frames(anim), what)
			for f in rig.frames(anim):
				var now := rig.shown(anim, f)
				assert_true(now["cell"] >= 0 and now["cell"] < rig.cols * rig.rows, what)
				assert_true(now["arc"] >= 0 and now["arc"] < rig.cols * rig.rows, what)
				assert_true(now["held"] >= 0 and now["held"] < int(rig.weapon["cols"]) * int(rig.weapon["rows"]), what))


func test_new_rig_shows_him_in_every_frame() -> void:
	HeroLook.rig_name = HeroRig.NEW
	var rig := HeroLook.rig()
	for sheet in ["legs/base", "body/base", "arms/base", "face/base", "hair/spiky", "cape/plain", "legs/armor_4", "body/armor_4", "hair/legend_helm"]:
		var img: Image = load(rig.sheet(sheet)).get_image()
		for anim: String in rig.anims:
			for f in rig.frames(anim):
				var cell := int(rig.shown(anim, f)["cell"])
				var area := Rect2i(Vector2i(cell % rig.cols, cell / rig.cols) * rig.frame, Vector2i.ONE * rig.frame)
				assert_true(img.get_region(area).get_used_rect().has_area(), "%s in %s, frame %d" % [sheet, anim, f])
	HeroLook.rig_name = HeroRig.DEFAULT


func test_a_piece_without_a_sheet_falls_back_to_the_plain_one() -> void:
	HeroLook.rig_name = HeroRig.NEW
	var look := HeroLook.default_look()
	assert_eq(HeroLook.sheets(look, -1)["face"], "face/base", "no clothes have a face of their own")
	assert_eq(HeroLook.sheets(look, 2)["gear"], "", "nothing on his head")
	HeroLook.rig_name = HeroRig.DEFAULT


func test_a_held_pose_ends_when_he_moves_on_or_changes_his_art() -> void:
	HeroLook.follow({"dev_hero": true})
	var hero := HeroSprite.new()
	hero.ram(0.2)
	assert_eq(hero._shown(), "ram")
	hero._process(0.3)
	hero.play("run")
	assert_eq(hero._shown(), "run", "he runs on after a charge")
	hero.raise(1.0)
	HeroLook.follow({})
	hero.apply_look(HeroLook.default_look(), 0, -1)
	assert_true(hero.rig.has(hero._shown()), "no pose the other art lacks")
	assert_eq(hero.anim, "idle")
	hero.free()


func test_switching_the_art_dresses_him_again() -> void:
	var hero := HeroSprite.new()
	var look := HeroLook.default_look()
	hero.apply_look(look, 27, 4)
	assert_eq(hero.rig.name, HeroRig.DEFAULT)
	assert_false(hero.react("hit"), "the old art has no such animation")
	HeroLook.follow({"dev_hero": true})
	hero.apply_look(look, 27, 4)
	assert_eq(hero.rig.name, HeroRig.NEW)
	assert_true(hero.react("hit"))
	assert_true(hero.busy(), "it plays to its end")
	hero.swing(0.1)
	assert_false(hero.react("cast"), "a blow comes first")
	hero.play("death")
	assert_false(hero.busy(), "he lies there until something else happens")
	HeroLook.follow({})
	hero.apply_look(look, 27, 4)
	assert_eq(hero.rig.name, HeroRig.DEFAULT, "and back")
	hero.free()

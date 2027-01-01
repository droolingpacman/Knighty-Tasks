extends SceneTree
## Takes a screenshot of the running game after a set number of frames.
## Usually run through tools/dev/screenshots.sh, which sets up the virtual display.
##
## godot --path . --resolution 720x1280 --script res://tools/dev/screenshot.gd -- <out.png> <frames> <tab> [options]
##
## tab: 0 Ledger, 1 Self, 2 Gear, 3 Skills, 4 Camp, 5 Home (the pane with no tab open; the game starts there), 6 Shop.
## Options (set up the game before the shot):
##   rich          currencies, gear summons and enhancements
##   wealthy       every top-bar counter in the tens of thousands
##   tasks         a few sample tasks in the Ledger (a new game has none)
##   history       the sample tasks with five weeks of logged tasks, five done today
##   skilled       rank 4, skills summoned/levelled/equipped, techniques bought
##   trained=N     every drill of Training at about level N, with Crystals and Hearts to spend
##   learned=N     every open Technique at level N (after rank=)
##   rank=N        promoted to rank N
##   forms=A,B,..  these Forms picked for both sets (opens their rows)
##   path=NAME     the path the Techniques page shows: steel, ember or oak
##   look=NAME     the group the Look page shows: outfits, clothes or face (look=NAME:bottom scrolls it to its end)
##   formpick=N    the pop-up of row N's Forms (0 to 3), at frame 40
##   skills=A,B,.. own exactly these skills and equip them in order, in both sets (raises the rank for the slots)
##   bosses        the Skills page shows the Bosses set
##   tap=ID[@N]    tap that skill's icon at frame N (default 120; it casts if it can), in the row on screen:
##                 the home pane's slots, or the Skills page's
##   manual        the AUTO switch off: skills cast only when tapped
##   cast=A,B,..   skills= plus a training ground: from frame 20 two dummies that barely hit stand in
##                 reach, the knight sits at half HP, and every 1.5 s each skill comes off cooldown
##   ready=N       at frame N every equipped skill comes off cooldown
##   gap           with cast=: the dummies stand two steps further off each time
##   once          with cast=: the skills come off cooldown at frame 110 and not again (for what follows a cast)
##   late          top-grade gear, some awakened
##   fusion        two maxed skills, one fused
##   shop=BANNER   the Shop section for pull= and odds: weapon, armor, accessory or skill
##   pull=N        pull N from that section at frame 10 (1, 10 or 30; pull_rare: the pity grade is due, at summon level 5)
##   odds          open that section's odds
##   freeused      today's free pull is taken
##   clock=DAYTHH  the day and hour Vesper believes it is, e.g. 2026-12-25T02 (the save's own dates don't move)
##   met           she knows the knight's rank, land, gear and streaks already: no big news to tell
##   talk=N        tap her N times at frame 12 (talk=TOPIC: until a line of that topic comes up)
##   vesper=TOPIC  she says a line of that topic (VesperLines) that needs no words filled in, at frame 12
##   stuck=N       the boss of the current stage has won N times
##   settings      open the Settings dialog (settings_end: scrolled to the bottom)
##   bottom        the open page scrolled to its end
##   journal       open Past pages (the journal)
##   journal=DAY   the same with a day picked, e.g. 2026-12-25
##   owl=STEP      with tab 4 (and clock=, in the evening): the talk with Alistair at hello, a question (mood, energy...), its
##                 reply (mood:1 to mood:5), note, or chat (small talk, the evening done)
##   fireside_done Last Light is done, so the scroll shows the rest left; fireside_past: read it in Past pages
##   book          with tab 4: Alistair brings the book that becomes Past pages (from the first frames; its words start at about 300)
##   keyboard=N    with owl=note: as if the on-screen keyboard took N canvas pixels
##   door          with tab 4: go in by the shop's door at frame 60
##   campcat=SCENE with tab 4: the cat by the fire (sit, sleep, groom, or none)
##   campvesper=S  with tab 4: Vesper is S seconds into her walk past the shop's door, from frame 100 (2 to 6: she looks out)
##   menu          open the top bar's menu
##   nav=NAME@N    tap the bottom button NAME (Ledger, Self, ...) at frame N: a menu sliding open or closed
##   expanded      the menu takes the battle's space
##   skill=ID      open a skill's pop-up (Skills tab)
##   allgear       unlock every item (the cheat)
##   weapon=N      equip weapon rank N (after allgear)
##   slot=NAME     the Gear tab's page: weapon, armor, ring or amulet
##   armor=N       equip armor rank N (after allgear)
##   allstages     open every region and stage (the cheat)
##   cheats        open Settings › Cheats (with developer mode on)
##   reset_ask     with cheats: tap Reset to a fresh install (the confirm dialog)
##   reset         reset to a fresh install for real at frame 20 (after rich, history, stage=...)
##   cat=SCENE[:CAT] a cat by the road (sleep, groom, startle, watch, follow, stretch; coon or tux)
##   item=N        open the pop-up of item rank N of the shown slot (Gear tab)
##   editor        open the task editor
##   trial         start a promotion trial
##   trial=N       spar with the monster of rank N's trial (1 to 17), whatever the rank
##   promoted=N    the screen of the promotion to rank N, its clock at 0 on frame 60
##   trialwait     the Promotion page's trial button waiting for its monster ("Starting…"; it stays waiting)
##   stage=N       jump to stage index N (picks the biome)
##   best=N        deepest stage reached (default: the stage= value)
##   map           open the region map
##   boss          tap Challenge (the boss comes after a quick fade)
##   even          a fair fight in any land: blows barely hurt him, a wave falls in about 16 plain hits and bosses last a few seconds
##   runend        the lap's last wave is next: clearing it brings the treasure chest, then the fade
##   waves=N       waves cleared in the lap under way
##   outfit=ID     wear an outfit
##   hair=N        hair style N (0 Spiky, 1 Swept, 2 Long tied, 3 Cropped)
##   cape=N        cape choice N (0 Crimson, 1 Ash, 2 Royal blue, 3 Gold, 4 None, 5 Armor's own)
##   worn=ID       show an armor (armor_<grade>) or his own coat (coat)
##   sub=N         sub-page of the tab (Self: 0 Growth, 1 Training, 2 Level, 3 Promotion, 4 Look; Skills: 0 Skills, 1 Techniques)
##   level=N       hero level N, partway to the next, with some points spent
##   quiet         Vesper has already asked for the current favor: no bubble or light
##   guide_tap     tap Vesper's lantern over the battle at frame 60, which opens her Favors
##   favor_claim   with guide_tap and favor_ready: claim it at frame 90
##   favor=N       Vesper's Favors at step N (favor_ready: its goal is met, so it can be claimed)
##   burst=N       N shots, 6 frames apart (out_00.png, out_01.png, ...)
##   every=K       frames between burst shots (default 6); screenshots.sh capture sets it
##   away=N        N two-hour freezes in the background, from frame 30, 10 frames apart: the sack of what he earned
##   collect=N     tap that sack at frame N
##   night=N       eight hours in the background, at frame N, for one who has met Alistair: it brings the sack (what it says is up to clock=)
##   device=NAME   render on a screen from ScreenFit.DEVICES (phone, fold8u_cover, fold8u_open) at half its
##                 pixels and half its density, which lays out the same canvas (screenshots.sh makes room)
##   unfold=N      at frame N switch to fold8u_open (after device=fold8u_cover): the re-fit on a live resize
##   fast          draw only the last frames before the shot, which takes a fraction of the time. Run it with
##                 GODOT_FLAGS="--fixed-fps 60": undrawn frames are very short, so only then is a frame 1/60 s of the game.
##   crop=battle   keep only the battle (crop=top: the top bar and the battle)
var frames := 0
var target := 90
var out := "screenshot.png"
var tab := -1
var banner := "weapon" # shop=
func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: target = int(args[1])
	if args.size() > 2: tab = int(args[2])
	for a in args:
		if a.begins_with("device="):
			var d: Dictionary = ScreenFit.DEVICES[a.substr(7)]
			ScreenFit.dpi_override = d["dpi"] * 0.5
			DisplayServer.window_set_size(Vector2i(d["size"] / 2))
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main # so the reset cheat can reload it
## The options rank=, trained=, learned= and forms=.
func _learn() -> void:
	var g = root.get_node("Game")
	var given := {}
	for a in OS.get_cmdline_user_args():
		if "=" in a:
			given[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if given.has("rank"):
		g.state.rank = int(given["rank"])
	if given.has("trained"):
		var i := 0
		for key in Training.DRILLS:
			g.state.training[key] = int(given["trained"]) + [0, 7, 3, 1, 5, 9][i]
			i += 1
		for currency in Training.GROUPS:
			g.state.currencies[currency] += 186
	if given.has("learned"):
		for id in Techniques.LIST:
			if Techniques.row_open(g.state, Techniques.LIST[id]["row"]):
				g.state.techniques[id] = mini(int(given["learned"]), Techniques.LIST[id]["max"])
	for id in given.get("forms", "").split(",", false):
		g.state.rank = maxi(g.state.rank, Techniques.ROWS[Forms.LIST[id]["row"]]["rank"])
		while not Techniques.row_open(g.state, Forms.LIST[id]["row"]):
			for other in Techniques.LIST:
				if Techniques.LIST[other]["row"] < Forms.LIST[id]["row"]:
					g.state.techniques[other] = mini(Techniques.level(g.state, other) + 1, Techniques.LIST[other]["max"])
		for boss in [false, true]:
			Forms.pick(g.state, id, boss)
	g.stats_changed()


func _process(_d) -> bool:
	frames += 1
	if OS.get_cmdline_user_args().has("fast"):
		RenderingServer.render_loop_enabled = frames < 3 or frames >= target - 5
	if frames == 2 and OS.get_cmdline_user_args().has("rich"):
		var g = root.get_node("Game")
		g.state.currencies["stars"] += 400
		g.state.currencies["ingots"] += 300
		g.state.gold += 5000
		for b in ["weapon", "armor", "accessory"]:
			Armory.summon(g.state, b, 120, g.rng)
		for i in 6:
			Armory.enhance(g.state, "weapon", g.state.equipped["weapon"])
		g.gear_changed()
	if frames == 30 and OS.get_cmdline_user_args().has("bosses"):
		for p in root.find_children("*", "SkillsPanel", true, false):
			p.show_set(true)
	if frames == 2 and OS.get_cmdline_user_args().has("wealthy"):
		var g = root.get_node("Game")
		g.state.gold += 48800
		for c in ["stars", "ingots", "scrolls", "hearts", "crystals"]:
			g.state.currencies[c] += 38800
		g.changed.emit()
	if frames == 2 and (OS.get_cmdline_user_args().has("tasks") or OS.get_cmdline_user_args().has("history")):
		SampleTasks.add_to(root.get_node("Game").journal, DayKey.today())
		root.get_node("Game").journal_changed.emit()
	if frames == 2 and OS.get_cmdline_user_args().has("history"):
		var g = root.get_node("Game")
		var j = g.journal
		var today := DayKey.today()
		for id in j.tasks: j.tasks[id]["created"] = DayKey.shift(today, -40)
		var r := RandomNumberGenerator.new(); r.seed = 7
		for back in range(1, 35):
			var d := DayKey.shift(today, -back)
			for id in j.tasks:
				var t = j.tasks[id]
				var p := 0.9
				if t["name"] == "Went to work": p = 0.95 if DayKey.weekday(d) in [1,2,3,4,5] else 0.0
				if t["name"] == "Worked out": p = 0.3
				if t["name"] == "Read": p = 0.5
				if r.randf() < p: j.set_done(id, d, true, "2000-01-01")
		for n in ["Let the dogs out", "Went to work", "Took a shower", "Fed the dogs dinner", "Did the dishes"]:
			g.log_task(j.find_by_name(n), today, true)
		j.tasks[j.find_by_name("Read")]["pinned"] = true
		g.journal_changed.emit()
	if frames == 2 and OS.get_cmdline_user_args().has("skilled"):
		var g = root.get_node("Game")
		g.state.rank = 4
		g.state.best_stage = 64
		g.state.currencies["scrolls"] += 900
		SkillBook.summon(g.state, 160, g.rng)
		SkillBook.level_all(g.state)
		SkillBook.equip_best(g.state)
		SkillBook.equip_best(g.state, true)
		for i in 12:
			for id in ["sharpen", "iron_hide", "plunder", "keen_eye", "focus"]:
				Techniques.buy(g.state, id)
		g.stats_changed()
	if frames == 3:
		_learn()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("look=") and (frames == 40 or frames == 45):
			var page = root.find_children("*", "LookPanel", true, false)[0]
			if frames == 40:
				page.show_group(a.substr(5).get_slice(":", 0))
			elif a.ends_with(":bottom"): # once the group has its height
				page.find_children("*", "ScrollContainer", true, false)[0].scroll_vertical = 9999
		if frames == 40 and (a.begins_with("path=") or a.begins_with("formpick=")):
			var techniques = root.find_children("*", "TechniquesPanel", true, false)[0]
			if a.begins_with("path="):
				techniques.show_path(a.substr(5))
			else:
				techniques._picker.open(int(a.substr(9)), techniques._boss)
		if a.begins_with("unfold=") and frames == int(a.substr(7)):
			var d: Dictionary = ScreenFit.DEVICES["fold8u_open"]
			ScreenFit.dpi_override = d["dpi"] * 0.5
			DisplayServer.window_set_size(Vector2i(d["size"] / 2))
			root.size = Vector2i(d["size"] / 2) # xvfb has no window manager to report the resize
		if a == "manual" and frames == 2:
			root.get_node("Game").state.settings["auto_skills"] = false
		if a.begins_with("tap="):
			var bits: PackedStringArray = (a.substr(4) + "@120").split("@")
			if frames == int(bits[1]):
				var bars = root.find_children("*", "SkillBar", true, false).filter(func(b): return b.is_visible_in_tree())
				bars[0].tap_skill(bits[0])
		if a.begins_with("cast=") and frames >= 20:
			var c = root.get_node("Game").combat
			if frames == 20:
				c.enemies.clear()
				for k in 2:
					var d: Dictionary = c._make_enemy("ghoul", 1e12, 1.0, 0.0, false)
					d["x"] = Combat.ATTACK_RANGE + k * Combat.SPACING
					c.enemies.append(d)
			if frames % 90 == 15 and OS.get_cmdline_user_args().has("gap"):
				for k in c.enemies.size(): # ground to cover for a dash or a throw, drawn there before the cast
					c.enemies[k]["x"] = Combat.ATTACK_RANGE + (k + 2) * Combat.SPACING
			if frames % 90 == 20 and (frames < 120 or not OS.get_cmdline_user_args().has("once")):
				c.hero_hp = c.stats["hp"] * 0.5
				for sk in c.skills:
					sk["cd"] = 0.0
		if frames == 3 and (a.begins_with("skills=") or a.begins_with("cast=")):
			var g = root.get_node("Game")
			var ids: PackedStringArray = a.substr(a.find("=") + 1).split(",")
			while Promotion.skill_slots(g.state.rank) < ids.size() and g.state.rank < 30:
				g.state.rank += 1
			g.state.skills.clear()
			for i in g.state.skill_slots.size():
				g.state.skill_slots[i] = ""
				g.state.boss_slots[i] = ""
			var slot := 0
			for id in ids:
				SkillBook.add_skill(g.state, id)
				SkillBook.equip(g.state, slot, id, true)
				if SkillBook.equip(g.state, slot, id):
					slot += 1
			g.stats_changed()
	if frames == 2 and OS.get_cmdline_user_args().has("late"):
		var g = root.get_node("Game")
		for slot in GearDB.SLOTS:
			for rk in [20, 24, 27, 30, 33, 35]:
				g.state.items[GearDB.item_id(slot, rk)] = {"level": 12, "count": 3, "awaken": (rk % 4)}
			g.state.equipped[slot] = 33
		g.state.items[GearDB.item_id("weapon", 35)]["awaken"] = 3
		g.state.equipped["weapon"] = 35
		g.gear_changed()
	if frames == 4 and OS.get_cmdline_user_args().has("fusion"):
		var g = root.get_node("Game")
		for id in ["lunge", "cleave"]:
			SkillBook.add_skill(g.state, id)
			g.state.skills[id]["level"] = SkillDB.MAX_LEVEL
			g.state.skills[id]["count"] = 23
		var sp = root.find_children("*", "SkillsPanel", true, false)[0]
		sp._select("lunge")
		sp._on_fuse()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nav=") and frames == int(a.get_slice("@", 1)):
			root.find_child("Nav", true, false).find_child(a.trim_prefix("nav=").get_slice("@", 0), true, false).pressed.emit()
	if frames == 60 and OS.get_cmdline_user_args().has("door"):
		root.find_children("*", "ShopDoor", true, false)[0].pressed.emit()
	if frames == 4 and OS.get_cmdline_user_args().has("expanded"):
		root.get_child(root.get_child_count() - 1).set_expanded(true)
	for a in OS.get_cmdline_user_args():
		if frames == 6 and a.begins_with("journal="):
			load("res://scripts/ui/journal_dialog.gd").open(root.find_children("*", "TopBar", true, false)[0])
			var pages: Control = root.find_children("*", "JournalPanel", true, false)[0]
			pages._selected = a.substr(8)
			pages._year = a.substr(8, 4).to_int()
			pages._month = a.substr(13, 2).to_int()
			pages.refresh()
	if frames == 2 and OS.get_cmdline_user_args().has("book"):
		Alistair.book_again = true
	if frames == 4 and OS.get_cmdline_user_args().has("journal"):
		load("res://scripts/ui/journal_dialog.gd").open(root.find_children("*", "TopBar", true, false)[0])
	for a in OS.get_cmdline_user_args():
		if frames == 5 and a in ["fireside_done", "fireside_past"]:
			var g = root.get_node("Game")
			var day: String = Vesper.now()["day"]
			var note := "Finally fixed the fence. The dogs were wild all afternoon, but we got a long walk in before dark."
			var picks := {"mood": 4, "energy": 2, "sleep": 3, "stress": 4, "productive": 5, "connection": 4}
			g.finish_fireside(day, picks, note)
			if a == "fireside_past":
				load("res://scripts/ui/fireside_dialog.gd").open(root.find_children("*", "TopBar", true, false)[0], day)
	for a in OS.get_cmdline_user_args():
		if frames == 8 and a.begins_with("owl="):
			var camp = root.find_children("*", "CampScreen", true, false)[0]
			var talk = camp.talk
			var to: PackedStringArray = a.substr(4).split(":")
			if to[0] in ["chat", "bye"]:
				root.get_node("Game").finish_fireside(Vesper.now()["day"], {"mood": 4}, "")
				camp.scene.owl_wanted = true
				camp.scene.skip()
				talk.chat()
			else:
				root.get_node("Game").state.alistair["met"] = true
				camp._hold_last_light()
				for q in Fireside.QUESTIONS:
					if to[0] == "hello":
						break
					talk.go_on()
					talk.go_on() # one for the line, one to go on
					if q[0] == to[0]:
						if to.size() > 1:
							talk.pick(int(to[1]))
						break
					talk.pick(4)
				if to[0] == "note":
					talk.go_on()
					talk.go_on()
			for k in OS.get_cmdline_user_args():
				if k.begins_with("keyboard="):
					talk.keyboard = float(k.substr(9))
	if frames == 4 and OS.get_cmdline_user_args().has("menu"):
		root.find_children("*", "TopBar", true, false)[0]._open_menu()
	if frames == 4 and OS.get_cmdline_user_args().has("settings"):
		load("res://scripts/ui/settings_dialog.gd").open(root.find_children("*", "TopBar", true, false)[0])
	for a in OS.get_cmdline_user_args():
		if frames == 2 and a.begins_with("clock="):
			Vesper.clock = {"day": a.substr(6, 10), "hour": int(a.substr(17))}
		if frames == 3 and a.begins_with("stuck="):
			var st = root.get_node("Game").state
			st.vesper["boss_stage"] = st.stage
			st.vesper["boss_losses"] = int(a.substr(6))
		if frames == 3 and a == "met":
			var g = root.get_node("Game")
			for item in Vesper.news(g.state, g.journal, Vesper.now()):
				if item.has("mark"):
					g.state.vesper["marks"][item["mark"]] = item["value"]
			g.state.vesper["last_visit"] = Vesper.now()["day"]
		if frames == 12 and a.begins_with("talk="):
			var g = root.get_node("Game")
			var until := a.substr(5)
			for i in (int(until) if until.is_valid_int() else 80):
				var line := Vesper.tap(g.state, g.journal, Vesper.now(), g.rng)
				root.find_children("*", "Shopkeeper", true, false)[0].speak(line)
				if line["topic"] == until:
					break
		if frames == 12 and a.begins_with("vesper="):
			root.find_children("*", "Shopkeeper", true, false)[0].speak(
				Vesper._say(root.get_node("Game").state, [a.substr(7)], {}, root.get_node("Game").rng))
		if frames == 3 and a.begins_with("cape="):
			HeroLook.pick(root.get_node("Game").state.appearance, "scarf", a.substr(5).to_int())
			root.get_node("Game").look_changed.emit()
		if frames == 3 and a.begins_with("hair="):
			root.get_node("Game").state.appearance["hair_style"] = a.substr(5).to_int()
			root.get_node("Game").look_changed.emit()
		if frames == 3 and a.begins_with("outfit="):
			root.get_node("Game").state.appearance["outfit"] = a.substr(7)
			root.get_node("Game").look_changed.emit()
		if frames == 3 and a.begins_with("worn="):
			root.get_node("Game").state.appearance["worn"] = a.substr(5)
			root.get_node("Game").look_changed.emit()
		if frames == 5 and a.begins_with("campcat="):
			root.find_children("*", "CampScene", true, false)[0].set_cat(a.substr(8).replace("none", ""))
		if frames == 100 and a.begins_with("campvesper="):
			root.find_children("*", "CampScene", true, false)[0]._vesper_time = a.substr(11).to_float()
		if frames == 5 and a.begins_with("cat="):
			var bits: PackedStringArray = a.substr(4).split(":")
			var bv = root.find_children("*", "BattleView", true, false)[0]
			var c = bv.spawn_cat(bits[1] if bits.size() > 1 else "coon", bits[0])
			c.world_x = root.get_node("Game").combat.distance + (bv.size.x * 0.55 - bv._hero_x()) / 3.0
		if frames == 3 and a == "allgear":
			Cheats.unlock_all_gear(root.get_node("Game").state)
		if frames == 3 and a == "allstages":
			Cheats.unlock_all_stages(root.get_node("Game").state)
		if frames == 4 and a.begins_with("weapon="):
			root.get_node("Game").state.equipped["weapon"] = int(a.substr(7))
			root.get_node("Game").gear_changed()
		if frames == 4 and a.begins_with("slot="):
			root.find_children("*", "GearPanel", true, false)[0]._select_slot(a.substr(5))
		if frames == 4 and a.begins_with("armor="):
			root.get_node("Game").state.equipped["armor"] = int(a.substr(6))
			root.get_node("Game").gear_changed()
		if frames == 5 and a == "cheats":
			root.get_node("Game").state.settings["dev_mode"] = true
			var sd = load("res://scripts/ui/settings_dialog.gd").open(root.find_children("*", "TopBar", true, false)[0])
			var cd = load("res://scripts/ui/cheats_dialog.gd").open(sd)
			if OS.get_cmdline_user_args().has("reset_ask"):
				cd.confirm_reset()
		if frames == 6 and a.begins_with("item="):
			root.find_children("*", "GearPanel", true, false)[0]._select_rank(int(a.substr(5)))
		if frames == 2 and a == "freeused":
			root.get_node("Game").state.free_pull_day = DayKey.today()
			root.get_node("Game").changed.emit()
		if frames == 2 and a.begins_with("shop="):
			banner = a.substr(5)
		if frames == 5 and a == "odds":
			root.find_children("*", "ShopPanel", true, false)[0]._show_odds(banner)
		if frames == 10 and a.begins_with("pull="):
			var shop = root.find_children("*", "ShopPanel", true, false)[0]
			if OS.get_cmdline_user_args().has("pull_rare"):
				root.get_node("Game").state.summons[banner]["pulls"] = Balance.SUMMON_LEVEL_PULLS[4]
				root.get_node("Game").state.summons[banner]["pity"] = Balance.PITY_PULLS - 3
			shop._buy(banner, int(a.substr(5)))
		if frames == 6 and a.begins_with("skill="):
			root.find_children("*", "SkillsPanel", true, false)[0]._select(a.substr(6))
	if frames == 20 and OS.get_cmdline_user_args().has("reset"):
		root.get_node("Game").state.settings["update_channel"] = "test"
		root.get_node("Game").state.settings["dev_mode"] = true
		root.get_node("Game").reset_to_fresh_install()
	if frames > 2 and OS.get_cmdline_user_args().has("even"):
		var fight: Combat = root.get_node("Game").combat
		for e in fight.enemies:
			if not e.has("even"):
				e["even"] = true
				e["atk"] = fight.stats["hp"] * 0.01
				e["max_hp"] = fight.stats["atk"] * (16.0 if e["boss"] else maxf(16.0 / Balance.wave_size(root.get_node("Game").state.stage), 0.9))
				e["hp"] = e["max_hp"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ready=") and frames == int(a.substr(6)):
			for sk in root.get_node("Game").combat.skills:
				sk["cd"] = 0.0
	if frames == 5 and OS.get_cmdline_user_args().has("boss"):
		root.get_node("Game").combat.request_boss()
	if frames == 5 and OS.get_cmdline_user_args().has("trial"):
		root.get_node("Game").combat.request_trial()
	if frames == 5:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("trial="):
				root.get_node("Game").combat.request_sparring(int(a.substr(6)))
			if a.begins_with("promoted="):
				root.get_node("Game").promoted.emit(int(a.substr(9)))
	if frames == 5 and OS.get_cmdline_user_args().has("trialwait"):
		# The monster usually comes on the next frame, and the page closes; this only shows the wait.
		var page = root.find_children("*", "PromotionPanel", true, false)[0]
		page._requested = true
		page.refresh()
	if frames == 4 and OS.get_cmdline_user_args().has("editor"):
		var tp = root.find_children("*", "LedgerPanel", true, false)[0]
		load("res://scripts/ui/task_editor.gd").open(tp, "", "Walked the dogs")
	if frames == 3 and tab >= 0:
		var tcs = root.find_children("*", "TabContainer", true, false)
		if tcs.size() > 0: tcs[0].current_tab = tab
		for a in OS.get_cmdline_user_args():
			if a.begins_with("sub="):
				var subs = tcs[0].get_current_tab_control().find_children("*", "SubTabs", true, false)
				if subs.size() > 0: subs[0].show_page(int(a.substr(4)))
	if frames == 2:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("stage="):
				var g = root.get_node("Game")
				g.state.stage = int(a.substr(6))
				g.state.best_stage = maxi(g.state.best_stage, g.state.stage)
				g.combat.enemies.clear() # the first stage's wave is out already
	if frames == 2:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("level="):
				var g = root.get_node("Game")
				g.state.hero_level = int(a.substr(6))
				g.state.hero_exp = Balance.exp_to_next(g.state.hero_level) * 0.62
				HeroLevel.spend(g.state, "might", g.state.hero_level / 2)
				HeroLevel.spend(g.state, "fortitude", g.state.hero_level / 4)
				g.stats_changed()
			if a.begins_with("favor="):
				var g = root.get_node("Game")
				g.state.errand = int(a.substr(6))
				if OS.get_cmdline_user_args().has("favor_ready"):
					var step: Array = VesperFavors.current(g.state)
					if step[0] == "growth":
						g.state.growth[step[1]] = step[2]
				g.changed.emit()
			if a.begins_with("best="):
				root.get_node("Game").state.best_stage = int(a.substr(5))
			if a.begins_with("waves="):
				root.get_node("Game").state.waves = int(a.substr(6))
		if OS.get_cmdline_user_args().has("runend"):
			root.get_node("Game").state.waves = Balance.WAVES - 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("away=") and frames >= 30 and frames < 30 + 10 * int(a.substr(5)) and frames % 10 == 0:
			root.get_node("Game")._offline._last_frame -= 7200.0 # as if Android froze the game
		if a.begins_with("night=") and frames == int(a.substr(6)):
			root.get_node("Game").state.alistair["met"] = true
			root.get_node("Game")._offline._last_frame -= 8 * 3600.0
		if a.begins_with("collect=") and frames == int(a.substr(8)):
			root.find_children("*", "SpoilsButton", true, false)[0].pressed.emit()
	if frames == 4 and OS.get_cmdline_user_args().has("map"):
		load("res://scripts/ui/region_map.gd").open(root.find_children("*", "BattleView", true, false)[0])
	if frames == 4 and OS.get_cmdline_user_args().has("quiet"):
		root.get_node("Game").state.vesper["favor"] = root.get_node("Game").state.errand
	if frames == 60 and OS.get_cmdline_user_args().has("guide_tap"):
		root.find_children("*", "FavorButton", true, false)[0].pressed.emit()
	if frames == 90 and OS.get_cmdline_user_args().has("favor_claim"):
		root.find_children("*", "FavorsDialog", true, false)[0]._on_claim()
	if frames == 8 and (OS.get_cmdline_user_args().has("settings_end") or OS.get_cmdline_user_args().has("bottom")):
		for sc in root.find_children("*", "ScrollContainer", true, false):
			sc.scroll_vertical = 99999
	var burst := 0
	var every := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("burst="): burst = int(a.substr(6))
		if a.begins_with("every="): every = maxi(1, int(a.substr(6)))
	# Draws only the frames a burst saves, which is several times faster. It needs --fixed-fps (screenshots.sh capture sets both),
	# and must go if the game gets GPU particles.
	if burst > 0 and OS.get_cmdline_user_args().has("fixed"):
		RenderingServer.render_loop_enabled = (frames + 1 - target) % every == 0 and frames + 1 >= target
	if burst > 0 and frames >= target and (frames - target) % every == 0:
		var n := (frames - target) / every
		var suffix := ("_%03d.png" % n) if burst > 100 else ("_%02d.png" % n)
		_shot().save_png(out.replace(".png", suffix))
		if n >= burst - 1: quit()
		return false
	if frames == target:
		_shot().save_png(out)
		quit()
	return false


## The screen, or the part named by crop= (read from the layout, so it follows size changes).
func _shot() -> Image:
	var img := root.get_texture().get_image()
	for a in OS.get_cmdline_user_args():
		if a == "crop=battle" or a == "crop=top":
			var battle: Control = root.find_children("*", "BattleView", true, false)[0]
			var r := battle.get_global_rect()
			if a == "crop=top":
				r = Rect2(0, 0, r.end.x, r.end.y)
			img = img.get_region(Rect2i(r))
	return img

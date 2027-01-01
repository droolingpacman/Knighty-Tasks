class_name CheatsDialog
extends AcceptDialog
## Settings › Developer › Cheats: shortcuts for testing on a phone.

const DANGER := Color("e05a4f") ## The reset button: red text, unlike the other cheats.


static func open(parent: Node) -> CheatsDialog:
	var d := CheatsDialog.new()
	parent.add_child(d)
	d._setup()
	d.popup_centered(Vector2i(600, 0))
	return d


func _setup() -> void:
	ok_button_text = "Done"
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	var box := UITheme.frame_dialog(self, "Cheats", "For testing. These change your save for real.")
	var note := UITheme.label("", 22, UITheme.GOOD)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(520, 0)

	var gear := UITheme.button("Unlock all gear", 24)
	gear.custom_minimum_size = Vector2(0, 64)
	gear.pressed.connect(func():
		var n := Cheats.unlock_all_gear(Game.state)
		Game.gear_changed()
		Game.save_game()
		note.text = "Unlocked %d items. Equip them from the Gear tab." % n if n > 0 else "You already have every item.")
	var unlocks := HBoxContainer.new() # side by side: the dialog already fills a small screen
	gear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlocks.add_child(gear)
	box.add_child(unlocks)

	var skills := UITheme.button("Unlock all skills", 24)
	skills.name = "Skills"
	skills.custom_minimum_size = Vector2(0, 64)
	skills.pressed.connect(func():
		var n := Cheats.unlock_all_skills(Game.state)
		Game.stats_changed()
		Game.save_game()
		note.text = "Unlocked %d skills. Equip them from the Skills tab." % n if n > 0 else "You already have every skill.")
	skills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlocks.add_child(skills)

	var stages := UITheme.button("Unlock all stages", 24)
	stages.custom_minimum_size = Vector2(0, 64)
	stages.pressed.connect(func():
		var n := Cheats.unlock_all_stages(Game.state)
		Game.changed.emit()
		Game.save_game()
		note.text = "Opened %d stages, up to %s. Travel from the Region Map." % [n,
			Balance.stage_name(Game.state.best_stage)] if n > 0 else "Every region is already open.")
	stages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var places := HBoxContainer.new()
	places.add_child(stages)
	box.add_child(places)
	var book := UITheme.button("Bring the book", 24)
	book.name = "Book"
	book.custom_minimum_size = Vector2(0, 64)
	book.pressed.connect(func():
		Alistair.book_again = true
		note.text = "Alistair is at the camp with the book. Your days stay as they are.")
	book.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	places.add_child(book)
	box.add_child(note)
	box.add_child(_rank_picker(func(r): return "Fight %s" % Promotion.monster_card(r)[0], func(r): Game.combat.request_sparring(r)))
	var fair := UITheme.label("A practice fight: the monster is always about as strong as you. For its real strength, take the Trial.", 20, UITheme.DIM)
	fair.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fair.custom_minimum_size = Vector2(520, 0)
	box.add_child(fair)

	box.add_child(_rank_picker(func(r): return "Promotion to %s" % Promotion.name_of(r), func(r): Game.promoted.emit(r)))

	box.add_child(_wardrobe())
	var dressed := UITheme.label("Vesper and Alistair dress for the holidays by the date. Pick an outfit to see it now, until the game closes. Alistair is out after 5 PM.", 20, UITheme.DIM)
	dressed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dressed.custom_minimum_size = Vector2(520, 0)
	box.add_child(dressed)

	var switches := HBoxContainer.new()
	box.add_child(switches)
	var slots := CheckButton.new()
	slots.name = "Slots"
	slots.text = "All skill slots"
	slots.add_theme_font_size_override("font_size", 22)
	slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots.button_pressed = bool(Game.state.settings.get("dev_slots", false))
	slots.toggled.connect(func(on: bool):
		Game.state.settings["dev_slots"] = on
		Game.stats_changed()
		Game.save_game())
	switches.add_child(slots)
	var cats := CheckButton.new()
	cats.text = "Cat every stage"
	cats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cats.add_theme_font_size_override("font_size", 22)
	cats.button_pressed = bool(Game.state.settings.get("dev_cats", false))
	cats.toggled.connect(func(on: bool): Game.state.settings["dev_cats"] = on)
	switches.add_child(cats)

	# What the phone reports about its screen, to tune ScreenFit (folded and unfolded).
	var screen := UITheme.label(ScreenFit.describe(get_tree().root), 20, UITheme.DIM)
	screen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.custom_minimum_size = Vector2(520, 0)
	box.add_child(screen)

	# Last, set apart and in red: the one that can't be undone.
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	box.add_child(gap)
	box.add_child(UITheme.divider())
	var reset := UITheme.button("Reset to a fresh install", 24)
	reset.custom_minimum_size = Vector2(0, 64)
	reset.add_theme_color_override("font_color", DANGER)
	reset.add_theme_color_override("font_hover_color", DANGER.lightened(0.25))
	reset.pressed.connect(confirm_reset)
	box.add_child(reset)
	var warn := UITheme.label("Deletes all progress, tasks and history. Keeps the update channel and developer mode.", 20, UITheme.DIM)
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.custom_minimum_size = Vector2(520, 0)
	box.add_child(warn)


## Picks a rank from Squire up and does something with it, whatever the knight's own. `words` says what, by the rank.
func _rank_picker(words: Callable, action: Callable) -> Control:
	var row := HBoxContainer.new()
	var go := UITheme.button("", 24)
	go.custom_minimum_size = Vector2(0, 64)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var last := Promotion.RANKS.size() - 1
	var pick := [clampi(Game.state.rank + 1, 1, last)]
	var show_pick := func(): go.text = words.call(pick[0])
	for step in [-1, 1]:
		var turn := UITheme.button("<" if step < 0 else ">", 24)
		turn.custom_minimum_size = Vector2(64, 64)
		turn.pressed.connect(func():
			pick[0] = wrapi(pick[0] + step, 1, last + 1)
			show_pick.call())
		row.add_child(turn)
		if step < 0:
			row.add_child(go)
	go.pressed.connect(func():
		get_tree().call_group("menu_host", "go_home")
		action.call(pick[0]))
	show_pick.call()
	return row


## Picks what Vesper and Alistair wear, whatever the date.
func _wardrobe() -> Control:
	var row := HBoxContainer.new()
	var ids := ["", Wardrobe.EVERYDAY] + Wardrobe.OCCASIONS.map(func(o): return o["id"])
	var names := ["by the date", "everyday"] + Wardrobe.OCCASIONS.map(func(o): return o["name"])
	var shown := UITheme.label("", 24)
	shown.name = "Dressed"
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var show_pick := func(): shown.text = "Outfits: %s" % names[ids.find(Wardrobe.preview)]
	for step in [-1, 1]:
		var turn := UITheme.button("<" if step < 0 else ">", 24)
		turn.name = "EarlierOutfit" if step < 0 else "NextOutfit"
		turn.custom_minimum_size = Vector2(64, 64)
		turn.pressed.connect(func():
			Wardrobe.preview = ids[wrapi(ids.find(Wardrobe.preview) + step, 0, ids.size())]
			show_pick.call())
		row.add_child(turn)
		if step < 0:
			row.add_child(shown)
	show_pick.call()
	return row


## Asks before wiping everything; on yes, Game starts over as a new install.
func confirm_reset() -> ConfirmationDialog:
	var d := ConfirmationDialog.new()
	d.ok_button_text = "Reset"
	d.cancel_button_text = "Keep my save"
	var box := UITheme.frame_dialog(d, "Reset everything?",
		"This deletes your game progress, tasks, past pages and settings, as if the game were just installed. It can't be undone.")
	var keep := UITheme.label("Kept: the update channel and developer mode.", 22, UITheme.GOOD)
	keep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keep.custom_minimum_size = Vector2(520, 0)
	box.add_child(keep)
	d.confirmed.connect(Game.reset_to_fresh_install)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered(Vector2i(600, 0))
	return d

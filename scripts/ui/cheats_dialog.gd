class_name CheatsDialog
extends AcceptDialog
## Settings › Developer › Cheats: shortcuts for testing on a phone.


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
	gear.custom_minimum_size = Vector2(0, 72)
	gear.pressed.connect(func():
		var n := Cheats.unlock_all_gear(Game.state)
		Game.gear_changed()
		Game.save_game()
		note.text = "Unlocked %d items. Equip them from the Gear tab." % n if n > 0 else "You already have every item.")
	box.add_child(gear)
	box.add_child(note)

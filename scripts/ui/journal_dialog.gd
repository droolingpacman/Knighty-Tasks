class_name JournalDialog
extends AcceptDialog
## "Past pages" in the top bar's menu, the journal: the month calendar, each day's log and backups.


static func open(parent: Node) -> JournalDialog:
	var d := JournalDialog.new()
	parent.add_child(d)
	d._setup()
	d.popup_centered(Vector2i(700, 0))
	return d


func _setup() -> void:
	ok_button_text = "Done"
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	var frame := UITheme.frame_dialog(self, "Past pages")
	var panel := JournalPanel.new()
	# As tall as the screen has room for, up to a full day's list.
	panel.custom_minimum_size = Vector2(640, clampf(get_parent().get_viewport().get_visible_rect().size.y - 290.0, 990.0, 1090.0))
	frame.add_child(panel)

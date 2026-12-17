class_name JournalDialog
extends AcceptDialog
## The journal (the book button in the top bar): the month calendar, each day's log and backups.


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
	var frame := UITheme.frame_dialog(self, "Journal")
	var panel := JournalPanel.new()
	panel.custom_minimum_size = Vector2(640, 1000)
	frame.add_child(panel)

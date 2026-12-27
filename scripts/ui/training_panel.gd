class_name TrainingPanel
extends VBoxContainer
## Self › Training: the six drills, Body's paid with Crystals and Heart's with Hearts. Each row fills ten notches on the way to
## its next milestone. The two groups stand side by side on a wide screen.

const COLORS := {"crystals": Color("4fd1e0"), "hearts": Color("e8606a")}

var _rows := {} ## drill -> UpgradeRow


func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var groups := ReflowGrid.new(600.0)
	groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	groups.add_theme_constant_override("h_separation", 20)
	groups.add_theme_constant_override("v_separation", 16)
	scroll.add_child(groups)
	for currency in Training.GROUPS:
		groups.add_child(_group(currency))
	Game.changed.connect(refresh)
	refresh()


func _group(currency: String) -> Control:
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	group.add_child(head)
	head.add_child(UITheme.title(Training.GROUPS[currency][0], 26))
	var from := UITheme.label(Training.GROUPS[currency][1], 22, UITheme.DIM)
	from.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(from)
	head.add_child(CurrencyChip.new(currency))
	for key in Training.paid_with(currency):
		var row := UpgradeRow.new(Training.icon(key), Training.DRILLS[key]["name"], COLORS[currency], Balance.TRAINING_STEP,
			currency, _train.bind(key))
		_rows[key] = row
		group.add_child(row)
	return group


## The button Vesper's guide points at for a drill.
func guide_target(what: String) -> Control:
	return _rows[what].buy


func _train(key: String) -> void:
	if Training.train(Game.state, key):
		var milestone: bool = Game.state.training[key] % Balance.TRAINING_STEP == 0
		Sound.play("merge" if milestone else "upgrade")
		Game.stats_changed()


func refresh() -> void:
	if _rows.is_empty() or (not is_visible_in_tree() and _rows["power"].level.text != ""):
		return
	var s := Game.state
	for key in _rows:
		var row: UpgradeRow = _rows[key]
		row.level.text = "Lv %d" % s.training[key]
		row.effect.text = Training.text(s, key)
		row.bar.filled = s.training[key] % Balance.TRAINING_STEP
		row.set_note("Lv %d gives +%d%% more" % [Training.next_milestone(s, key), roundi(Balance.TRAINING_STEP_PCT)])
		row.set_price(str(Training.cost(s, key)), Training.can_train(s, key))


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()

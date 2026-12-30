class_name RegionMap
extends AcceptDialog
## The region map (tap the stage bar): a banner for every land. Tapping an
## unlocked land shows its stages; tapping a stage moves the knight there. Any
## cleared stage and the next one can be picked.

const COLUMNS := 5

var _list: VBoxContainer
var _scroll: ScrollContainer
var _stages := {} ## land index -> its stage panel (shown under the banner when opened)


static func open(parent: Node) -> RegionMap:
	var d := RegionMap.new()
	parent.add_child(d)
	d._setup()
	d.popup_centered(Vector2i(660, 0))
	return d


func _setup() -> void:
	ok_button_text = "Close"
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	var s := Game.state
	var frame := UITheme.frame_dialog(self, "Region Map")

	if s.stage != s.best_stage:
		var front := UITheme.accent(UITheme.button("To the front: %s" % Biomes.place_name(s.best_stage), 22))
		front.icon = UITheme.nav_icon("power", 2)
		front.custom_minimum_size = Vector2(0, 64)
		front.disabled = Game.combat.trial_active
		front.pressed.connect(func(): _go(s.best_stage))
		frame.add_child(front)
	if Game.combat.trial_active:
		var note := UITheme.label("Finish the promotion trial before you travel.", 20, UITheme.DIM)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		frame.add_child(note)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(620, 860)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 14)
	_scroll.add_child(_list)

	var here := Biomes.index_for_stage(s.stage)
	for i in Biomes.LIST.size():
		var banner := LandBanner.new().setup(i)
		_list.add_child(banner)
		if not banner.locked:
			banner.pressed.connect(func(): _toggle(i))
	_toggle(here)
	_scroll_to.call_deferred(here)


## Shows or hides a land's stages under its banner.
func _toggle(land: int) -> void:
	var banner: LandBanner = _list.get_child(_banner_index(land))
	if _stages.has(land):
		_stages[land].visible = not _stages[land].visible
		banner.opened = _stages[land].visible
		return
	var panel := _stage_panel(land)
	_stages[land] = panel
	banner.opened = true
	_list.add_child(panel)
	_list.move_child(panel, banner.get_index() + 1)


func _banner_index(land: int) -> int:
	for c in _list.get_children():
		if c is LandBanner and c.land == land:
			return c.get_index()
	return 0


func _scroll_to(land: int) -> void:
	await get_tree().process_frame # let the list lay itself out first
	var banner: Control = _list.get_child(_banner_index(land))
	_scroll.scroll_vertical = int(banner.position.y)


## The land's chapters, each a row of stage buttons I–X.
func _stage_panel(land: int) -> Control:
	var s := Game.state
	var per := Balance.STAGES_PER_CHAPTER
	var first := Biomes.first_stage(land)
	var end := Biomes.end_stage(land)
	if end < 0: # the last land goes on: show up to the chapter after the deepest one
		end = maxi(first, (s.best_stage / per + 1) * per)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	for chapter_start in range(first, end, per):
		var head := UITheme.label("Chapter %d · %s" % [Biomes.chapter_of(chapter_start),
			Biomes.area_name(chapter_start)], 22, UITheme.GOLD)
		box.add_child(head)
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		for st in range(chapter_start, chapter_start + per):
			grid.add_child(_stage_button(st))
		box.add_child(grid)
	return box


func _stage_button(st: int) -> Button:
	var s := Game.state
	var zone := Biomes.zone(st)
	var b := UITheme.button(zone, 22)
	b.custom_minimum_size = Vector2(112, 84)
	b.theme_type_variation = "QuietButton"
	b.tooltip_text = "%s (stage %s)" % [Biomes.place_name(st), Balance.stage_name(st)]
	if st > s.best_stage:
		b.icon = UITheme.nav_icon("lock", 2)
		b.disabled = true
	elif st == s.stage:
		UITheme.pick(b).button_pressed = true
		b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("pressed")) # marked during a Trial too
	elif st == s.best_stage: # the next boss to beat
		b.icon = UITheme.nav_icon("power", 2)
		b.add_theme_color_override("font_color", UITheme.GOLD)
	if Game.combat.trial_active:
		b.disabled = true
	b.pressed.connect(func(): _go(st))
	return b


func _go(stage: int) -> void:
	if Game.go_to_stage(stage):
		queue_free()

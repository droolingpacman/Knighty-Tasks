class_name LookPanel
extends HBoxContainer
## Self › Look: the knight as he looks now, always in view, and everything he can change into beside him: the keepsakes earned by
## logging tasks (Outfits), his clothes, and his face. Each choice is a tile that shows him in it (LookTile) or a color
## (Swatch). A phone shows one of the three groups at a time, picked with the tabs; a wide screen all of them.
## The weapon in his hands and the armor's grade are the equipped ones.

const PREVIEW_SCALE := 4
const PREVIEW := Vector2(296, 300) ## Wide enough for the longest weapon as he stands and runs...
const PREVIEW_LEFT := 8 ## ...from this column of his frame on.
const PREVIEW_CARRIED := -5 ## The same with a heavy weapon, which sticks out behind his shoulder.
const PREVIEW_LOW := 7 ## Pixels of his under his frame, for the head of a hammer as it lands.
const FLOOR := 44.0 ## How high the ground he stands on is.
const POSES := {"idle": "Stand", "run": "Run", "attack": "Attack"}
const GROUPS := {"outfits": "Keepsakes", "clothes": "Clothes", "face": "Face"}
const COLUMNS := 3
const GAP := 10
const PAD := 12
const GROUP_WIDTH := COLUMNS * LookTile.SIDE + (COLUMNS - 1) * GAP + 2 * PAD
const WORDS := {"None": "None", HeroLook.CAPE_OWN: "Own"} ## What a choice that isn't a color says on its swatch.

var _hero := HeroSprite.new()
var _pose := "idle"
var _pose_timer := 0.0
var _pose_buttons := {}
var _group := "outfits" ## The one a phone shows.
var _wide := false
var _tabs: HBoxContainer
var _tab_buttons := {}
var _groups := {} ## group -> VBoxContainer
var _values := {} ## choice -> the Label naming what's picked
var _slabs := {} ## choice -> its slab
var _notes := {} ## choice -> the Label that says why it doesn't show; hidden while it does
var _picks := {} ## choice -> its tiles or swatches, in the order of HeroLook.options()
var _worn := {} ## what look["worn"] can hold -> LookTile
var _outfits := {} ## outfit id, or "" for none -> LookTile
var _shoulders: CheckButton
var _asked := "" ## The locked piece tapped last, or "": the slab on top is about it, or else about what he has on.
var _goal_name: Label
var _goal_needs: Label
var _goal_bar: ProgressBar
var _goal_count: Label


func _ready() -> void:
	name = "Look"
	add_theme_constant_override("separation", 16)
	add_child(_build_preview())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	add_child(right)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	right.add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var columns := ReflowGrid.new(GROUP_WIDTH, GROUPS.size())
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("h_separation", 14)
	columns.all_or_one = true
	columns.columns_changed.connect(func(n: int): _set_wide(n == GROUPS.size()))
	scroll.add_child(columns)
	for group in GROUPS:
		_tabs.add_child(_toggle(GROUPS[group], show_group.bind(group), _tab_buttons, group))
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 10)
		columns.add_child(column)
		_groups[group] = column
	_build_outfits(_groups["outfits"])
	_build_clothes(_groups["clothes"])
	_build_face(_groups["face"])

	Game.look_changed.connect(refresh)
	Game.journal_changed.connect(refresh)
	_set_wide(false)
	show_pose("idle")


func _build_preview() -> Control:
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = PREVIEW.x
	left.add_theme_constant_override("separation", 10)
	var stage := Control.new()
	stage.custom_minimum_size = PREVIEW
	stage.clip_contents = true
	left.add_child(stage)
	var wall := Panel.new()
	wall.size = PREVIEW
	wall.add_theme_stylebox_override("panel", UITheme.piece("stone", 0))
	stage.add_child(wall)
	var ground := Panel.new()
	ground.position.y = PREVIEW.y - FLOOR
	ground.size = Vector2(PREVIEW.x, FLOOR)
	ground.add_theme_stylebox_override("panel", UITheme.row(0, Color.WHITE, 0.09))
	stage.add_child(ground)
	_hero.scale = Vector2(PREVIEW_SCALE, PREVIEW_SCALE)
	_hero.position.y = PREVIEW.y - (HeroLook.rig().frame + PREVIEW_LOW) * PREVIEW_SCALE
	stage.add_child(_hero)
	var frame := Panel.new()
	frame.size = PREVIEW
	frame.add_theme_stylebox_override("panel", UITheme.box(Color(0, 0, 0, 0), UITheme.BORDER, 2, 8, 0))
	stage.add_child(frame)

	var poses := HBoxContainer.new()
	poses.add_theme_constant_override("separation", 6)
	left.add_child(poses)
	for pose in POSES:
		poses.add_child(_toggle(POSES[pose], show_pose.bind(pose), _pose_buttons, pose))
	var random := UITheme.button("Randomize", 22)
	random.theme_type_variation = "QuietButton"
	random.tooltip_text = "Hair, colors and cape at random"
	random.custom_minimum_size = Vector2(0, 56)
	random.pressed.connect(_randomize)
	left.add_child(random)
	return left


## A button of a row of which one is on, kept in `into`.
func _toggle(text: String, action: Callable, into: Dictionary, key: String) -> Button:
	var b := UITheme.button(text, 22)
	UITheme.pick(b)
	b.custom_minimum_size = Vector2(0, 56)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	into[key] = b
	return b


func _build_outfits(column: Control) -> void:
	var grid := _grid(_slab(column, "outfit", "Keepsake"))
	for id in [""] + Outfits.LIST.map(func(o): return o["id"]):
		var tile := LookTile.new(LookTile.FIGURE)
		tile.name = id if id != "" else "none"
		tile.pressed.connect(_pick_outfit.bind(id))
		grid.add_child(tile)
		_outfits[id] = tile

	var goal := PanelContainer.new()
	goal.add_theme_stylebox_override("panel", UITheme.row(PAD, UITheme.GOLD, 0.06))
	column.add_child(goal)
	column.move_child(goal, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	goal.add_child(box)
	_goal_name = UITheme.label("", 24, UITheme.GOLD)
	_goal_name.clip_text = true
	box.add_child(_goal_name)
	var line := HBoxContainer.new()
	box.add_child(line)
	_goal_needs = UITheme.label("", 22)
	_goal_needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal_needs.clip_text = true
	line.add_child(_goal_needs)
	_goal_count = UITheme.label("", 22, UITheme.DIM)
	line.add_child(_goal_count)
	_goal_bar = ProgressBar.new()
	_goal_bar.show_percentage = false
	_goal_bar.custom_minimum_size = Vector2(0, 18)
	_goal_bar.max_value = 1.0
	_goal_bar.step = 0.0
	_goal_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.GOLD))
	box.add_child(_goal_bar)


func _build_clothes(column: Control) -> void:
	var grid := _grid(_slab(column, "worn", "Armor"))
	var all := [HeroLook.WORN_MATCH, HeroLook.WORN_COAT] + range(Balance.GRADES.size()).map(func(g): return "armor_%d" % g)
	for worn: String in all:
		var tile := LookTile.new(LookTile.FIGURE)
		tile.pressed.connect(_pick_worn.bind(worn))
		if worn.begins_with("armor_"):
			var color := GearDB.grade_color(worn.substr(6).to_int() * Balance.TIERS_PER_GRADE)
			tile.set_frame(color.darkened(0.84), color)
		grid.add_child(tile)
		_worn[worn] = tile
	_worn[HeroLook.WORN_MATCH].badge.text = "E"
	_swatches(_slab(column, "coat", "Coat"), "coat")
	_shoulders = CheckButton.new()
	_shoulders.text = "Shoulder armor"
	_shoulders.add_theme_font_size_override("font_size", 22)
	_shoulders.toggled.connect(_on_shoulders_toggled)
	_slabs["coat"].get_child(0).add_child(_shoulders)
	_swatches(_slab(column, "scarf", "Cape"), "scarf")


func _build_face(column: Control) -> void:
	var grid := _grid(_slab(column, "hair_style", "Hair"))
	_picks["hair_style"] = []
	for i in HeroLook.HAIR_STYLES.size():
		var tile := LookTile.new(LookTile.HEAD)
		tile.pressed.connect(_pick.bind("hair_style", i))
		grid.add_child(tile)
		_picks["hair_style"].append(tile)
	_swatches(_slab(column, "hair_color", "Hair color"), "hair_color")
	_swatches(_slab(column, "skin", "Skin"), "skin")
	_swatches(_slab(column, "eyes", "Eyes"), "eyes")


## A slab for one choice: its name, what's picked at the right, and room for a note. Returns the box to fill.
func _slab(column: Control, key: String, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.row(PAD))
	column.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	head.add_child(UITheme.label(title, 24))
	var value := UITheme.label("", 22, UITheme.DIM)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.clip_text = true # A long armor name must not widen the page.
	head.add_child(value)
	var note := UITheme.label("", 22, UITheme.DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.visible = false
	box.add_child(note)
	_values[key] = value
	_notes[key] = note
	_slabs[key] = panel
	return box


func _grid(box: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.custom_minimum_size.x = GROUP_WIDTH - 2 * PAD # so a row that isn't full keeps to the left
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	box.add_child(grid)
	return grid


func _swatches(box: Control, key: String) -> void:
	var grid := _grid(box)
	_picks[key] = []
	var names: Array = HeroLook.options().filter(func(o): return o[0] == key)[0][2]
	for i in names.size():
		var swatch := Swatch.new(HeroLook.shades(key, i), WORDS.get(names[i], ""))
		swatch.tooltip_text = names[i]
		swatch.pressed.connect(_pick.bind(key, i))
		grid.add_child(swatch)
		_picks[key].append(swatch)


## One group at a time, or all of them side by side.
func _set_wide(wide: bool) -> void:
	_wide = wide
	_tabs.visible = not wide
	show_group(_group)


func show_group(group: String) -> void:
	_group = group
	for g in _groups:
		_groups[g].visible = _wide or g == group
		_tab_buttons[g].set_pressed_no_signal(g == group)
	refresh()


func show_pose(pose: String) -> void:
	_pose = pose
	_pose_timer = 0.0
	for p in _pose_buttons:
		_pose_buttons[p].set_pressed_no_signal(p == pose)
	if pose == "attack":
		_hero.swing(Combat.SWING_WINDUP)
	else:
		_hero.play(pose, true)


func _process(delta: float) -> void:
	# Keep swinging in attack pose, one blow of his combo after another, so the weapon can be admired.
	if _pose == "attack" and is_visible_in_tree():
		_pose_timer += delta
		if _pose_timer > 1.0:
			_pose_timer = 0.0
			_hero.swing(Combat.SWING_WINDUP)


func _pick(key: String, index: int) -> void:
	HeroLook.pick(Game.state.appearance, key, index)
	Sound.play("click")
	Game.look_changed.emit()


func _pick_worn(worn: String) -> void:
	Game.state.appearance["worn"] = worn
	Sound.play("equip")
	Game.look_changed.emit()


## Puts an outfit on, or shows what a locked one takes.
func _pick_outfit(id: String) -> void:
	if id != "" and not Outfits.is_unlocked(Game.journal, id):
		_asked = id
		Sound.play("click")
		refresh()
		return
	_asked = ""
	Game.state.appearance["outfit"] = id
	Sound.play("equip")
	Game.look_changed.emit()


func _randomize() -> void:
	var look: Dictionary = Game.state.appearance
	for opt in HeroLook.options():
		HeroLook.pick(look, opt[0], Game.rng.randi() % opt[2].size())
	Game.look_changed.emit()


func _on_shoulders_toggled(on: bool) -> void:
	Game.state.appearance["show_armor"] = on
	Game.look_changed.emit()


func refresh() -> void:
	if not is_visible_in_tree() or _shoulders == null:
		return
	var s := Game.state
	var look: Dictionary = s.appearance
	var armor := _grade(s.equipped["armor"])
	_hero.apply_look(look, s.equipped["weapon"], armor)
	_hero.position.x = -(PREVIEW_CARRIED if _hero.is_heavy() else PREVIEW_LEFT) * PREVIEW_SCALE
	_hero.play(_pose, false)
	for opt in HeroLook.options():
		var at := HeroLook.picked(look, opt[0])
		_values[opt[0]].text = str(opt[2][at])
		for i in _picks[opt[0]].size():
			_picks[opt[0]][i].selected = i == at
	var outfit := Outfits.find(str(look.get("outfit", "")))
	_note("hair_style", "Hidden by the %s." % outfit["name"] if outfit.get("hides_hair", false) else "")
	_note("scarf", "Hidden by the %s." % outfit["name"] if outfit.has("mantle") else "")
	if _groups["outfits"].visible:
		_refresh_outfits(look, armor)
	if _groups["clothes"].visible:
		_refresh_clothes(look, armor)
	if _groups["face"].visible:
		for i in _picks["hair_style"].size():
			_picks["hair_style"][i].dress(_with(look, {"hair_style": i, "outfit": ""}), armor)


func _refresh_outfits(look: Dictionary, armor: int) -> void:
	var on := str(look.get("outfit", ""))
	if Outfits.find(on).is_empty():
		on = "" # one from a newer build
	var have := Outfits.unlocked(Game.journal)
	_values["outfit"].text = Outfits.find(on).get("name", "None")
	for id: String in _outfits:
		var tile: LookTile = _outfits[id]
		var mine: bool = id == "" or id in have
		tile.dress(_with(look, {"outfit": id}), armor, not mine)
		tile.selected = id == on
		tile.set_frame(Color("101216"), UITheme.BORDER.lightened(0.15) if mine else UITheme.BORDER)
		tile.custom_minimum_size.y = LookTile.SIDE + (0.0 if mine else CollectionTile.BAR_H + 4.0)
		if mine:
			tile.set_bar(-1.0)
		else:
			var o := Outfits.find(id)
			var done := Outfits.progress(Game.journal, o)
			tile.set_bar(float(done) / o["goal"], "%d/%d" % [done, o["goal"]], UITheme.GOLD)
	var shown := Outfits.find(on if _asked == "" else _asked)
	_goal_name.text = shown.get("name", "None")
	_goal_bar.modulate.a = 0.0 if shown.is_empty() else 1.0 # keeps its room, so the tiles don't move under his thumb
	if shown.is_empty():
		_goal_needs.text = "Nothing extra"
		_goal_count.text = ""
		return
	var progress := Outfits.progress(Game.journal, shown)
	_goal_needs.text = Outfits.requirement(shown)
	_goal_count.text = "Earned" if shown["id"] in have else "%d/%d" % [progress, shown["goal"]]
	_goal_bar.value = float(progress) / shown["goal"]


func _refresh_clothes(look: Dictionary, armor: int) -> void:
	var choices := HeroLook.worn_choices(Game.state.items)
	var worn := str(look.get("worn", ""))
	if not worn in choices:
		worn = HeroLook.WORN_MATCH
	_values["worn"].text = HeroLook.worn_name(worn)
	for id: String in _worn:
		var tile: LookTile = _worn[id]
		tile.visible = id in choices
		tile.selected = id == worn
		if tile.visible:
			tile.dress(_with(look, {"worn": id}), armor)
	_slabs["coat"].visible = HeroLook.worn_grade(look, armor) < 0
	_shoulders.set_pressed_no_signal(look.get("show_armor", true))


## Says why a choice doesn't show on him now, or nothing.
func _note(key: String, text: String) -> void:
	_notes[key].text = text
	_notes[key].visible = text != ""


## His look with something changed, for a tile.
static func _with(look: Dictionary, changes: Dictionary) -> Dictionary:
	var out := look.duplicate()
	out.merge(changes, true)
	return out


static func _grade(rank: int) -> int:
	return -1 if rank < 0 else Balance.grade_of(rank)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()

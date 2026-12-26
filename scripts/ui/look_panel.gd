class_name LookPanel
extends HBoxContainer
## "Look" tab: a big preview of the hero and ◀ ▶ pickers for the armor he shows, hair, skin, eyes,
## coat and cape (the coat only while he wears it), plus outfits earned by logging tasks (see Outfits).
## Equipped weapon and armor grades show on the preview too.

const PREVIEW_SCALE := 4
const PREVIEW := Vector2(296, 300) ## Wide enough for the longest weapon as he stands and runs...
const PREVIEW_LEFT := 8 ## ...from this column of his frame on.
const PREVIEW_CARRIED := -5 ## The same with a heavy weapon, which sticks out behind his shoulder.
const PREVIEW_LOW := 7 ## Pixels of his under his frame, for the head of a hammer as it lands.
const POSES := ["idle", "run", "attack"]

var _hero := HeroSprite.new()
var _pose := 0
var _value_labels := {}
var _rows := {}
var _armor_toggle: CheckButton
var _pose_button: Button
var _pose_timer := 0.0
var _outfit_label: Label
var _outfit_next: Label


func _ready() -> void:
	name = "Look"
	add_theme_constant_override("separation", 24)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(PREVIEW.x, 0)
	add_child(left)
	var stage := Panel.new()
	stage.custom_minimum_size = PREVIEW
	stage.add_theme_stylebox_override("panel", UITheme.box(Color("101216"), UITheme.BORDER, 1, 6, 0))
	stage.clip_contents = true
	left.add_child(stage)
	_hero.scale = Vector2(PREVIEW_SCALE, PREVIEW_SCALE)
	_hero.position.y = PREVIEW.y - (HeroLook.rig().frame + PREVIEW_LOW) * PREVIEW_SCALE
	stage.add_child(_hero)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	left.add_child(buttons)
	_pose_button = UITheme.button("Pose: Idle", 20)
	_pose_button.custom_minimum_size = Vector2(0, 64)
	_pose_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pose_button.pressed.connect(_next_pose)
	buttons.add_child(_pose_button)
	var random := UITheme.button("🎲", 22)
	random.tooltip_text = "Randomize"
	random.custom_minimum_size = Vector2(72, 64)
	random.pressed.connect(_randomize)
	buttons.add_child(random)

	left.add_child(UITheme.label("Outfit (from logging)", 17, UITheme.DIM))
	var orow := HBoxContainer.new()
	orow.add_theme_constant_override("separation", 6)
	left.add_child(orow)
	var oprev := UITheme.button("◀", 22)
	oprev.custom_minimum_size = Vector2(64, 64)
	oprev.theme_type_variation = "FlatIcon"
	oprev.pressed.connect(_step_outfit.bind(-1))
	orow.add_child(oprev)
	_outfit_label = UITheme.label("", 19)
	_outfit_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outfit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outfit_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_outfit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	orow.add_child(_outfit_label)
	var onext := UITheme.button("▶", 22)
	onext.custom_minimum_size = Vector2(64, 64)
	onext.theme_type_variation = "FlatIcon"
	onext.pressed.connect(_step_outfit.bind(1))
	orow.add_child(onext)
	_outfit_next = UITheme.label("", 16, UITheme.DIM)
	_outfit_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_outfit_next)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	add_child(right)
	right.add_child(_option_row("worn", "Armor shown (looks only)", _step_worn))
	for opt in HeroLook.options():
		right.add_child(_option_row(opt[0], opt[1], _step.bind(opt[0], opt[2].size())))
	_armor_toggle = CheckButton.new()
	_armor_toggle.text = "Show shoulder armor"
	_armor_toggle.add_theme_font_size_override("font_size", 22)
	_armor_toggle.toggled.connect(_on_armor_toggled)
	right.add_child(_armor_toggle)

	Game.look_changed.connect(refresh)
	Game.journal_changed.connect(refresh)
	refresh()


## A label over ◀ value ▶. `step` is called with -1 or 1.
func _option_row(key: String, label: String, step: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(UITheme.label(label, 18, UITheme.DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var prev := UITheme.button("◀", 22)
	prev.custom_minimum_size = Vector2(64, 64)
	prev.theme_type_variation = "FlatIcon"
	prev.pressed.connect(func(): step.call(-1))
	row.add_child(prev)
	var value := UITheme.label("", 22)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.clip_text = true # A long armor name must not push the arrows off the screen.
	row.add_child(value)
	var next := UITheme.button("▶", 22)
	next.custom_minimum_size = Vector2(64, 64)
	next.theme_type_variation = "FlatIcon"
	next.pressed.connect(func(): step.call(1))
	row.add_child(next)
	_value_labels[key] = value
	_rows[key] = box
	return box


func _step(dir: int, key: String, count: int) -> void:
	var look: Dictionary = Game.state.appearance
	HeroLook.pick(look, key, posmod(HeroLook.picked(look, key) + dir, count))
	Game.look_changed.emit()


## Cycles through matching the equipped armor, his own coat and every armor owned.
func _step_worn(dir: int) -> void:
	var look: Dictionary = Game.state.appearance
	var choices := HeroLook.worn_choices(Game.state.items)
	var at := maxi(choices.find(str(look.get("worn", ""))), 0)
	look["worn"] = choices[posmod(at + dir, choices.size())]
	Game.look_changed.emit()


## Cycles through "None" and the outfits you've unlocked.
func _step_outfit(dir: int) -> void:
	var look: Dictionary = Game.state.appearance
	var choices := [""] + Outfits.unlocked(Game.journal)
	var at := choices.find(str(look.get("outfit", "")))
	look["outfit"] = choices[posmod(at + dir, choices.size())]
	Game.look_changed.emit()


func _randomize() -> void:
	var look: Dictionary = Game.state.appearance
	for opt in HeroLook.options():
		HeroLook.pick(look, opt[0], Game.rng.randi() % opt[2].size())
	Game.look_changed.emit()


func _on_armor_toggled(on: bool) -> void:
	Game.state.appearance["show_armor"] = on
	Game.look_changed.emit()


func _next_pose() -> void:
	_pose = (_pose + 1) % POSES.size()
	_pose_button.text = "Pose: " + POSES[_pose].capitalize()
	if POSES[_pose] == "attack":
		_hero.swing(Combat.SWING_WINDUP)
	else:
		_hero.play(POSES[_pose], true)
	_pose_timer = 0.0


func _process(delta: float) -> void:
	# Keep swinging in attack pose, one blow of his combo after another, so the weapon can be admired.
	if POSES[_pose] == "attack" and is_visible_in_tree():
		_pose_timer += delta
		if _pose_timer > 1.0:
			_pose_timer = 0.0
			_hero.swing(Combat.SWING_WINDUP)


func refresh() -> void:
	var s := Game.state
	var look: Dictionary = s.appearance
	for opt in HeroLook.options():
		_value_labels[opt[0]].text = str(opt[2][HeroLook.picked(look, opt[0])])
	var worn := str(look.get("worn", ""))
	_value_labels["worn"].text = HeroLook.worn_name(worn if worn in HeroLook.worn_choices(s.items) else "")
	var own_coat := HeroLook.worn_grade(look, _grade(s.equipped["armor"])) < 0
	_rows["coat"].visible = own_coat
	_armor_toggle.visible = own_coat
	_armor_toggle.set_pressed_no_signal(look.get("show_armor", true))
	var outfit := Outfits.find(str(look.get("outfit", "")))
	var have := Outfits.unlocked(Game.journal).size()
	_outfit_label.text = outfit["name"] if not outfit.is_empty() else "None (%d/%d)" % [have, Outfits.LIST.size()]
	var next := Outfits.next_locked(Game.journal)
	if next.is_empty():
		_outfit_next.text = "Every outfit earned. Legendary."
	else:
		_outfit_next.text = "Next: %s, %s (%d/%d)" % [next["name"], Outfits.requirement(next),
			mini(Outfits.progress(Game.journal, next), next["goal"]), next["goal"]]
	_hero.apply_look(look, s.equipped["weapon"], _grade(s.equipped["armor"]))
	_hero.position.x = -(PREVIEW_CARRIED if _hero.is_heavy() else PREVIEW_LEFT) * PREVIEW_SCALE
	_hero.play(POSES[_pose], false)


static func _grade(rank: int) -> int:
	return -1 if rank < 0 else Balance.grade_of(rank)

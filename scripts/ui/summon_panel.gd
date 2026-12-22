class_name SummonPanel
extends VBoxContainer
## "Summon" tab: three gear banners (Weapons, Armor, Accessories) paid with
## Stars, and a Skills banner paid with Scrolls. Pulling raises a banner's
## summon level, which improves the odds.

const RARE_GRADE := 4 ## Ashen: pulls this good or better ring a bell.
const AMOUNTS := [1, 10, 30]
const BANNER_ICONS := {"weapon": "gear/weapon_3", "armor": "gear/armor_3", "accessory": "gear/ring_3",
	"skill": "skills/moon_flurry"}
const SKILL := "skill"

var _rows := {}
var _results: ReflowGrid
var _results_title: Label
var _odds: Label


func _ready() -> void:
	name = "Summon"
	add_theme_constant_override("separation", 14)
	add_child(PageHeader.new("Summon"))
	var banners := ReflowGrid.new(600.0) # two columns on a wide screen
	banners.add_theme_constant_override("h_separation", 14)
	banners.add_theme_constant_override("v_separation", 12)
	add_child(banners)
	for banner in GearDB.BANNERS.keys() + [SKILL]:
		var b := _make_banner(banner)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		banners.add_child(b)

	var res_panel := PanelContainer.new()
	res_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	res_panel.add_theme_stylebox_override("panel", UITheme.row(12, Color.WHITE, 0.02))
	add_child(res_panel)
	var res_box := VBoxContainer.new()
	res_panel.add_child(res_box)
	_results_title = UITheme.label("", 20, UITheme.DIM)
	_results_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	res_box.add_child(_results_title)
	res_box.add_theme_constant_override("separation", 10)
	# No scroll of its own: the tiles take the room they need and the page scrolls to them.
	_results = ReflowGrid.new(52.0, 20)
	_results.add_theme_constant_override("h_separation", 4)
	_results.add_theme_constant_override("v_separation", 4)
	res_box.add_child(_results)
	_odds = UITheme.label("", 17, UITheme.DIM)
	_odds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	res_box.add_child(_odds)

	Game.changed.connect(refresh)
	refresh()


func _make_banner(banner: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.row(14))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	var icon := TextureRect.new()
	icon.texture = load("res://assets/sprites/icons/%s.png" % BANNER_ICONS[banner])
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 6)
	row.add_child(text)
	var title := UITheme.label("", 24)
	text.add_child(title)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 26)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.CYAN))
	text.add_child(bar)
	var pulls := UITheme.outlined_label("", 22) # "70/100", on the bar
	pulls.add_theme_constant_override("outline_size", 6)
	pulls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pulls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pulls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.add_child(pulls)
	var sub := UITheme.label("", 22, UITheme.DIM)
	sub.clip_text = true
	text.add_child(sub)

	var buttons: Array[Button] = []
	for a in AMOUNTS:
		var b: Button
		if banner == SKILL:
			b = UITheme.button("x%d\n%d" % [a, a * SkillBook.SUMMON_COST], 19)
			b.icon = load("res://assets/sprites/icons/scroll.png")
			b.add_theme_constant_override("icon_max_width", 22)
			b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		else:
			b = UITheme.button("x%d\n★%d" % [a, a * Balance.SUMMON_COST], 19)
		b.custom_minimum_size = Vector2(84, 76)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if a == AMOUNTS[-1]:
			UITheme.accent(b) # the big pull
		b.pressed.connect(_summon.bind(banner, a))
		b.mouse_entered.connect(_show_odds.bind(banner))
		row.add_child(b)
		buttons.append(b)
	_rows[banner] = {"title": title, "bar": bar, "pulls": pulls, "sub": sub, "buttons": buttons}
	return panel


func _summon(banner: String, count: int) -> void:
	if banner == SKILL:
		var skills := SkillBook.summon(Game.state, count, Game.rng)
		if skills.is_empty():
			return
		Game.stats_changed()
		_play_summon(skills)
		_show_results(banner, skills)
		return
	var results := Armory.summon(Game.state, banner, count, Game.rng)
	if results.is_empty():
		return
	Game.gear_changed()
	_play_summon(results)
	_show_results(banner, results)


## A whoosh, or a bell when the pull holds something Ashen or better.
func _play_summon(results: Array) -> void:
	var best := 0
	for r in results:
		best = maxi(best, _result_grade(r))
	Sound.play("summon_rare" if best >= RARE_GRADE else "summon")


## Grade the banner guarantees within PITY_PULLS pulls (skills stop at Abyssal).
static func _pity_name(banner: String, lvl: int) -> String:
	var g := Balance.pity_grade(lvl)
	if banner == SKILL:
		g = mini(g, SkillDB.MAX_GRADE)
	return Balance.GRADES[g]


static func _banner_name(banner: String) -> String:
	return "Skills" if banner == SKILL else GearDB.BANNER_NAMES[banner]


## Grade of one summon result, gear or skill.
static func _result_grade(r: Dictionary) -> int:
	return SkillDB.info(r["id"])["grade"] if r.has("id") else Balance.grade_of(r["rank"])


func _show_results(banner: String, results: Array) -> void:
	for c in _results.get_children():
		c.queue_free()
	var best := 0
	var best_index := 0
	for i in results.size():
		var r: Dictionary = results[i]
		var score: int = _result_grade(r) if r.has("id") else r["rank"]
		if score > best:
			best = score
			best_index = i
		var tile := _result_tile(r)
		_results.add_child(tile)
		# Quick staggered reveal, brighter grades pop a little bigger.
		tile.modulate.a = 0.0
		tile.pivot_offset = Vector2(26, 26)
		var t := tile.create_tween()
		t.tween_interval(0.04 * i)
		t.tween_property(tile, "modulate:a", 1.0, 0.12)
		if _result_grade(r) >= 3:
			t.tween_property(tile, "scale", Vector2(1.25, 1.25), 0.1)
			t.tween_property(tile, "scale", Vector2.ONE, 0.1)
	var top: Dictionary = results[best_index]
	if banner == SKILL:
		_results_title.text = "Skills ×%d — best: %s" % [results.size(), SkillDB.info(top["id"])["name"]]
		_results_title.add_theme_color_override("font_color", SkillDB.grade_color(top["id"]))
	else:
		_results_title.text = "%s ×%d — best: %s" % [_banner_name(banner), results.size(), GearDB.full_name(top["slot"], top["rank"])]
		_results_title.add_theme_color_override("font_color", GearDB.grade_color(top["rank"]))
	_show_odds(banner)
	_scroll_to_results()


## Brings the pulled tiles into view when the banners fill the page.
func _scroll_to_results() -> void:
	for _i in 2: # the grid, then the page around it, lay out first
		await get_tree().process_frame
	var at: Node = get_parent()
	while at != null and not at is ScrollContainer:
		at = at.get_parent()
	if at != null:
		at.ensure_control_visible(_results)


func _result_tile(r: Dictionary) -> Control:
	var is_skill := r.has("id")
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2(52, 52)
	var c := SkillDB.grade_color(r["id"]) if is_skill else GearDB.grade_color(r["rank"])
	tile.add_theme_stylebox_override("panel", UITheme.box(c.darkened(0.75), c, 2, 4, 0))
	var icon := TextureRect.new()
	if is_skill:
		icon.texture = load("res://assets/sprites/icons/skills/%s.png" % r["id"])
	else:
		icon.texture = load("res://assets/sprites/icons/gear/%s_%d.png" % [r["slot"], Balance.grade_of(r["rank"])])
	icon.position = Vector2(4, 4)
	icon.size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tile.add_child(icon)
	if not is_skill:
		var tier := UITheme.outlined_label(str(Balance.tier_of(r["rank"]) + 1), 13, UITheme.GOLD)
		tier.position = Vector2(3, -2)
		tile.add_child(tier)
	if r["new"]:
		var n := UITheme.outlined_label("NEW", 12, UITheme.GOOD)
		n.position = Vector2(18, 34)
		tile.add_child(n)
	return tile


func _show_odds(banner: String) -> void:
	var lvl := Balance.summon_level(Game.state.summons[banner]["pulls"])
	var odds := Balance.grade_odds(lvl)
	var parts := []
	for g in odds.size():
		if odds[g] < 0.005: # would read 0.00%
			continue
		parts.append("%s %s%%" % [Balance.GRADES[g], _odds_text(odds[g])])
	_odds.text = "%s Lv %d odds: %s" % [_banner_name(banner), lvl, ", ".join(parts)]


static func _odds_text(v: float) -> String:
	if v >= 10.0:
		return "%d" % roundi(v)
	if v >= 1.0:
		return "%.1f" % v
	return "%.2f" % v


func refresh() -> void:
	var s := Game.state
	for banner in _rows:
		var r: Dictionary = _rows[banner]
		var info: Dictionary = s.summons[banner]
		var pulls: int = info["pulls"]
		var lvl := Balance.summon_level(pulls)
		r["title"].text = "%s  Lv %d" % [_banner_name(banner), lvl]
		var bar: ProgressBar = r["bar"]
		if lvl >= Balance.SUMMON_LEVEL_PULLS.size():
			bar.max_value = 1
			bar.value = 1
			r["pulls"].text = "MAX"
		else:
			var lo: int = Balance.SUMMON_LEVEL_PULLS[lvl - 1]
			var hi: int = Balance.SUMMON_LEVEL_PULLS[lvl]
			bar.max_value = hi - lo
			bar.value = pulls - lo
			r["pulls"].text = "%d/%d" % [pulls - lo, hi - lo]
		r["sub"].text = "%s+ in %d" % [_pity_name(banner, lvl), Balance.PITY_PULLS - info["pity"]]
		var buttons: Array = r["buttons"]
		for i in AMOUNTS.size():
			if banner == SKILL:
				buttons[i].disabled = s.currencies["scrolls"] < AMOUNTS[i] * SkillBook.SUMMON_COST
			else:
				buttons[i].disabled = s.currencies["stars"] < AMOUNTS[i] * Balance.SUMMON_COST
	if _results.get_child_count() == 0:
		_results_title.text = "Stars summon gear, Scrolls summon skills. Tasks pay both."
		_show_odds("weapon")

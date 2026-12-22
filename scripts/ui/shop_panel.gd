class_name ShopPanel
extends VBoxContainer
## The Shop, entered from the camp (CampScreen): Vesper at the top (Shopkeeper), her wares below, all four sections at once:
## three gear banners (Weapons, Armor, Accessories) paid with Stars and a Skills banner paid with
## Scrolls. Pulling raises a banner's summon level, which improves the odds. A pull's results take
## the wares' place until they're put away. A phone lists the banners in rows, a wide screen in cards.

signal left ## Back to the camp.

const RARE_GRADE := Vesper.RARE_GRADE ## Ashen: pulls this good or better ring a bell, glow, and make Vesper smile.
const AMOUNTS := [1, 10, 30]
const SKILL_ICON := preload("res://assets/sprites/icons/skills/moon_flurry.png") ## Gear banners show the player's best item.
const ROW_PULL := Vector2(88, 72) ## A pull button in a phone's row: the count over its price.
const BOTTOM := 12.0 ## The page's margin under the wares (main.gd).
## Result tiles by how many were pulled: [up to this many, tile size, tiles a row].
const TILES := [[1, 112.0, 1], [10, 84.0, 5], [30, 50.0, 10]]

var keeper: Shopkeeper
var _result_row: HBoxContainer ## Done and Again, on the counter beside Vesper while results are out.
var _grid: ReflowGrid
var _cards := {}
var _results: PanelContainer
var _results_title: Label
var _tiles: GridContainer
var _again: Button
var _last_pull := ["weapon", 1] ## [banner, count] of the results shown.
var _today := ""
var _rng := RandomNumberGenerator.new() ## Vesper's choice of words, apart from Game.rng's pulls.


func _ready() -> void:
	name = "Shop"
	_rng.randomize()
	add_theme_constant_override("separation", 14)
	var header := PageHeader.new("Shop")
	header.add_back("< Camp", left.emit)
	add_child(header)
	keeper = Shopkeeper.new()
	keeper.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			keeper.speak(Vesper.tap(Game.state, Game.journal, Vesper.now(), _rng)))
	keeper.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(keeper)

	_result_row = HBoxContainer.new()
	_result_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_row.add_theme_constant_override("separation", 8)
	keeper.counter.add_child(_result_row)
	_grid = ReflowGrid.new(600.0)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 12)
	_grid.columns_changed.connect(func(_n): _show_wares())
	add_child(_grid)
	for banner in Shop.BANNERS:
		_grid.add_child(_make_card(banner))
	_build_results()

	Game.changed.connect(refresh)
	visibility_changed.connect(func():
		if is_visible_in_tree():
			_greet())
	var timer := Timer.new() # the free pull comes back at midnight
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(func():
		if _today != DayKey.today():
			refresh())
	add_child(timer)
	refresh()
	_show_wares()
	var page := _page()
	if page:
		page.resized.connect(_fit_keeper)
	_greet.call_deferred() # every page is visible for a moment while the game starts


## A banner's pull for Vesper's guide: ten if they can be paid for, else one.
func guide_target(banner: String) -> Control:
	var ten: bool = not Shop.free_ready(Game.state, DayKey.today()) and Shop.missing(Game.state, banner, 10) == 0
	return _cards[banner]["buttons"][10 if ten else 1]


static func banner_name(banner: String) -> String:
	return "Skills" if banner == Shop.SKILL else GearDB.BANNER_NAMES[banner]


## The best item the player has unlocked from a gear banner; a new player sees the plainest.
static func _banner_icon(banner: String) -> Texture2D:
	if banner == Shop.SKILL:
		return SKILL_ICON
	var best := Armory.best_unlocked(Game.state, banner)
	return GearDB.icon(best[0], best[1])


## A banner's card. On a phone it's one row, with the pulls at the right end (_lay_out moves them).
func _make_card(banner: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var top := HBoxContainer.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	var about := MarginContainer.new() # the info, with a see-through button over it that opens the odds
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(about)
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	about.add_child(info)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(64, 64)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	info.add_child(icon)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 2)
	info.add_child(text)
	var head := HBoxContainer.new()
	text.add_child(head)
	var title := UITheme.label("", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if Shop.currency(banner) != "stars": # Stars are always in the top bar
		head.add_child(CurrencyChip.new(Shop.currency(banner)))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.CYAN))
	text.add_child(bar)
	var foot := HBoxContainer.new()
	text.add_child(foot)
	var sub := UITheme.label("", 22, UITheme.DIM)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sub)
	var hint := UITheme.label("?", 22, UITheme.CYAN)
	foot.add_child(hint)

	var tap := Button.new()
	tap.name = "OddsTap"
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.tooltip_text = "%s odds" % banner_name(banner)
	tap.pressed.connect(_show_odds.bind(banner))
	about.add_child(tap)
	var odds := UITheme.button("Odds", 22)
	odds.theme_type_variation = "QuietButton"
	odds.custom_minimum_size = Vector2(90, 76)
	odds.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	odds.pressed.connect(_show_odds.bind(banner))
	top.add_child(odds)

	var pulls := HBoxContainer.new()
	pulls.add_theme_constant_override("separation", 8)
	box.add_child(pulls)
	var buttons := {}
	for count in AMOUNTS:
		var b := _pull_button(banner, count)
		b.pressed.connect(_buy.bind(banner, count))
		pulls.add_child(b)
		buttons[count] = b
	_cards[banner] = {"panel": panel, "box": box, "top": top, "icon": icon, "title": title, "bar": bar, "sub": sub,
		"hint": hint, "tap": tap, "odds": odds, "pulls": pulls, "buttons": buttons}
	return panel


## Lays a card out as a phone's row or, on a wide screen, with an Odds button and its pulls below.
func _lay_out(card: Dictionary, wide: bool) -> void:
	card["panel"].add_theme_stylebox_override("panel", UITheme.row(14 if wide else 6))
	card["panel"].size_flags_vertical = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	card["odds"].visible = wide
	card["hint"].visible = not wide
	card["tap"].visible = not wide
	var home: Control = card["box"] if wide else card["top"]
	if card["pulls"].get_parent() != home:
		card["pulls"].reparent(home, false)
	for b: Button in card["buttons"].values():
		b.custom_minimum_size = Vector2(0, 76) if wide else ROW_PULL
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
		b.size_flags_vertical = Control.SIZE_FILL if wide else Control.SIZE_SHRINK_CENTER
		b.get_child(0).vertical = not wide


## A pull's button: how many, then the price with its icon.
func _pull_button(banner: String, count: int) -> Button:
	var b := UITheme.button("", 26)
	b.name = "x%d" % count
	b.custom_minimum_size = Vector2(0, 76)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := BoxContainer.new() # upright in a phone's row
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var label := UITheme.outlined_label("", 26)
	label.name = "Count"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size", 4)
	row.add_child(label)
	var pay := HBoxContainer.new()
	pay.name = "Pay"
	pay.alignment = BoxContainer.ALIGNMENT_CENTER
	pay.add_theme_constant_override("separation", 0)
	pay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pay)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(32, 32)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pay.add_child(icon)
	var price := UITheme.outlined_label("", 26, UITheme.GOLD)
	price.name = "Price"
	price.add_theme_constant_override("outline_size", 4)
	pay.add_child(price)
	_price(b, banner, count)
	return b


## Writes a pull button's price. A pull that can't be paid for is greyed, but still takes a tap, so
## Vesper can say what's missing. The big pull turns crimson once it can be paid for.
func _price(b: Button, banner: String, count: int, prefix := "") -> void:
	var free: bool = count == 1 and Shop.free_ready(Game.state, _today)
	var row: BoxContainer = b.get_child(0)
	if row.vertical:
		row.get_node("Count").text = "Free" if free else "x%d" % count
	else:
		row.get_node("Count").text = "Free pull" if free else "%sx%d  " % [prefix, count]
	row.get_node("Count").add_theme_color_override("font_color", UITheme.GOOD if free else UITheme.TEXT)
	row.get_node("Pay").visible = not free
	row.get_node("Pay/Icon").texture = CurrencyChip.icon_of(Shop.currency(banner))
	row.get_node("Pay/Price").text = str(Shop.cost(banner, count))
	var can := free or Shop.missing(Game.state, banner, count) == 0
	b.modulate = Color.WHITE if can else Color(0.55, 0.55, 0.55)
	if b != _again:
		b.theme_type_variation = "AccentButton" if can and count == AMOUNTS[-1] else ""


func _build_results() -> void:
	_results = PanelContainer.new()
	_results.name = "Results"
	_results.visible = false
	_results.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_results.add_theme_stylebox_override("panel", UITheme.row(12, Color.WHITE, 0.02))
	add_child(_results)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_results.add_child(box)
	_results_title = UITheme.label("", 24)
	_results_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_results_title)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(center)
	_tiles = GridContainer.new()
	_tiles.add_theme_constant_override("h_separation", 6)
	_tiles.add_theme_constant_override("v_separation", 6)
	center.add_child(_tiles)
	var done := UITheme.button("Done", 24)
	done.custom_minimum_size = Vector2(110, 0)
	done.pressed.connect(close_results)
	_result_row.add_child(done)
	_again = _pull_button("weapon", 1)
	_again.name = "Again"
	UITheme.accent(_again)
	_again.pressed.connect(func(): _buy(_last_pull[0], _last_pull[1]))
	_result_row.add_child(_again)


func close_results() -> void:
	_results.visible = false
	_show_wares()


## Lays out the wares for the screen's width, or hides them while a pull's results are out.
func _show_wares() -> void:
	var wide := _grid.columns > 1
	var out := _results.visible if _results else false
	_result_row.visible = out
	_grid.visible = not out
	_grid.size_flags_vertical = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("v_separation", 12 if wide else 6)
	for banner in _cards:
		_lay_out(_cards[banner], wide)
	refresh()
	_fit_keeper()


## The scroller main.gd puts the page in, whose height is what the page may take without scrolling.
func _page() -> ScrollContainer:
	var n := get_parent()
	while n and not n is ScrollContainer:
		n = n.get_parent()
	return n


## Gives Vesper what the wares leave: her full height on most screens, less on a short one.
func _fit_keeper() -> void:
	var page := _page()
	if page == null or _results.visible: # Done and Again need the whole counter
		keeper.fit_height(Shopkeeper.HEIGHT)
		return
	var others := get_combined_minimum_size().y - keeper.custom_minimum_size.y
	keeper.fit_height(page.size.y - BOTTOM - others)


## Vesper's words as the player walks in. Not while the page is hidden, or her news would go unheard.
func _greet() -> void:
	if is_visible_in_tree():
		keeper.speak(Vesper.greet(Game.state, Game.journal, Vesper.now(), _rng))


## Pulls from a banner: the free one first, while it lasts.
func _buy(banner: String, count: int) -> void:
	var today := DayKey.today()
	var results: Array
	var level := Balance.summon_level(Game.state.summons[banner]["pulls"])
	var free := count == 1 and Shop.free_ready(Game.state, today)
	if free:
		results = Shop.pull_free(Game.state, banner, today, Game.rng)
		Game.save_game() # so closing the game can't hand it out twice
	else:
		var short := Shop.missing(Game.state, banner, count)
		if short > 0:
			keeper.speak(Vesper.missing(Game.state, Shop.currency(banner), short, _rng))
			return
		results = Shop.pull(Game.state, banner, count, Game.rng)
	_last_pull = [banner, count]
	if banner == Shop.SKILL:
		Game.stats_changed()
	else:
		Game.gear_changed()
	_show_results(banner, results)
	keeper.speak(Vesper.pulled(Game.state, banner, results, free, level, _rng))


func _show_results(banner: String, results: Array) -> void:
	for c in _tiles.get_children():
		_tiles.remove_child(c)
		c.queue_free()
	var layout: Array = TILES[-1]
	for t in TILES:
		if results.size() <= t[0]:
			layout = t
			break
	_tiles.columns = layout[2]
	var top: Dictionary = results[0]
	for i in results.size():
		var r: Dictionary = results[i]
		if _score(r) > _score(top):
			top = r
		var tile := _result_tile(r, layout[1])
		_tiles.add_child(tile)
		# Quick staggered reveal; brighter grades pop a little bigger.
		tile.modulate.a = 0.0
		var t := tile.create_tween()
		t.tween_interval(0.03 * i)
		t.tween_property(tile, "modulate:a", 1.0, 0.12)
		if Shop.result_grade(r) >= 3:
			t.tween_property(tile, "scale", Vector2(1.2, 1.2), 0.1)
			t.tween_property(tile, "scale", Vector2.ONE, 0.1)
	var best := Shop.result_grade(top)
	var is_skill := top.has("id")
	var best_name: String = SkillDB.info(top["id"])["name"] if is_skill else GearDB.full_name(top["slot"], top["rank"])
	_results_title.text = best_name if results.size() == 1 else "Best of %d: %s" % [results.size(), best_name]
	_results_title.add_theme_color_override("font_color", _color(top))
	_results.visible = true
	_price(_again, banner, results.size(), "Again ")
	_show_wares()
	Sound.play("summon_rare" if best >= RARE_GRADE else "summon")


## Orders results: by gear rank (grade and tier), or by skill grade.
static func _score(r: Dictionary) -> int:
	return Shop.result_grade(r) if r.has("id") else r["rank"]


static func _color(r: Dictionary) -> Color:
	return SkillDB.grade_color(r["id"]) if r.has("id") else GearDB.grade_color(r["rank"])


func _result_tile(r: Dictionary, side: float) -> Control:
	var is_skill := r.has("id")
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2(side, side)
	tile.pivot_offset = Vector2(side, side) / 2.0
	var c := _color(r)
	tile.add_theme_stylebox_override("panel", UITheme.box(c.darkened(0.75), c, 2, 4, 0))
	if Shop.result_grade(r) >= RARE_GRADE:
		tile.add_child(_glow(c))
	var icon := TextureRect.new()
	if is_skill:
		icon.texture = load("res://assets/sprites/icons/skills/%s.png" % r["id"])
	else:
		icon.texture = GearDB.icon(r["slot"], r["rank"])
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tile.add_child(icon)
	if not is_skill:
		var tier := UITheme.outlined_label(str(Balance.tier_of(r["rank"]) + 1), 22, UITheme.GOLD)
		tier.add_theme_constant_override("outline_size", 6)
		tier.position = Vector2(5, -3)
		tile.add_child(tier)
	if r["new"]:
		var n := UITheme.outlined_label("NEW", 22, UITheme.GOOD)
		n.add_theme_constant_override("outline_size", 6)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -26
		n.offset_bottom = 4
		tile.add_child(n)
	return tile


## A frame of light behind a rare tile, pulsing in its grade's color.
func _glow(c: Color) -> Control:
	var glow := Panel.new()
	glow.show_behind_parent = true
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.add_theme_stylebox_override("panel", UITheme.box(c.lightened(0.3), c.lightened(0.3), 0, 1, 0))
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -3)
	glow.ready.connect(func():
		var t := glow.create_tween().set_loops()
		t.tween_property(glow, "modulate:a", 0.25, 0.6)
		t.tween_property(glow, "modulate:a", 1.0, 0.6))
	return glow


## The odds of each grade at the banner's level, beside the next level's.
func _show_odds(banner: String) -> void:
	var lvl := Balance.summon_level(Game.state.summons[banner]["pulls"])
	var levels := [lvl] if lvl >= Balance.SUMMON_LEVEL_PULLS.size() else [lvl, lvl + 1]
	var d := AcceptDialog.new()
	d.ok_button_text = "Close"
	var box := UITheme.frame_dialog(d, "%s odds" % banner_name(banner))
	var table := GridContainer.new()
	table.columns = levels.size() + 1
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	table.add_theme_constant_override("h_separation", 40)
	table.add_theme_constant_override("v_separation", 6)
	box.add_child(table)
	table.add_child(UITheme.label("Summon level", 22, UITheme.DIM))
	for l in levels:
		table.add_child(_cell("Lv %d" % l, UITheme.CYAN))
	for g in Shop.odds(banner, lvl).size():
		table.add_child(UITheme.label(Balance.GRADES[g], 24, GearDB.grade_color(g * Balance.TIERS_PER_GRADE)))
		for l in levels:
			var v: float = Shop.odds(banner, l)[g]
			table.add_child(_cell(_odds_text(v) + "%" if v > 0.0 else "–", UITheme.TEXT if v > 0.0 else UITheme.DIM))
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


static func _cell(text: String, color: Color) -> Label:
	var l := UITheme.label(text, 24, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


static func _odds_text(v: float) -> String:
	if v >= 10.0:
		return "%d" % roundi(v)
	if v >= 1.0:
		return "%.1f" % v
	return "%.2f" % v


func refresh() -> void:
	var s := Game.state
	_today = DayKey.today()
	for banner in _cards:
		var card: Dictionary = _cards[banner]
		var info: Dictionary = s.summons[banner]
		var pulls: int = info["pulls"]
		var lvl := Balance.summon_level(pulls)
		card["icon"].texture = _banner_icon(banner)
		card["title"].text = "%s  ·  Lv %d" % [banner_name(banner), lvl]
		var bar: ProgressBar = card["bar"]
		var pity := "%s+ in %d" % [Balance.GRADES[Shop.pity_grade(banner, lvl)], Balance.PITY_PULLS - info["pity"]]
		if lvl >= Balance.SUMMON_LEVEL_PULLS.size():
			bar.max_value = 1
			bar.value = 1
			card["sub"].text = "Max level  ·  " + pity if _grid.columns > 1 else pity
		else:
			var lo: int = Balance.SUMMON_LEVEL_PULLS[lvl - 1]
			var hi: int = Balance.SUMMON_LEVEL_PULLS[lvl]
			bar.max_value = hi - lo
			bar.value = pulls - lo
			card["sub"].text = "%d/%d to Lv %d  ·  %s" % [pulls - lo, hi - lo, lvl + 1, pity] if _grid.columns > 1 else pity
		for count in card["buttons"]:
			_price(card["buttons"][count], banner, count)
	if _results.visible:
		_price(_again, _last_pull[0], _last_pull[1], "Again ")

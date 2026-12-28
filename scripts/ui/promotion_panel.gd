class_name PromotionPanel
extends VBoxContainer
## Self › Promotion: the next rank and what it gives, the monster of its Trial, what it takes, then
## the ranks still to come and those earned. The button that starts the Trial stays under the list.

var _card: PanelContainer
var _crest: TextureRect
var _rank_label: Label
var _next_crest: TextureRect
var _next_label: Label
var _climb: Array[Control] = [] ## The parts about a next rank, gone at the last one.
var _picture: TrialPicture
var _gain: Label
var _unlock: Label
var _stage: Dictionary
var _level: Label
var _advice: Label
var _advised_for := 0 ## What the advice was last worked out for.
var _trial_button: Button
var _ladder: VBoxContainer
var _ladder_rows: Array[Dictionary] = []
var _to_come: Label
var _earned: Label
var _laid_for := -1 ## The rank the ladder is in order for.
var _winnable := false ## The advice is to start the Trial. The page doesn't say how a fight would go, so it's left out.
var _requested := false ## Trial asked for; its monster shows up with the next spawn.


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 18)
	scroll.add_child(page)
	page.add_child(_build_card())
	_ladder = VBoxContainer.new()
	_ladder.add_theme_constant_override("separation", 8)
	page.add_child(_ladder)
	_to_come = UITheme.title("Still to come", 26)
	_ladder.add_child(_to_come)
	_earned = UITheme.title("Earned", 26)
	_ladder.add_child(_earned)
	for r in Promotion.RANKS.size():
		_ladder.add_child(_ladder_row(r))

	_trial_button = UITheme.accent(UITheme.button("Begin Trial", 24))
	_trial_button.icon = UITheme.nav_icon("trial", 2)
	# Wide enough for "Trial underway" so the button keeps its size between states.
	_trial_button.custom_minimum_size = Vector2(280, 64)
	_trial_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_trial_button.focus_mode = Control.FOCUS_NONE
	_trial_button.pressed.connect(_begin_trial)
	add_child(_trial_button)

	Game.changed.connect(refresh)
	Game.combat_events.connect(_on_events)
	refresh()


func _build_card() -> Control:
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UITheme.row(16, UITheme.GOLD, 0.07))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_card.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	_crest = _crest_rect()
	top.add_child(_crest)
	_rank_label = UITheme.label("", 26, UITheme.DIM)
	top.add_child(_rank_label)
	var arrow := UITheme.label("→", 28, UITheme.DIM)
	arrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(arrow)
	_next_crest = _crest_rect()
	top.add_child(_next_crest)
	_next_label = UITheme.title("", 28)
	top.add_child(_next_label)

	_picture = TrialPicture.new()
	box.add_child(_picture)

	var gains := HBoxContainer.new()
	gains.add_theme_constant_override("separation", 14)
	box.add_child(gains)
	_gain = UITheme.label("", 24, UITheme.GOOD)
	_gain.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gains.add_child(_gain)
	_unlock = UITheme.label("", 24, UITheme.CYAN)
	gains.add_child(_unlock)

	_stage = _need(box)
	_level = UITheme.label("", 24)
	box.add_child(_level)
	_advice = _wrapped(UITheme.GOLD)
	box.add_child(_advice)
	_climb = [arrow, _next_crest, _next_label, _picture, _unlock, _stage["row"], _level, _advice]
	return _card


## A line of what the Trial takes: the need at the left, where he stands at the right, with a check once it's met.
func _need(box: Control) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var what := UITheme.label("", 24)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(what)
	var now := UITheme.label("", 24, UITheme.DIM)
	row.add_child(now)
	var check := UpgradeRow.pixel_picture(UITheme.nav_icon("check", 2), 32)
	row.add_child(check)
	return {"row": row, "what": what, "now": now, "check": check}


func _wrapped(color: Color) -> Label:
	var l := UITheme.label("", 22, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A crest at 2x its 32 px art.
static func _crest_rect() -> TextureRect:
	var t := UpgradeRow.pixel_picture(null, 64)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


func _ladder_row(r: int) -> Control:
	var panel := PanelContainer.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var crest := _crest_rect()
	crest.texture = Promotion.crest(r)
	row.add_child(crest)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)
	var name_label := UITheme.label(Promotion.name_of(r), 24)
	text.add_child(name_label)
	var gives := "Where every knight starts"
	if r > 0:
		gives = "×%s ATK and HP" % _mult_text(Promotion.rank_multiplier(r))
		if Promotion.RANKS[r][2] != "":
			gives += " · " + Promotion.RANKS[r][2]
	text.add_child(UITheme.label(gives, 22, UITheme.DIM))
	var stage := UITheme.label("Stage %s" % Balance.stage_name(Promotion.required_stage(r)), 22, UITheme.DIM)
	row.add_child(stage)
	var check := UpgradeRow.pixel_picture(UITheme.nav_icon("check", 2), 32)
	row.add_child(check)
	_ladder_rows.append({"panel": panel, "name": name_label, "crest": crest, "stage": stage, "check": check})
	return panel


static func _mult_text(m: float) -> String:
	return ("%.1f" % m) if m < 100.0 else Stats.short(m)


func guide_target(_what: String) -> Control:
	return _trial_button


## The menu closes, so the whole monster is in sight: the late ones don't fit over an open one.
func _begin_trial() -> void:
	Game.combat.request_trial()
	_requested = true
	refresh()
	get_tree().call_group("menu_host", "go_home")


func _on_events(events: Array) -> void:
	for e in events:
		if e["type"] in ["trial_spawned", "promoted", "trial_failed"]:
			_requested = false
			refresh()
			return


func refresh() -> void:
	if _rank_label == null:
		return
	var s := Game.state
	var c := Game.combat
	_crest.texture = Promotion.crest(s.rank)
	_rank_label.text = Promotion.name_of(s.rank)
	var climbing := not Promotion.is_max(s.rank)
	for part in _climb:
		part.visible = climbing
	_trial_button.visible = climbing
	if climbing:
		_refresh_next(s)
		if c.trial_active:
			_trial_button.text = "Trial underway"
		elif _requested:
			_trial_button.text = "Starting…"
		else:
			_trial_button.text = "Begin Trial"
		_trial_button.disabled = c.trial_active or _requested or c.boss_active or not Promotion.can_attempt(s)
	else:
		_gain.text = "The ladder ends here: ×%s ATK and HP, for good." % _mult_text(Promotion.multiplier(s.rank))
	if _laid_for != s.rank:
		_lay_ladder(s.rank)


func _refresh_next(s: PlayerState) -> void:
	var next := s.rank + 1
	var need := Promotion.required_stage(next)
	var reached := s.best_stage >= need
	_next_crest.texture = Promotion.crest(next)
	_next_label.text = Promotion.name_of(next)
	_picture.show_trial(next, reached)
	_gain.text = "×%s → %s ATK and HP" % [_mult_text(Promotion.multiplier(s.rank)), _mult_text(Promotion.multiplier(next))]
	_unlock.text = Promotion.RANKS[next][2]
	_stage["what"].text = "Reach stage %s" % Balance.stage_name(need)
	_stage["now"].text = "Best so far %s" % Balance.stage_name(s.best_stage)
	_stage["now"].visible = not reached
	_stage["check"].visible = reached
	# A hint, not a gate: the level a typical player has when winning this rank.
	_level.text = "Hero level %d advised" % Promotion.recommended_level(next)
	_refresh_advice()


## The ranks past the next one in order, then the earned ones from the latest down. The next one is the card.
func _lay_ladder(rank: int) -> void:
	_laid_for = rank
	var last := _ladder_rows.size() - 1
	var order: Array = range(rank + 2, last + 1)
	_to_come.visible = not order.is_empty()
	_ladder.move_child(_to_come, 0)
	var at := 1
	for r: int in order:
		_ladder.move_child(_ladder_rows[r]["panel"], at)
		at += 1
	_ladder.move_child(_earned, at)
	for r: int in range(rank, -1, -1):
		at += 1
		_ladder.move_child(_ladder_rows[r]["panel"], at)
	for r in _ladder_rows.size():
		var row: Dictionary = _ladder_rows[r]
		var got := r <= rank
		row["panel"].visible = r != rank + 1
		row["panel"].add_theme_stylebox_override("panel", UITheme.row(10, UITheme.GOOD, 0.06) if got else UITheme.row(10))
		row["crest"].modulate = Color.WHITE if got else Color(0.5, 0.5, 0.55)
		row["name"].add_theme_color_override("font_color", UITheme.TEXT if got else UITheme.DIM)
		row["stage"].visible = not got
		row["check"].visible = got


## The advice, worked out only while the page is open and something they depend on has changed: every kill
## refreshes the page.
func _refresh_advice() -> void:
	var s := Game.state
	var now := hash([s.rank, s.stage, s.best_stage, s.growth, s.training, s.items, s.equipped, s.skills, s.skill_slots,
		s.boss_slots, s.techniques, s.forms, s.boss_forms, s.attributes, s.settings.get("dev_slots", false)])
	if now != _advised_for and is_visible_in_tree():
		_advised_for = now
		var advice := Advice.next(s)
		_advice.text = advice["text"]
		_winnable = advice["kind"] == "trial"
	_advice.visible = _advice.text != "" and not _winnable


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()

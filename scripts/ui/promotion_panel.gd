class_name PromotionPanel
extends VBoxContainer
## Self › Promotion: your rank, what the next one needs and gives, a button
## to start the Trial duel, and the whole ladder below.

var _rank_label: Label
var _crest: TextureRect
var _mult_label: Label
var _next_title: Label
var _next_info: Label
var _estimate: Label
var _advice: Label
var _advised_for := 0 ## What the advice was last worked out for.
var _trial_button: Button
var _ladder: VBoxContainer
var _ladder_rows: Array[Dictionary] = []
var _requested := false ## Trial asked for; its monster shows up with the next spawn.


func _ready() -> void:
	add_theme_constant_override("separation", 14)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.row(16, UITheme.GOLD, 0.07))
	add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	_crest = _crest_rect()
	top.add_child(_crest)
	_rank_label = UITheme.label("", 32, UITheme.GOLD)
	_rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_rank_label)
	_mult_label = UITheme.label("", 22, UITheme.TEXT)
	top.add_child(_mult_label)
	_next_title = UITheme.label("", 23, UITheme.TEXT)
	box.add_child(_next_title)
	_next_info = UITheme.label("", 19, UITheme.DIM)
	_next_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_next_info)
	_advice = UITheme.label("", 19, UITheme.GOLD)
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_advice)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	box.add_child(bottom)
	_estimate = UITheme.label("", 18, UITheme.CYAN)
	_estimate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estimate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bottom.add_child(_estimate)
	_trial_button = UITheme.slim_accent("Begin Trial", "trial")
	# Wide enough for "Trial underway" so the button keeps its size between states.
	_trial_button.custom_minimum_size = Vector2(230, UITheme.SLIM_HEIGHT)
	_trial_button.size_flags_vertical = Control.SIZE_SHRINK_END
	_trial_button.pressed.connect(_begin_trial)
	bottom.add_child(_trial_button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_ladder = VBoxContainer.new()
	_ladder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ladder.add_theme_constant_override("separation", 3)
	scroll.add_child(_ladder)
	for r in range(1, Promotion.RANKS.size()):
		_ladder.add_child(_ladder_row(r))

	Game.changed.connect(refresh)
	Game.combat_events.connect(_on_events)
	refresh()


## A crest at 2x its 32 px art.
static func _crest_rect() -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(64, 64)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t


func _ladder_row(r: int) -> Control:
	var panel := PanelContainer.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var crest := _crest_rect()
	crest.texture = Promotion.crest(r)
	row.add_child(crest)
	var name_label := UITheme.label(Promotion.name_of(r), 21)
	name_label.custom_minimum_size = Vector2(188, 0)
	row.add_child(name_label)
	var stage := UITheme.label("Stage %s" % Balance.stage_name(Promotion.required_stage(r)), 18, UITheme.DIM)
	stage.custom_minimum_size = Vector2(120, 0)
	row.add_child(stage)
	var mult := UITheme.label("×%s" % _mult_text(Promotion.rank_multiplier(r)), 18, UITheme.GOLD)
	mult.custom_minimum_size = Vector2(62, 0)
	row.add_child(mult)
	var unlock := UITheme.label(Promotion.RANKS[r][2], 17, UITheme.CYAN)
	unlock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock.clip_text = true
	row.add_child(unlock)
	_ladder_rows.append({"panel": panel, "name": name_label, "crest": crest})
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
	_mult_label.text = "ATK & HP ×%s" % _mult_text(Promotion.multiplier(s.rank))
	if Promotion.is_max(s.rank):
		_next_title.text = "The ladder ends here."
		_next_info.text = "You are a Legend. Every rank's bonus is yours for good."
		_estimate.text = ""
		_trial_button.visible = false
		_advice.visible = false
	else:
		var next := s.rank + 1
		var need := Promotion.required_stage(next)
		var unlock: String = Promotion.RANKS[next][2]
		_next_title.text = "Next: %s (×%s ATK & HP%s)" % [
			Promotion.name_of(next), _mult_text(Promotion.rank_multiplier(next)),
			(", " + unlock) if unlock != "" else ""]
		var reached := s.best_stage >= need
		_next_info.text = "%s Reach stage %s (best so far: %s)\nThen beat %s within %d seconds. Lose, and you can try again any time." % [
			"✔" if reached else "✘", Balance.stage_name(need), Balance.stage_name(s.best_stage), Promotion.monster_name(next) + ("," if Promotion.monster_card(next)[1] != "" else ""), int(Promotion.TRIAL_TIME)]
		# A hint, not a gate: the level a typical player has when winning this rank.
		_next_info.text += "\nRecommended hero level: %d (yours: %d)" % [Promotion.recommended_level(next), s.hero_level]
		_refresh_advice(next, reached)
		_trial_button.visible = true
		if c.trial_active:
			_trial_button.text = "Trial underway"
		elif _requested:
			_trial_button.text = "Starting…"
		else:
			_trial_button.text = "Begin Trial"
		_trial_button.disabled = c.trial_active or _requested or c.boss_active or not Promotion.can_attempt(s)
	for i in _ladder_rows.size():
		var r := i + 1
		var row: Dictionary = _ladder_rows[i]
		# Earned ranks are tinted green, the next one gold.
		var style := UITheme.row(8)
		if r <= s.rank:
			style = UITheme.row(8, UITheme.GOOD, 0.08)
		elif r == s.rank + 1:
			style = UITheme.row(8, UITheme.GOLD, 0.16)
		row["panel"].add_theme_stylebox_override("panel", style)
		row["crest"].modulate = Color.WHITE if r <= s.rank + 1 else Color(0.5, 0.5, 0.55) # ranks still far off
		row["name"].text = ("✔ " if r <= s.rank else "") + Promotion.name_of(r)


## The forecast and the advice, worked out only while the page is open and something they depend on has changed: every kill
## refreshes the page.
func _refresh_advice(next: int, reached: bool) -> void:
	var s := Game.state
	var now := hash([s.rank, s.stage, s.best_stage, s.growth, s.training, s.items, s.equipped, s.skills, s.skill_slots,
		s.boss_slots, s.techniques, s.forms, s.boss_forms, s.attributes, s.settings.get("dev_slots", false)])
	if now == _advised_for or not is_visible_in_tree():
		return
	_advised_for = now
	_estimate.text = _estimate_text(next) if reached else ""
	_advice.text = Advice.next(s)["text"]


## Rough duel forecast from current stats, so the player knows if it's worth a try.
func _estimate_text(next: int) -> String:
	var f := Promotion.forecast(Game.state, next)
	var verdict: String = ["Not yet: get stronger", "A close fight", "Looks winnable"][f["verdict"]]
	var needs := _secs(f["win"])
	if _secs(f["slow"]) != needs:
		needs += " to " + _secs(f["slow"])
	return "%s. Winning takes %s, and you'd last %s." % [verdict, needs, _secs(f["last"])]


static func _secs(t: float) -> String:
	if t == INF:
		return "forever"
	if t < 1.0:
		return "under 1s"
	if t > 600.0:
		return "10+ min"
	return "%ds" % roundi(t)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()

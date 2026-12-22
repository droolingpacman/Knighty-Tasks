class_name Guide
extends Control
## The tutorial over the whole screen: Vesper asks for each of her favors as it comes up and gives a hint
## when its card is tapped (VesperSays), a pulsing gold outline shows what to tap next on the way there, and
## a claimed favor's rewards fly to where they're kept. It never blocks a tap or changes the page itself.
##
## The outline comes with each thing she says and goes once the goal moves forward. After the first few
## favors it also goes by itself, so a goal that takes days doesn't pulse for days.

const TEACHING := 3 ## Favors whose outline stays until there's progress.
const POINT_SECONDS := 20.0 ## How long it stays for the later ones.
const START_WAIT := 1.2 ## Seconds before her first words...
const CLAIM_WAIT := 2.4 ## ...and after a claim, so the toast goes first.
const SETTLE := 0.3 ## A page slides open before a target is scrolled into view.
const FLY := 0.7

var says := VesperSays.new()
var _main: Control ## main.gd: finds the way (guide_step).
var _battle: BattleView
var _top: TopBar
var _nav: NavBar
var _wait := START_WAIT
var _point := 0.0 ## Seconds the outline has left.
var _from := 0 ## The goal's progress when it began.
var _step := -1 ## The favor on show when last looked.
var _target: Control
var _route := "" ## Which target that is, to scroll it into view once.
var _settle := 0.0
var _pulse := 0.0
var _tapped := Vector2.ZERO ## Where the last tap landed.


func _init(main: Control, battle: BattleView, top: TopBar, nav: NavBar) -> void:
	name = "Guide"
	_main = main
	_battle = battle
	_top = top
	_nav = nav
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(says)
	battle.favor_card.hint_asked.connect(hint)
	Game.favor_claimed.connect(_on_claimed)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_tapped = make_input_local(event).position


## Vesper says where the current favor is done, and the outline shows the way.
func hint() -> void:
	var step := VesperFavors.current(Game.state)
	if step.is_empty() or VesperFavors.is_done(step, Game.state, Game.journal):
		return
	_say(VesperFavors.HINTS[VesperFavors.way(step, Game.state, Game.journal, DayKey.today())["hint"]])
	Game.state.vesper["favor"] = Game.state.errand # no need to ask for it after this
	_point_from_here(step)


## In the Shop she says it from behind her counter; anywhere else, over the battle.
func _say(text: String) -> void:
	var keeper: Shopkeeper = _main.shopkeeper()
	if keeper.is_visible_in_tree():
		says.stop()
		keeper.speak({"text": text, "happy": false})
	else:
		says.say(text)


func _point_from_here(step: Array) -> void:
	_point = POINT_SECONDS
	_from = VesperFavors.progress(step, Game.state, Game.journal)
	_route = ""


func _process(delta: float) -> void:
	_follow(delta)
	var room := _room_to_speak()
	if says.speaking() and _main.shopkeeper().is_visible_in_tree():
		says.stop() # she's right there
	says.visible = says.speaking() and room
	if says.visible:
		says.advance(delta)
		_place_bubble()
	_find_target(delta)
	_pulse += delta
	queue_redraw()


## Keeps up with the chain: asks for a new favor once, and stops pointing when there's progress.
func _follow(delta: float) -> void:
	var s := Game.state
	var step := VesperFavors.current(s)
	if s.errand != _step:
		_step = s.errand
		_point = 0.0
	if step.is_empty():
		return
	if VesperFavors.is_done(step, s, Game.journal):
		_point = 0.0 # its card glows
		return
	if s.vesper["favor"] != s.errand:
		if _room_to_speak():
			_wait -= delta
			if _wait <= 0.0:
				s.vesper["favor"] = s.errand
				_say(step[5])
				_point_from_here(step)
		return
	if _point > 0.0:
		if VesperFavors.progress(step, s, Game.journal) > _from:
			_point = 0.0
		elif s.errand >= TEACHING:
			_point -= delta


## Over a quiet stretch of road only: not with a pop-up open, the battle hidden or a boss's HP bar up.
func _room_to_speak() -> bool:
	return _battle.is_visible_in_tree() and not Game.combat.boss_active and not Game.combat.trial_active \
		and get_viewport().get_embedded_subwindows().is_empty()


func _place_bubble() -> void:
	var card := _battle.favor_card
	var top := card.get_global_rect().end.y if card.visible else _battle.global_position.y + BattleView.BUTTON_Y
	says.reset_size()
	says.position = Vector2(roundf((size.x - says.size.x) / 2.0), roundf(top + 8.0))


func _find_target(delta: float) -> void:
	_target = null
	if _point <= 0.0:
		return
	var way := VesperFavors.way(VesperFavors.current(Game.state), Game.state, Game.journal, DayKey.today())
	_target = _main.guide_step(way)
	var route := "%s/%s" % [way, _target.get_class() if _target else ""] + str(_nav.at_home())
	if route != _route:
		_route = route
		_settle = SETTLE
	elif _settle > 0.0 and _target:
		_settle -= delta
		if _settle <= 0.0:
			_scroll_to(_target)


static func _scroll_to(c: Control) -> void:
	var p := c.get_parent()
	while p:
		if p is ScrollContainer:
			p.ensure_control_visible(c)
		p = p.get_parent()


## The part of a control that shows, given the lists it scrolls in.
static func shown_rect(c: Control) -> Rect2:
	if not c.is_visible_in_tree():
		return Rect2()
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p:
		if p is ScrollContainer:
			r = r.intersection(p.get_global_rect())
		p = p.get_parent()
	return r


func _draw() -> void:
	if _target == null or not is_instance_valid(_target):
		return
	var r := shown_rect(_target)
	if r.size.y < _target.size.y * 0.5 or not r.has_area():
		return
	var beat := sin(_pulse * 5.0) * 0.5 + 0.5
	r = r.grow(3.0 + roundf(beat) * 3.0) # steps of one art pixel
	r = r.intersection(Rect2(Vector2.ZERO, size).grow(-3.0))
	draw_rect(r, UITheme.INK, false, 9.0)
	draw_rect(r, UITheme.GOLD.lerp(Color("fff0b8"), beat), false, 3.0)


func _on_claimed(reward: Dictionary) -> void:
	_wait = CLAIM_WAIT
	says.stop()
	if VesperFavors.is_finished(Game.state):
		_say(VesperFavors.LAST_WORDS)
	var from := _tapped # the tap that claimed it
	var bag: Control = _nav.find_child("Skills", true, false) # Scrolls are spent there
	var n := 0
	for flight in [["stars", _top.stars_chip()], ["scrolls", bag]]:
		if reward.get(flight[0], 0) > 0:
			for i in mini(reward[flight[0]], 3):
				_fly(CurrencyChip.icon_of(flight[0]), from, flight[1], n * 0.08)
				n += 1
	_fly(CurrencyChip.icon_of("exp"), from, _top.portrait, n * 0.08)


func _fly(icon: Texture2D, from: Vector2, to: Control, delay: float) -> void:
	var t := TextureRect.new()
	t.texture = icon
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = Vector2(36, 36)
	t.position = from - t.size / 2.0
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	var goal := to.get_global_rect().get_center() - t.size / 2.0
	var up := t.position + Vector2(randf_range(-50, 50), randf_range(-20, 40))
	var tw := t.create_tween()
	tw.tween_property(t, "position", up, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).set_delay(delay)
	tw.tween_property(t, "position", goal, FLY - 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(t.queue_free)

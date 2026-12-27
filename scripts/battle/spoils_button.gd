class_name SpoilsButton
extends Button
## The sack in the open sky over the battle: the Gold and EXP the knight earned while the game wasn't running (Offline).
## Alistair brings whatever is new (OwlCourier). It shows only while some waits, and not during a
## boss fight or a Trial. A tap pays it all. BattleView places it and moves it on (place, step).

## Paid (Offline.collect): show it, from the sack's middle, in the place it had. `roomy`: at full size.
signal collected(paid: Dictionary, from: Vector2, sky: Rect2, roomy: bool)

const TOP := 244.0 ## No higher than this where there's room: under a level-up's banner.
const TIGHT_TOP := 96.0 ## With a menu open the sky is low: right under the stage plate, above that banner.
const NAMES := 110.0 ## Skill names rise this far over the fighters: it stays above them where the sky is high enough.
const WIDE := 260.0
const SACK := [102.0, 68.0] ## The drawing's side with room and without: three and two screen pixels to one of art...
const WORDS := [62.0, 30.0] ## ...and the height of the words under it.
const REACH := 8.0 ## Taps count this far outside it.
const GRAVITY := 3000.0 ## Pixels a second, each second.
const BOUNCES := [30.0, 8.0] ## How high it bounces, one after the other.
const SQUASH := 0.09 ## Seconds it's pressed flat as it lands.
const HOVER := 4.0 ## Once it rests it drifts this far up and down...
const HOVER_TIME := 3.2 ## ...in this many seconds.
const LIGHT := Color("e8b84a")

var roomy := true ## Whether the sky has room for it at its full size.
var arriving := false ## Something new came in, and Alistair hasn't got it yet.
var fighting := false: set = _set_fighting
var _sack := TextureRect.new()
var _glow := TextureRect.new()
var _words := UITheme.outlined_label("", 28, UITheme.GOLD)
var _hint := UITheme.outlined_label("Tap to collect", 24, UITheme.TEXT)
var _seen := 0.0 ## The Gold it held when last looked at.
var _carried := false
var _offset := Vector2.ZERO ## Where the sack is, seen from its place.
var _fall := -1.0 ## Seconds since it was let go, -1 when it rests.
var _from := 0.0 ## The height it falls from.
var _landings := 0
var _time := 0.0


func _init() -> void:
	name = "Spoils"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Earned while you were away"
	theme_type_variation = "FloatingButton"
	_glow.texture = UITheme.light_rings(LIGHT, 0.34, 3)
	_sack.texture = UITheme.floating_icon("spoils", 2)
	_sack.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	for part in [_glow, _sack, _words, _hint]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	for line in [_words, _hint]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pressed.connect(_on_pressed)
	_lay_out()


func _ready() -> void:
	Game.changed.connect(refresh)
	refresh()


func refresh() -> void:
	var waiting := Offline.is_waiting(Game.state)
	var seconds: float = Game.state.spoils["seconds"]
	var gold: float = Game.state.spoils["gold"] if waiting else 0.0
	if gold > _seen:
		arriving = true
	elif not waiting:
		arriving = false
		_carried = false
		_fall = -1.0
		_landings = 0
	_seen = gold
	visible = waiting and not fighting
	if roomy:
		var full := Offline.room(Game.state) < Offline.MIN_SECONDS
		_words.text = "%s of loot%s" % [_length(seconds), " (full)" if full else ""]
	else:
		_words.text = "Collect %s of loot" % _length(seconds)
	_show_parts()


## "4h", or "25m" for less than one.
static func _length(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	return "%dh" % (minutes / 60) if minutes >= 60 else "%dm" % minutes


func _set_fighting(on: bool) -> void:
	if on != fighting:
		fighting = on
		refresh()


## Puts it in the middle of the sky: `width` across, down to `heads`, where the fighters begin.
func place(width: float, heads: float) -> void:
	var tall: float = SACK[0] + WORDS[0]
	if roomy != (TOP + tall <= heads):
		roomy = not roomy
		_lay_out()
		refresh()
	var middle := (TOP + heads - tall) / 2.0
	position = Vector2((width - WIDE) / 2.0, maxf(TOP, minf(middle, heads - NAMES - tall)) if roomy else TIGHT_TOP).round()


func _lay_out() -> void:
	size = Vector2(WIDE, _side() + (WORDS[0] if roomy else WORDS[1]))
	_words.add_theme_font_size_override("font_size", 28 if roomy else 24)
	_words.position = Vector2(0, _side() - 2.0)
	_words.size = Vector2(WIDE, 34)
	_hint.position = Vector2(0, _side() + 30.0)
	_hint.size = Vector2(WIDE, 30)


func _side() -> float:
	return SACK[0] if roomy else SACK[1]


## Moves the sack on. Only called while the battle is on screen, so nothing arrives unseen.
func step(delta: float) -> void:
	_time += delta
	var wave := 0.5 - 0.5 * cos(_time * TAU / HOVER_TIME)
	var flat := 0.0
	if _fall >= 0.0:
		_fall += delta
		flat = _drop_on()
	elif not _carried:
		_offset = Vector2(0, -roundf(HOVER * wave / 2.0) * 2.0)
	_sack.size = _side() * Vector2(1.0 + 0.12 * flat, 1.0 - 0.16 * flat)
	_sack.position = Vector2((WIDE - _sack.size.x) / 2.0, _side() - _sack.size.y) + _offset
	_glow.position = (Vector2(WIDE, _side()) - _glow.texture.get_size()) / 2.0
	_glow.modulate.a = lerpf(0.55, 1.0, wave)
	_show_parts()


## Lets it fall from where it's carried.
func drop() -> void:
	_from = maxf(-_offset.y, 0.0)
	_offset.x = 0.0
	_carried = false
	arriving = false
	_landings = 0
	_time = 0.0
	_fall = 0.0
	_show_parts()


## Someone has it, with its middle at `at` in the battle.
func carry(at: Vector2) -> void:
	arriving = false
	_carried = true
	_fall = -1.0
	_offset = (at - rest()).round()


## Whoever had it is gone: it's still to be brought.
func take_back() -> void:
	_carried = false
	arriving = true
	_show_parts()


## Its middle where it rests, in the battle.
func rest() -> Vector2:
	return position + Vector2(WIDE, _side()) / 2.0


## One fall and its bounces, by the time since it was let go. Returns how flat it's pressed, 0 to 1.
func _drop_on() -> float:
	var t := _fall
	var lasts := sqrt(2.0 * _from / GRAVITY)
	if t < lasts:
		_offset.y = -roundf(_from - GRAVITY * t * t / 2.0)
		return 0.0
	for i in BOUNCES.size() + 1:
		t -= lasts
		if _landings <= i:
			_landings = i + 1
			if visible:
				Sound.play("equip" if i == 0 else "coin")
		var flat := maxf(1.0 - t / SQUASH, 0.0) / (i + 1.0)
		if i < BOUNCES.size():
			var up := sqrt(2.0 * BOUNCES[i] / GRAVITY)
			lasts = up * 2.0
			if t < lasts:
				_offset.y = -roundf(BOUNCES[i] - GRAVITY * pow(t - up, 2.0) / 2.0)
				return flat
		elif t < SQUASH:
			_offset.y = 0.0
			return flat
	_fall = -1.0
	_time = 0.0
	_offset.y = 0.0
	return 0.0


## The words and the light come as it lands. It can be tapped from the moment it's let go.
func _show_parts() -> void:
	_sack.visible = not arriving
	disabled = arriving or _carried
	_words.visible = not disabled and _landings > 0
	_hint.visible = _words.visible and roomy
	_glow.visible = _hint.visible


func _on_pressed() -> void:
	var from := _sack.global_position + _sack.size / 2.0
	var sky := get_global_rect()
	var paid := Game.collect_spoils()
	if not paid.is_empty():
		collected.emit(paid, from, sky, roomy)


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(point)

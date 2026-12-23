class_name CatCameo
extends Sprite2D
## An Easter egg: now and then one of two cats turns up beside the road, and the
## knight runs past it. Each visit plays one little scene, and the cat reacts as
## the knight comes near:
##
##   sleep    curled up, breathing, with drifting z's (it doesn't wake)
##   groom    licking a paw; it stops to give the knight a small "mew"
##   startle  sitting; it puffs up, jumps and bolts off to the right
##   watch    sitting, tail swishing; it gives the knight a slow blink and a heart
##   follow   sitting; it trots along beside the knight for a while, then runs ahead
##   stretch  lying down; it gets up with a long stretch and a yawn
##
## The cat lives on the road (`world_x`, in the same art pixels as
## Combat.distance), so it scrolls past with the ground. One cat a day at most, shared with the camp's
## (CampScene). BattleView decides when
## one appears (see roll()) and frees it once `gone` is set.

const CATS := ["coon", "tux"]
const SCENES := ["sleep", "groom", "startle", "watch", "follow", "stretch"]
const CHANCE := 0.04 ## Chance of a cat at the start of a stage.
const FARM_ROLL := 75.0 ## Seconds between extra chances while staying on one stage.
const CHEAT_GAP := 6.0 ## With the cheat on: seconds after a cat leaves before the next.
const FRAME_W := 32
const FEET := 22 ## Art row the paws rest on.
const NEAR := 150.0 ## Screen pixels from the knight at which the cat reacts.
const RUN := 110.0 ## Art pixels a second when it bolts: faster than the knight runs (Combat.RUN_SPEED).
const TEX := {
	"coon": preload("res://assets/sprites/cats/coon.png"),
	"tux": preload("res://assets/sprites/cats/tux.png"),
}
const HEART := preload("res://assets/sprites/icons/heart.png")
## Frame numbers in the sheets (tools/art/cats.py FRAMES).
const F := {"sit": 0, "sit_blink": 1, "sit_meow": 2, "groom1": 3, "groom2": 4, "sleep1": 5,
	"sleep2": 6, "startle": 7, "run1": 8, "run2": 9, "run3": 10, "run4": 11, "jump": 12, "stretch": 13}

var cat := "coon"
var scene := "sleep"
var world_x := 0.0
var phase := "idle" ## idle → react → leave; some scenes go back to idle.
var gone := false
var say: Callable ## (text, at, color, size): floating text, from BattleView.
var _t := 0.0 ## Seconds in this phase.
var _clock := 0.0
var _next_z := 0.0
var _lift := 0.0 ## Art pixels above the road (the jump).
var _last_distance := -1.0
var _follow := 0.0


## Whether a cat should turn up now, at `chance`; if so it's the one for `today`. The cheat brings one every time, and
## that doesn't count.
static func roll(state: PlayerState, today: String, rng: RandomNumberGenerator, chance: float, cheat := false) -> bool:
	if cheat:
		return true
	if state.cat_day == today or rng.randf() >= chance:
		return false
	state.cat_day = today
	return true


static func make(rng: RandomNumberGenerator, which := "", what := "") -> CatCameo:
	var c := CatCameo.new()
	c.cat = which if which in CATS else CATS[rng.randi() % CATS.size()]
	c.scene = what if what in SCENES else SCENES[rng.randi() % SCENES.size()]
	c.texture = TEX[c.cat]
	c.hframes = c.texture.get_width() / FRAME_W
	c.centered = false
	c.phase = "idle"
	return c


## Moves and animates the cat. distance: Combat.distance; hero_x: the knight's
## screen x; ground_y: the road's screen y; width: the battle view's width.
func step(dt: float, distance: float, hero_x: float, ground_y: float, width: float, px: float) -> void:
	_clock += dt
	_t += dt
	var moved := 0.0 if _last_distance < 0.0 else distance - _last_distance
	_last_distance = distance
	var x := hero_x + (world_x - distance) * px
	var gap := x + FRAME_W * px * 0.5 - hero_x

	if phase == "idle" and gap < NEAR and gap > -FRAME_W * px:
		_set_phase("react")
	match scene:
		"sleep": _sleep()
		"groom": _groom()
		"startle": _startle(dt)
		"watch": _watch()
		"follow": _follow_knight(dt, moved)
		"stretch": _stretch()

	x = hero_x + (world_x - distance) * px
	position = Vector2(snappedf(x, px), ground_y - (FEET + 1 + _lift) * px)
	if x < -FRAME_W * px * 1.5 or x > width + FRAME_W * px:
		gone = true


func _set_phase(p: String) -> void:
	phase = p
	_t = 0.0


func _show(name: String) -> void:
	frame = F[name]


func _sit_idle() -> void:
	# Sitting, with a blink every few seconds.
	_show("sit_blink" if fmod(_clock, 3.4) > 3.15 else "sit")


func _mouth() -> Vector2:
	return position + Vector2((8 if not flip_h else FRAME_W - 8) * scale.x, 2 * scale.y)


func _sleep() -> void:
	_show("sleep1" if fmod(_clock, 1.8) < 0.9 else "sleep2")
	if _clock >= _next_z:
		_next_z = _clock + 1.6
		_say("z", Color("c8f7fc"), 22)


func _groom() -> void:
	if phase == "react":
		_show("sit_meow")
		if not has_meta("meowed"):
			set_meta("meowed", true)
			Sound.play_battle("meow")
			_say("mew", UITheme.TEXT, 22)
		if _t > 0.7:
			_set_phase("done")
		return
	var cycle := fmod(_clock, 2.8)
	if cycle < 1.6:
		_show("groom1" if fmod(cycle, 0.5) < 0.25 else "groom2")
	else:
		_sit_idle()


func _startle(dt: float) -> void:
	match phase:
		"idle":
			_sit_idle()
		"react":
			_show("startle")
			if not has_meta("hissed"):
				set_meta("hissed", true)
				Sound.play_battle("mrrp")
				_say("!", UITheme.GOLD, 34)
			if _t > 0.45:
				_set_phase("leave")
		"leave":
			flip_h = true
			world_x += RUN * dt
			if _t < 0.35:
				_show("jump")
				_lift = sin(_t / 0.35 * PI) * 7.0
			else:
				_lift = 0.0
				_run_frames(14.0)


func _watch() -> void:
	if phase == "react":
		_show("sit_blink")
		if not has_meta("loved"):
			set_meta("loved", true)
			_heart()
		if _t > 0.9:
			_set_phase("done")
		return
	_show("sit_blink" if fmod(_clock, 2.6) > 2.4 else "sit")


func _follow_knight(dt: float, moved: float) -> void:
	match phase:
		"idle":
			_sit_idle()
		"react":
			if not has_meta("chirped"):
				set_meta("chirped", true)
				Sound.play_battle("meow")
			flip_h = true
			# Keeps pace with the knight, creeping slowly ahead.
			world_x += moved
			if moved > 0.0:
				_run_frames(9.0)
			else:
				_sit_idle() # waits while the knight fights
			if _t > 4.5:
				_set_phase("leave")
		"leave":
			world_x += RUN * dt
			_run_frames(14.0)


func _stretch() -> void:
	match phase:
		"idle":
			_show("sleep1" if fmod(_clock, 1.8) < 0.9 else "sleep2")
		"react":
			if _t < 1.1:
				_show("stretch")
			elif _t < 1.9:
				_show("sit_meow") # a big yawn
			else:
				_set_phase("done")
		_:
			var cycle := fmod(_clock, 2.8)
			_show(("groom1" if fmod(cycle, 0.5) < 0.25 else "groom2") if cycle < 1.4 else "sit")


func _run_frames(fps: float) -> void:
	_show("run%d" % (int(_clock * fps) % 4 + 1))


func _say(text: String, color: Color, size: int) -> void:
	if say.is_valid():
		say.call(text, _mouth() + Vector2(10, -20), color, size)


## A little heart floating up from the cat.
func _heart() -> void:
	var h := Sprite2D.new()
	h.texture = HEART
	h.scale = Vector2(1.0 / scale.x, 1.0 / scale.y)
	h.position = Vector2(FRAME_W * 0.5, 2)
	add_child(h)
	var t := h.create_tween().set_parallel()
	t.tween_property(h, "position:y", -10.0, 1.2).set_ease(Tween.EASE_OUT)
	t.tween_property(h, "modulate:a", 0.0, 1.2).set_delay(0.5)
	t.chain().tween_callback(h.queue_free)

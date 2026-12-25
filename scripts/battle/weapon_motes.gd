class_name WeaponMotes
extends Node2D
## The particles a four star weapon gives off, a kind for each grade: rust flakes, embers, stars... They come off
## points along the weapon's outline (HeroRig.sparks), wherever he holds it, and more of them while he attacks.
## Drawn as whole pixels of his, so they match the art.

const ATTACK_RATE := 3.0 ## Times as many while he attacks.
const RUN_DRIFT := -14.0 ## Pixels a second they fall behind while he runs.
const MAX := 48
const HEAD := Rect2(23, 17, 24, 20) ## His head in his frame: none are drawn over it.
## By grade. colors: over a mote's life; rate: a second; life: seconds; vel: pixels a second, give or take spread;
## pull: how that changes a second; big: the share that are stars of five pixels; sway: pixels side to side.
const KINDS := [
	{"colors": ["d98a4a", "a85a2c", "6e3c24"], "rate": 11.0, "life": 0.75, "vel": Vector2(0, 5), "spread": 5.0,
		"pull": Vector2(0, 26), "big": 0.0, "sway": 1.0}, # Rusted: flakes fall off
	{"colors": ["ffffff", "ffe9a8", "c8a060"], "rate": 13.0, "life": 0.35, "vel": Vector2(4, -10), "spread": 22.0,
		"pull": Vector2(0, 70), "big": 0.1, "sway": 0.0}, # Iron: sparks off the edge
	{"colors": ["ffffff", "9fdcff", "4f9fe0"], "rate": 14.0, "life": 0.5, "vel": Vector2(0, -3), "spread": 4.0,
		"pull": Vector2.ZERO, "big": 0.5, "sway": 0.0}, # Steel: glints
	{"colors": ["ffffff", "d9b8ff", "9a5ae6"], "rate": 15.0, "life": 0.8, "vel": Vector2(0, -8), "spread": 5.0,
		"pull": Vector2(0, -4), "big": 0.3, "sway": 2.0}, # Moonsteel: moonlight drifts up
	{"colors": ["fff0a0", "ff9a28", "d8401a", "5a3a38"], "rate": 22.0, "life": 0.7, "vel": Vector2(-3, -16), "spread": 7.0,
		"pull": Vector2(0, -14), "big": 0.15, "sway": 1.5}, # Ashen: embers rise
	{"colors": ["ff8a80", "ff3434", "8a1428"], "rate": 20.0, "life": 0.6, "vel": Vector2(0, 4), "spread": 4.0,
		"pull": Vector2(0, 40), "big": 0.1, "sway": 0.0}, # Abyssal: it drips
	{"colors": ["ffffff", "fff0b0", "ffce54"], "rate": 20.0, "life": 0.8, "vel": Vector2(0, -9), "spread": 5.0,
		"pull": Vector2.ZERO, "big": 0.35, "sway": 1.0}, # Hallowed: light lifts off
	{"colors": ["c8fff0", "2fe6d8", "17807c", "2a3040"], "rate": 26.0, "life": 0.7, "vel": Vector2(-6, -5), "spread": 6.0,
		"pull": Vector2(-10, -6), "big": 0.15, "sway": 3.0}, # Eclipsed: cold smoke
	{"colors": ["ffffff", "ffb0ea", "ff5ad2", "a03cff"], "rate": 30.0, "life": 0.7, "vel": Vector2(0, -4), "spread": 15.0,
		"pull": Vector2.ZERO, "big": 0.45, "sway": 1.5}, # Primordial: newborn stars
	{"colors": ["f8ffd8", "c8ff4a", "7ad81e", "2a5a1c"], "rate": 30.0, "life": 0.6, "vel": Vector2(9, -5), "spread": 7.0,
		"pull": Vector2(-26, -34), "big": 0.3, "sway": 2.0}, # Wyrmforged: dragonfire licks forward, then up
]

var rig := HeroLook.rig()
var _kind := {} ## One of KINDS, or empty for a weapon without particles.
var _points := [] ## [along, across] the weapon
var _grips := {} ## weapon sheet frame -> [x, y, angle]
var _thrust_grips := {}
var _grip := [] ## Where the weapon is now.
var _move := 0.0
var _anim := "idle"
var _due := 0.0
var _motes := [] ## [position, velocity, age, big, phase]


## Whether a weapon rank has particles: the four star ones do.
static func has_motes(rank: int) -> bool:
	return rank >= 0 and Balance.tier_of(rank) == Balance.TIERS_PER_GRADE - 1


func set_weapon(rank: int) -> void:
	var kind: Dictionary = KINDS[Balance.grade_of(rank)] if has_motes(rank) else {}
	if kind != _kind:
		_motes.clear()
		queue_redraw()
	_kind = kind
	_points = rig.sparks.get(str(rank), [])
	_grips = rig.grips
	_thrust_grips = rig.stab_grips.get(str(rank), {})


## Tells it what HeroRig.shown says of his frame now, and what he's doing.
func follow(now: Dictionary, anim: String) -> void:
	var grip: Array = _thrust_grips.get(str(now["held"]), _grips.get(str(now["held"]), []))
	_grip = [grip[0] + now["at"].x, grip[1] + now["at"].y, grip[2]] if now["at"] != Vector2.ZERO and not grip.is_empty() else grip
	_move = now["move"]
	_anim = anim


func count() -> int:
	return _motes.size()


func _process(delta: float) -> void:
	if _kind.is_empty():
		return
	for m in _motes:
		m[2] += delta
		m[1] += _kind["pull"] * delta
		m[0] += (m[1] + Vector2(RUN_DRIFT if _anim == "run" else 0.0, 0.0)) * delta
	_motes = _motes.filter(func(m): return m[2] < _kind["life"])
	_due += delta * _kind["rate"] * (ATTACK_RATE if _anim == "attack" else 1.0)
	while _due >= 1.0:
		_due -= 1.0
		if _motes.size() < MAX and not _grip.is_empty() and is_visible_in_tree():
			_spawn()
	queue_redraw()


func _spawn() -> void:
	var p: Array = _points.pick_random()
	var at := Vector2(_grip[0] + _move, _grip[1]) + Vector2(p[0], p[1]).rotated(_grip[2])
	var velocity: Vector2 = _kind["vel"] + Vector2.from_angle(randf() * TAU) * randf() * _kind["spread"]
	_motes.append([at, velocity, 0.0, randf() < _kind["big"], randf() * TAU])


func _draw() -> void:
	for m in _motes:
		var age: float = m[2] / _kind["life"]
		var colors: Array = _kind["colors"]
		var color := Color(colors[mini(int(age * colors.size()), colors.size() - 1)])
		var at := (m[0] + Vector2(sin(m[4] + m[2] * 5.0) * _kind["sway"], 0.0)).floor() as Vector2
		if HEAD.has_point(at - Vector2(_move, 0.0)):
			continue
		draw_rect(Rect2(at, Vector2.ONE), color)
		if m[3] and age > 0.15 and age < 0.7: # A star opens and closes.
			draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), color)
			draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 3)), color)

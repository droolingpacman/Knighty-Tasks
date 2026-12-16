class_name BattleView
extends Control
## Draws the battle that Game.combat simulates: scrolling world, the hero,
## enemies, damage numbers, HP bars and stage progress. It owns no game
## rules; it only turns Combat state and events into visuals.

const PIXEL_SCALE := 3 ## Each art pixel becomes a 3x3 block on screen.
const BOSS_SCALE := 5
const GROUND_ROW := 137 ## Art row where the road starts (tools/art/world.py).
const FRAME := 64
const FEET_ROW := 59
const HERO_ANCHOR := 28 ## Hero's body center column inside its frame.
const ENEMY_ANCHOR := 32
const ENEMY_FPS := 6.0
const ATTACK_ANIM_SECONDS := 6.0 / 14.0

const SKY := preload("res://assets/sprites/world/sky.png")
const FAR := preload("res://assets/sprites/world/far.png")
const MID := preload("res://assets/sprites/world/mid.png")
const FOG := preload("res://assets/sprites/world/fog.png")
const GROUND := preload("res://assets/sprites/world/ground.png")
const ENEMY_TEX := {
	"ghoul": preload("res://assets/sprites/enemies/ghoul_walk.png"),
	"wraith": preload("res://assets/sprites/enemies/wraith_float.png"),
}
const ENEMY_LIFT := {"ghoul": 0, "wraith": 6} ## Wraiths float above the road.
const BOSS_TINT := Color(1.0, 0.72, 0.72)

var hero: HeroSprite
var _enemy_sprites := {} ## enemy id -> Sprite2D
var _time := 0.0
var _overlay: Control
var _fx: Control
var _stage_label: Label
var _boss_button: Button
var _boss_label: Label


var _banner_slots: Array[int] = []


func _ready() -> void:
	clip_contents = true
	hero = HeroSprite.new()
	hero.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	add_child(hero)

	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)

	_stage_label = UITheme.outlined_label("", 30)
	_stage_label.position = Vector2(20, 14)
	add_child(_stage_label)

	_boss_label = UITheme.outlined_label("", 24, Color("ff8a80"))
	_boss_label.position = Vector2(20, 96)
	add_child(_boss_label)

	_boss_button = UITheme.button("⚔ Challenge Boss", 24)
	_boss_button.position = Vector2(20, 60)
	_boss_button.visible = false
	_boss_button.pressed.connect(func(): Game.combat.request_boss())
	add_child(_boss_button)

	Game.combat_events.connect(_on_events)
	Game.look_changed.connect(_refresh_look)
	Game.toast.connect(_banner)
	_refresh_look()


func _refresh_look() -> void:
	var s := Game.state
	hero.apply_look(s.appearance, _grade(s.equipped["weapon"]), _grade(s.equipped["armor"]))


static func _grade(rank: int) -> int:
	return -1 if rank < 0 else Balance.grade_of(rank)


func _ground_y() -> float:
	return GROUND_ROW * PIXEL_SCALE


func _hero_x() -> float:
	return snappedf(size.x * 0.26, PIXEL_SCALE)


func _process(delta: float) -> void:
	_time += delta
	var c := Game.combat
	var s := Game.state

	# Hero animation follows what the simulation is doing.
	hero.position = Vector2(_hero_x() - HERO_ANCHOR * PIXEL_SCALE, _ground_y() - (FEET_ROW + 1) * PIXEL_SCALE + 2 * PIXEL_SCALE)
	hero.modulate.a = 0.35 if c.dead_timer > 0.0 else 1.0
	if c.dead_timer > 0.0:
		hero.play("idle")
	elif c.running:
		hero.play("run")
	elif hero.anim == "run":
		hero.play("idle")

	_sync_enemies()

	_stage_label.text = "Stage %s" % Balance.stage_name(s.stage)
	_boss_button.visible = c.farming and not c.boss_active
	_boss_label.text = "BOSS  %.0fs" % c.boss_timer if c.boss_active else ""
	queue_redraw()
	_overlay.queue_redraw()


func _sync_enemies() -> void:
	var alive := {}
	for e in Game.combat.enemies:
		var id: int = e["id"]
		alive[id] = true
		var sprite: Sprite2D = _enemy_sprites.get(id)
		if sprite == null:
			sprite = Sprite2D.new()
			sprite.texture = ENEMY_TEX[e["kind"]]
			sprite.hframes = 4
			sprite.centered = false
			var sc := BOSS_SCALE if e["boss"] else PIXEL_SCALE
			sprite.scale = Vector2(sc, sc)
			sprite.modulate = BOSS_TINT if e["boss"] else Color.WHITE
			sprite.set_meta("base", sprite.modulate)
			sprite.set_meta("lift", ENEMY_LIFT[e["kind"]])
			add_child(sprite)
			move_child(sprite, hero.get_index()) # behind the hero, in front of the world
			_enemy_sprites[id] = sprite
		sprite.frame = int(_time * ENEMY_FPS + id) % 4
		var sc := sprite.scale.x
		sprite.position = Vector2(
			snappedf(_hero_x() + e["x"] * PIXEL_SCALE - ENEMY_ANCHOR * sc, PIXEL_SCALE),
			_ground_y() - (FEET_ROW + 1 + sprite.get_meta("lift")) * sc + 2 * PIXEL_SCALE
		)
	for id in _enemy_sprites.keys():
		if not alive.has(id):
			_enemy_sprites[id].queue_free()
			_enemy_sprites.erase(id)


func _on_events(events: Array) -> void:
	var st := Game.combat.stats
	for e in events:
		match e["type"]:
			"hit":
				hero.speed_scale = maxf(1.0, ATTACK_ANIM_SECONDS * st["atk_speed"] / 0.9)
				hero.play("attack", true)
				var sprite: Sprite2D = _enemy_sprites.get(e["enemy"])
				if sprite:
					_flash_enemy(sprite)
					var crit: bool = e["crit"]
					_float_text(Stats.short(e["dmg"]) + ("!" if crit else ""), _enemy_head(sprite),
						UITheme.GOLD if crit else Color.WHITE, 34 if crit else 26)
			"kill":
				var sprite: Sprite2D = _enemy_sprites.get(e["enemy"])
				if sprite:
					_enemy_sprites.erase(e["enemy"])
					_die(sprite)
					_float_text("+%s gold" % Stats.short(e["gold"]), _enemy_head(sprite) + Vector2(0, 30), UITheme.GOLD, 22)
			"hero_hit":
				hero.flash(Color("ff3030"), 0.6)
				create_tween().tween_method(func(v): hero.flash(Color("ff3030"), v), 0.6, 0.0, 0.25)
				_float_text("-" + Stats.short(e["dmg"]), Vector2(_hero_x(), _ground_y() - 150), Color("ff6060"), 24)
			"hero_died":
				_banner("Defeated...", Color("ff6060"))
			"boss_spawned":
				_banner("BOSS APPROACHES", Color("ff6060"))
			"boss_failed":
				_banner("The boss escaped" if e["reason"] == "time" else "Defeated by the boss", Color("ff8a80"))
			"stage_clear":
				var text := "Stage %s" % Balance.stage_name(e["stage"])
				var r: Dictionary = e["reward"]
				if not r.is_empty():
					text += "\nFirst clear: +%d Stars, +%d Ingots" % [r["stars"], r["ingots"]]
				_banner(text, UITheme.CYAN)


func _enemy_head(sprite: Sprite2D) -> Vector2:
	return sprite.position + Vector2(ENEMY_ANCHOR * sprite.scale.x, 22 * sprite.scale.y)


func _flash_enemy(sprite: Sprite2D) -> void:
	sprite.modulate = Color(3, 3, 3)
	create_tween().tween_property(sprite, "modulate", sprite.get_meta("base"), 0.15)


func _die(sprite: Sprite2D) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(sprite, "modulate", Color(1, 0.3, 0.3, 0.0), 0.45)
	t.tween_property(sprite, "position:y", sprite.position.y - 12, 0.45)
	t.chain().tween_callback(sprite.queue_free)


func _float_text(text: String, at: Vector2, color: Color, font_size: int) -> void:
	var l := UITheme.outlined_label(text, font_size, color)
	l.position = at - Vector2(40, 0)
	_fx.add_child(l)
	var t := create_tween().set_parallel()
	t.tween_property(l, "position:y", at.y - 70, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	t.chain().tween_callback(l.queue_free)


## Big centered message. Several at once stack downward instead of overlapping.
func _banner(text: String, color: Color) -> void:
	var slot := 0
	while slot in _banner_slots:
		slot += 1
	_banner_slots.append(slot)
	var l := UITheme.outlined_label(text, 34 if text.length() < 24 else 26, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(size.x, 44)
	l.position = Vector2(0, size.y * 0.22 + slot * 46)
	_fx.add_child(l)
	l.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.2)
	t.tween_interval(1.6)
	t.tween_property(l, "modulate:a", 0.0, 0.4)
	t.tween_callback(func():
		_banner_slots.erase(slot)
		l.queue_free())


func _draw() -> void:
	var dist := Game.combat.distance * PIXEL_SCALE
	_draw_layer(SKY, 0.0, 0, dist)
	_draw_layer(FAR, 0.15, 0, dist)
	_draw_layer(MID, 0.45, 0, dist)
	_draw_layer(GROUND, 1.0, _ground_y(), dist)
	_draw_layer(FOG, 0.8, _ground_y() - 22 * PIXEL_SCALE, dist)


func _draw_layer(texture: Texture2D, speed: float, y: float, dist: float) -> void:
	var w := texture.get_width() * PIXEL_SCALE
	var h := texture.get_height() * PIXEL_SCALE
	var x := -snappedf(fposmod(dist * speed, w), PIXEL_SCALE)
	while x < size.x:
		draw_texture_rect(texture, Rect2(x, y, w, h), false)
		x += w


## HP bars and stage progress, drawn above the sprites.
func _draw_overlay() -> void:
	var c := Game.combat
	var s := Game.state
	# Stage progress pips (kills toward the boss).
	if not _boss_button.visible:
		for i in Balance.KILLS_PER_STAGE:
			var filled := i < s.kills or c.boss_active
			_overlay.draw_rect(Rect2(22 + i * 22, 58, 18, 8), UITheme.CRIMSON if filled else Color(0, 0, 0, 0.5))
	# Enemy HP bars.
	for e in c.enemies:
		var sprite: Sprite2D = _enemy_sprites.get(e["id"])
		if sprite == null:
			continue
		if e["boss"]:
			_bar(Rect2(size.x * 0.25, 130, size.x * 0.5, 14), e["hp"] / e["max_hp"], Color("c0392b"))
		elif e["hp"] < e["max_hp"]:
			var head := _enemy_head(sprite)
			_bar(Rect2(head.x - 30, head.y - 16, 60, 7), e["hp"] / e["max_hp"], Color("c0392b"))
	# Hero HP.
	_bar(Rect2(_hero_x() - 36, _ground_y() + 14, 72, 8), c.hero_hp / c.stats["hp"], UITheme.GOOD)


func _bar(r: Rect2, fraction: float, color: Color) -> void:
	_overlay.draw_rect(r.grow(2), Color("0b0c10"))
	_overlay.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(fraction, 0.0, 1.0), r.size.y)), color)

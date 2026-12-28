class_name BattleView
extends Control
## Draws the battle that Game.combat simulates: scrolling world, the hero,
## enemies, damage numbers, death bursts and loot, the treasure chest and the
## fade that end each lap, HP bars, the stage bar (with the boss button), the trial timer and the
## AUTO switch. It owns no game rules; it only turns Combat state and events into visuals.
## The trial itself starts from Self › Promotion (a red dot shows when one is open).

const PIXEL_SCALE := 3 ## Each art pixel becomes a 3x3 block on screen.
const BOSS_BURST := 5.0 / 3.0 ## A boss's death burst, against an ordinary enemy's.
const GROUND_ROW := 137 ## Art row where the road starts (tools/art/world.py).
## The view height the scene is laid out for. A taller view (a tall phone, ScreenFit) keeps the
## road at the bottom and shows more sky above, so the stage bar covers less of the fight.
const SCENE_HEIGHT := 460.0
## Art pixels from the knight to the right edge on a phone. Enemies appear just past it
## (Combat.SPAWN_X), so a wider view shows more road behind the knight, not in front.
const AHEAD := 178.0
const FRAME := 64
const FEET_ROW := 59
const RUN_ANIM_SCALE := 1.7 ## The run cycle plays a little faster to keep up with the road.
const LUNGE := 5.0 ## Art pixels the hero steps toward the enemy mid-swing.
const SKILL_WINDUP := 0.05 ## The swing shown for a skill, whose damage is instant.

const BIOME_FADE := 1.5 ## Seconds to cross-fade into a new biome.
const CHEST_TEX := preload("res://assets/sprites/props/chest.png") ## tools/art/chest.py: closed, then open in a burst of light.
const CHEST_FRAME := 64
const CHEST_ANCHOR := 12 ## The column of the chest's frame at its place on the road: the near part of its front.
const CHEST_FLOOR := 58 ## Rows from the chest frame's top to the road.
const CHEST_COINS := 6
const ENEMY_LUNGE := 7.0 ## Art pixels an enemy lunges at the knight with each blow.
const ENEMY_LUNGE_IN := 0.07 ## Seconds to lunge in...
const ENEMY_LUNGE_OUT := 0.2 ## ...and to step back.
const ROAR_SHAKE := 0.6
const BREAK_STOP := 0.08 ## Seconds the battle freezes as a special is broken.
const HEAVY_SHAKE := 0.36 ## Screen-shake trauma of a blow with a heavy weapon. Fast ones don't add up.
const SPECIAL_SHAKE := 0.45 ## Screen-shake trauma of a boss's special attack.
## How a Trial monster comes in (EnemySprite.enter): the trauma of each of its footfalls.
const ENTRANCES := {"walk": 0.0, "stomp": 0.3, "loom": 0.42, "swoop": 0.0, "rise": 0.35}
const FOOTFALLS := 2.5 ## Footfalls a second: two in each round of its walk.
const NUMBER_ROWS := 80 ## Numbers and markers over a huge monster show no more art pixels up than this: by the blows, clear of the bars at the top.
const RING := [44.0, 9.0] ## Art px across half the ring that closes on a boss as it winds up its special, from first to last.
const WIND_GLOW := Color(1.5, 0.75, 0.6) ## A boss glows like this by the end of it.
const HERO_RECOIL := 3.0 ## Art pixels the knight is knocked back by a blow.
const FX_TEX := {
	"burst": preload("res://assets/sprites/fx/burst.png"),
	"aura": preload("res://assets/sprites/fx/aura.png"),
	"death": preload("res://assets/sprites/fx/death.png"),
	"spark": preload("res://assets/sprites/fx/spark.png"),
}
const HIT_SPARK := Color(1.0, 0.95, 0.8, 0.9)
const HEADS := 170.0 ## The sky ends this far above the road, over the fighters' heads.
const BUTTON_Y := 100.0 ## The loot tally and a boss's bar, under the stage bar.
const FX_FRAME := 48
const FX_SECONDS := 0.35
const HEAL_COLOR := Color("6fe07a")
const SKILL_FX_DIR := "res://assets/sprites/fx/skills/%s.png" ## tools/art/skill_fx.py: one sheet per skill.
const SKILL_FX_FPS := 16.0
## How each skill's sheet plays. at: "target" (on each enemy the cast hits), "hits" (on each hit in turn,
## HIT_GAP apart, or as it opens for the cuts of a draw), "feet" (under the knight), "hero" (on his chest), "front" (just ahead of him), "moon" (on Full Moon's moon) or
## "throw" (it flies from his hand to the enemy hit), "road" (on each enemy as the wave gets to it; ROLL is the wave itself),
## "way" (on each enemy a charge gets to; RUSH is the charge itself),
## or "sky" (nothing at the cast: _sync_void hangs the sun over the road).
## move: what he does with his body, "spin" (a turn per round of hits), "ram" (shoulder first) or "stab" (a raised
## blow drawn back low and driven straight in).
## draw: a sheet that plays ahead of him in place of the skill's own, when his raised weapon comes down in one draw.
## shake: screen-shake trauma when it lands; stop: hit-stop seconds when it hits.
const SKILL_FX := {
	"cleave": {"at": "front", "shake": 0.15},
	"lunge": {"at": "target", "shake": 0.2},
	"heavy_blow": {"at": "target", "shake": 0.2},
	"thrown_dagger": {"at": "throw"},
	"second_wind": {"at": "feet"},
	"whirlwind": {"at": "hero", "shake": 0.15, "move": "spin"},
	"shoulder_bash": {"at": "target", "shake": 0.25, "move": "ram"},
	"vigil": {"at": "feet"},
	"battle_cry": {"at": "front", "shake": 0.3},
	"rend": {"at": "target", "shake": 0.45, "stop": 0.06},
	"riposte": {"at": "target", "shake": 0.15},
	"battle_tempo": {"at": "feet"},
	"breakthrough": {"at": "way", "shake": 0.25},
	"moon_flurry": {"at": "hits", "draw": "moon_draw", "shake": 0.35, "stop": 0.06},
	"frenzy": {"at": "feet"},
	"moonwell": {"at": "feet"},
	"full_moon": {"at": "moon"},
	"ember_wave": {"at": "road", "shake": 0.35, "stop": 0.05},
	"bloodrite": {"at": "feet"},
	"cinderbrand": {"at": "hero"},
	"cinder_step": {"at": "way", "shake": 0.3, "stop": 0.04},
	"heartfire": {"at": "target", "shake": 0.35, "stop": 0.06, "move": "stab"},
	"void_rend": {"at": "target", "shake": 0.35, "stop": 0.05},
	"abyssal_pact": {"at": "feet", "shake": 0.35},
	"black_sun": {"at": "sky"},
	"void_heart": {"at": "hero"},
}
const RUSH := {"breakthrough": "break_rush", "cinder_step": "cinder_rush"} ## A charge's sheet, on him while it carries him and then on its blow as it goes on without him.
const RUSH_LEAD := 34.0 ## Art px he gets ahead of his place on the screen in a charge...
const RUSH_LEAD_SPEED := 260.0 ## ...how fast, a second...
const RUSH_BACK_SPEED := 90.0 ## ...and how fast the view catches up with him after.
const RUSH_BLOW := 10.0 ## Where in its sheet a charge's front is, in art px ahead of its middle.
const BURST := "cinder_burst" ## Cinder Step's fire where he stops.
const ROLL := "ember_roll" ## Ember Wave's sheet while it runs along the road...
const ROLL_FRONT := 18.0 ## ...and how far ahead of its middle its front is, in art px.
const TEAR := "void_tear" ## Void Rend's tear while it hangs open...
const TEAR_SHUT := "void_close" ## ...and as it closes: the heavier of the two hits.
const TEAR_SHAKE := 0.7
const TEAR_STOP := 0.1
const TEAR_LOW := 1.5 ## How much bigger it closes on an enemy low on HP.
const SUN := "sun_hang" ## Black Sun while it hangs over the road: SUN_OPENS frames as it opens, then a loop.
const SUN_OPENS := 4
const SUN_AT := Vector2(Combat.ATTACK_RANGE + 12.0, -80.0) ## Where, in art px from his feet: over the enemies it bunches up...
const SUN_LOW := -30.0 ## ...and how high it is when it hits them...
const SUN_CLEAR := 17.0 ## Half its size and a little: the room it needs over a boss's head.
const SUN_DROP := 0.16 ## ...after falling for this many seconds.
const SUN_SHAKE := 0.75
const SUN_STOP := 0.1
const DARK := Color(0.03, 0.0, 0.04, 0.62) ## What falls over the background, not the fighters, while the sun is up.
const DARK_SPEED := 3.5 ## How fast, a second.
const EMBER_SIZES := 5 ## Sizes of Heartfire's ember in "ember_glow", two frames each.
const STAB_LEAN := -7.0 ## Art px he draws back before Heartfire's thrust...
const STAB_STEP := 15.0 ## ...and steps in with it.
const HIT_GAP := 0.07 ## Seconds between the hits of a many-hit strike as drawn (they land at once).
const BOSS_HIT_STOP := 0.1 ## Hit-stop when a cast skill fells a boss or a Trial monster.
const STOP_SCALE := 0.05 ## Game speed during a hit-stop.
const SHAKE_PX := 18.0 ## Screen pixels the world moves at full trauma.
const SHAKE_DECAY := 1.6 ## Trauma lost a second.
const CAMERA_TIME := 0.55 ## Seconds the camera takes to a Trial monster as it comes in, and back.
const CLOSE_UP := 0.6 ## Share of the height over the road a monster should fill then...
const ZOOMS := [3, 5] ## ...at one of these zooms, in thirds: whole screen pixels to an art pixel.
const FURY_GLOW := Color(1.3, 0.78, 0.7)
const ALIGHT := Color("ff8030")
const TWIST_WORDS := {"heads": "A head grows back", "storm": "The storm grows", "burn": "On fire!", "ward": "Shielded", "drain": "Skills slowed", "devour": "Time lost",
	"rise": "It rises again!"}
const FLIGHT := 0.2 ## Seconds he's in the air, thrown back by a boss's special...
const HOP := 9.0 ## ...and how high, in art px, by a full throw.
const DASH_TIME := 0.1 ## Seconds a dash takes him to his target.
const DASH_CATCH_UP := 0.45 ## Seconds the view then takes to bring him back to his place on the screen.
const THROW_TIME := 0.14 ## Seconds a thrown weapon flies.
const SPIN_TIME := 0.14 ## Seconds each turn of a spin takes, and so between its rounds of hits.
const RAM := 12.0 ## Art px he throws himself forward in a shoulder charge...
const RAM_JOLT := 7.0 ## ...and the enemy is jolted back, for a moment.
const STANCE_LEAN := -5.0 ## Art px he sinks back, low, before a draw...
const DRAW_STEP := 14.0 ## ...and glides forward with it.
const MOON_AT := Vector2(-15, -31) ## Where Full Moon's moon hangs, in art px from his chest.
const RAISE_LEAN := -3.0 ## Art px he leans back with a weapon raised for a slow blow...
const RAISE_STEP := 9.0 ## ...and steps in as it comes down.
const FLINCH := 5.0 ## Art px a shout makes an enemy start back.
const KNOCKBACK_SLIDE := 0.18 ## Seconds a knocked-back enemy slides to where it now stands.
const STATUS_TEX := preload("res://assets/sprites/fx/status.png") ## 8x8 markers, two frames each.
const STATUS_ORDER := ["bleed", "burn", "stun", "armor_break"]
const DOT_COLOR := {"bleed": Color("ff5a4a"), "burn": Color("ffa040")}
const HEAL_SUM_WAIT := 0.3 ## Heals one per crit (Bloodrite) are summed over this long into one number.

var hero: HeroSprite
var _world: Node2D ## The knight, enemies, chests and the cat: moved as one by the screen shake.
var _enemy_sprites := {} ## enemy id -> EnemySprite, or a Sprite2D for the chest
var _time := 0.0
var _overlay: Control
var _curtain: ColorRect ## Black over the world while one run fades into the next.
var _fx: Control
var _stage_bar: StageBar
var _biome := "" ## Biomes id now shown.
var _new_look := false ## ...painted anew (Cheats › New lands).
var _layers := {} ## Its textures by layer name.
var _sky_tops := {} ## Sky texture → the color of its top row, which fills a taller view above it.
var _old_layers := {} ## The biome fading out.
var _fade := 1.0 ## 0 → 1 while cross-fading.
var _boss_bar := BossBar.new()
var _loot: LootPanel
var favor_button: FavorButton ## Opens Vesper's Favors, at the bottom left.
var buffs := HBoxContainer.new() ## Lasting buffs as icons at the top right, under the stage bar. Another buff joins as a child.
var spoils := SpoilsButton.new() ## The sack of what he earned while away, in the middle of the sky.
var courier := OwlCourier.new() ## Alistair, bringing it.
var owl := OwlEscort.new() ## Alistair, flying along while Last Light waits.
var _auto: AutoButton ## The AUTO switch at the bottom right.
var _aura: Sprite2D ## Loops under the hero while a buff skill is active.
var _aura_id := ""
var _vigil: Sprite2D ## Loops under the hero while Vigil guards him, brighter with each stack.
var _recovery: Sprite2D ## Loops around him while Second Wind goes on healing.
var _tempo: Sprite2D ## Loops around him while Battle Tempo has all its stacks.
var _moon: Sprite2D ## Full Moon's moon, hanging behind his shoulder as it fills.
var _tear: Sprite2D ## Void Rend's tear, while it hangs in the air.
var _sun: Sprite2D ## Black Sun, while it hangs over the road.
var _sun_high := Vector2.ZERO ## Where it hangs...
var _sun_low := Vector2.ZERO ## ...and where it falls.
var _dark := 0.0 ## How far the background has darkened for it, 0 to 1.
var _rush: Sprite2D ## A charge under way.
var _rush_lead := 0.0 ## Art px the view trails him in a charge (part of _hero_x, as _lag is).
var _wave: Sprite2D ## Ember Wave, while it runs along the road.
var _skill_tex := {} ## skill id -> its effect sheet, loaded on first use.
var _cast_id := "" ## The skill whose hits the events being read now are.
var _cast_hit := 0 ## Hits of it drawn so far.
var _trauma := 0.0 ## Screen shake, 0..1 (moves the world by trauma²).
var _shake := Vector2.ZERO
var _stop_left := 0.0 ## Real seconds of hit-stop left.
var _real_time := 0.0 ## Seconds not slowed by hit-stop: the shake runs on it.
var _frame_scale := 1.0 ## The game speed this frame's delta was measured at (as _sync_feel last left it).
var _dash := 0.0 ## Art px the knight still has to cover in a dash (negative: he's behind where he'll stand).
var _lag := 0.0 ## Art px the view trails the battle after a dash: everything is drawn this much further right.
var _dash_tween: Tween
var _ram := 0.0 ## Art px he is ahead of his place in a shoulder charge.
var _turn := 1.0 ## Which way he faces in a spin: 1 forward, -1 back.
var _pose := Vector2.ONE ## Squash and stretch of the knight (a cast pose).
var _heal_sum := 0.0 ## Quiet heals waiting to float as one number.
var _name_time := -10.0 ## When the last skill name floated up...
var _name_slot := 0 ## ...and how many lines up it went, so names cast together stack.
var _camera := 0.0 ## 0 on the knight, 1 on a Trial monster making its entrance.
var _pan := 0.0 ## Art px the view has moved up the road for it (part of _hero_x, as _lag is).
var _zoom := 1.0
var _close_up := 1.0 ## The zoom that suits the monster.
var _reach_out := 0.0 ## How far the monster's middle is up the road from him, in art px.
var _card := VBoxContainer.new() ## Its name, as it roars.
var _was_alight := false
var _hop := 0.0 ## Art pixels he's off the road, thrown back.
var _recoil := 0.0 ## Art pixels the knight is knocked back just now (tweened back to 0).
var _opened: Array[Node2D] = [] ## Opened chests, left on the road until the run resets.
var _fallen: Array[EnemySprite] = [] ## Killed enemies still falling or lying on the road.
var _run := 0 ## Combat.runs when the opened chests were left.


var _banner_slots: Array[int] = []
var _cat: CatCameo ## The Easter-egg cat, while one is by the road.
var _cat_stage := -1 ## The stage the last chance of a cat was rolled for.
var _cat_wait := 0.0 ## Seconds since the last chance (or the last cat leaving).
var _cat_rng := RandomNumberGenerator.new()


func _ready() -> void:
	clip_contents = true
	_cat_rng.randomize()
	_world = Node2D.new()
	add_child(_world)
	hero = HeroSprite.new()
	hero.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	_world.add_child(hero)

	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

	# Over the world, under the damage numbers, coins and banners, so a reward still reads in the dark.
	_curtain = ColorRect.new()
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.color = Color(0, 0, 0, 0)
	add_child(_curtain)

	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)

	_stage_bar = StageBar.new()
	_stage_bar.pressed.connect(func(): RegionMap.open(self))
	_stage_bar.boss_button.pressed.connect(func(): Game.combat.request_boss())
	add_child(_stage_bar)

	_loot = LootPanel.new()
	_loot.position = Vector2(20, BUTTON_Y)
	add_child(_loot)

	favor_button = FavorButton.new()
	add_child(favor_button)
	Game.changed.connect(favor_button.refresh)
	Game.journal_changed.connect(favor_button.refresh)
	favor_button.refresh()

	buffs.name = "Buffs"
	buffs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buffs.add_child(FiresideButton.new()) # the rest Last Light brought
	add_child(buffs)
	add_child(spoils)
	add_child(courier)
	owl.say = _float_text
	courier.say = _float_text
	courier.escort = owl
	visibility_changed.connect(func():
		if is_visible_in_tree():
			owl.look_again()
		else:
			courier.call_off())
	_world.add_child(owl)
	_world.move_child(owl, 0) # behind the fighters

	_auto = AutoButton.new()
	add_child(_auto)

	add_child(_boss_bar)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_constant_override("separation", -4)
	_card.modulate.a = 0.0
	add_child(_card)


	_aura = Sprite2D.new()
	_aura.texture = FX_TEX["aura"]
	_aura.hframes = 4
	_aura.centered = false
	_aura.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	_aura.visible = false
	_world.add_child(_aura)
	_world.move_child(_aura, 0) # under the knight
	_vigil = _loop_under_hero("vigil")
	_recovery = _loop_under_hero("recovery")
	_tempo = _loop_under_hero("full_tempo")
	_moon = _loop_under_hero("moon_phase")
	_wave = _loop_under_hero(ROLL)
	_rush = _loop_under_hero(RUSH["breakthrough"])
	_tear = _loop_under_hero(TEAR)
	_sun = _loop_under_hero(SUN)
	for loop in [_wave, _rush, _tear, _sun]:
		_world.move_child(loop, -1) # over the fighters

	Game.combat_events.connect(_on_events)
	Game.look_changed.connect(_refresh_look)
	Game.toast.connect(_banner)
	_refresh_look()


func _refresh_look() -> void:
	var s := Game.state
	hero.apply_look(s.appearance, s.equipped["weapon"], _grade(s.equipped["armor"]))


static func _grade(rank: int) -> int:
	return -1 if rank < 0 else Balance.grade_of(rank)


## Where the scene art starts: below the extra sky of a view taller than SCENE_HEIGHT.
func _scene_top() -> float:
	return snappedf(maxf(0.0, size.y - SCENE_HEIGHT), PIXEL_SCALE)


func _ground_y() -> float:
	return _scene_top() + GROUND_ROW * PIXEL_SCALE


func _hero_x() -> float:
	return snappedf(maxf(size.x * 0.26, size.x - AHEAD * PIXEL_SCALE) + (_lag + _rush_lead - _pan) * PIXEL_SCALE, PIXEL_SCALE)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Game.combat.intro > 0.0:
		Game.combat.skip_intro()
		accept_event()


## The camera goes to a Trial monster for its entrance, close enough for its size, and comes back to the knight.
func _sync_camera(delta: float) -> void:
	var c := Game.combat
	if c.intro > 0.0:
		for e in c.enemies:
			if e["trial"]:
				var info: Dictionary = EnemySprite.all()[e["kind"]]
				_reach_out = Combat.INTRO_X + info["body"][0] - info["anchor"]
				var fits: float = CLOSE_UP * _ground_y() / ((info["feet"] - info["top"]) * PIXEL_SCALE)
				_close_up = clampi(floori(fits * 3.0), ZOOMS[0], ZOOMS[1]) / 3.0
	_camera = move_toward(_camera, 1.0 if c.intro > 0.0 else 0.0, delta / CAMERA_TIME)
	var k := smoothstep(0.0, 1.0, _camera)
	_pan = 0.0
	_pan = roundf(k * maxf((_hero_x() - size.x / 2.0) / PIXEL_SCALE + _reach_out, 0.0))
	_zoom = lerpf(1.0, _close_up, k)


## Where the zoom leaves the world's corner: it grows from the middle of the road.
func _zoom_offset() -> Vector2:
	return Vector2(size.x / 2.0, _ground_y()) * (1.0 - _zoom)


## A Trial monster's name comes up as it roars.
func _show_card(rank: int, sparring: bool) -> void:
	for old in _card.get_children():
		old.queue_free()
	var lines := Promotion.monster_card(rank)
	for line in [[lines[0], 44, UITheme.GOLD], [lines[1], 28, UITheme.TEXT], ["Sparring" if sparring else "Trial for " + Promotion.name_of(rank), 22, UITheme.DIM]]:
		if line[0] == "":
			continue
		var l := UITheme.outlined_label(line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card.add_child(l)
	_card.position = Vector2(0, BUTTON_Y + 4)
	_card.size.x = size.x
	_card.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_card, "modulate:a", 1.0, 0.12)


## A roar shakes the road, once for each.
func _sync_roar(e: Dictionary, sprite: EnemySprite) -> bool:
	var on := Game.combat.roaring(e)
	if on and not sprite.get_meta("roaring", false):
		sprite.set_meta("roar_began", _time)
		Sound.play_battle("roar")
		_add_trauma(ROAR_SHAKE)
		if Game.combat.intro > 0.0:
			_show_card(e["rank"], e["spar"])
	sprite.set_meta("roaring", on)
	return on


func _process(delta: float) -> void:
	_time += delta
	var c := Game.combat
	var s := Game.state
	_sync_camera(delta)
	if c.intro <= 0.0 and _card.modulate.a > 0.0:
		_card.modulate.a = maxf(_card.modulate.a - delta / 0.2, 0.0)
	var alight := not c.hero_burn.is_empty()
	if alight or _was_alight:
		hero.flash(ALIGHT, 0.3 + 0.15 * sin(_time * 18.0) if alight else 0.0)
	_was_alight = alight

	# Hero animation follows what the simulation is doing. A swing always plays to
	# the end, then turns into the run or the ready stance.
	var lunge := 0.0
	hero.modulate.a = 1.0 # Cinder Step hides him while he's fire
	if c.dead_timer > 0.0:
		hero.speed_scale = 1.0
		hero.play("death")
	elif hero.busy():
		hero.then_anim = "run" if c.running else "idle"
		if hero.anim == "attack":
			lunge = sin(clampf(hero.progress(), 0.0, 1.0) * PI) * LUNGE
	elif c.running:
		hero.speed_scale = RUN_ANIM_SCALE * c.run_speed() / Combat.RUN_SPEED
		hero.play("run")
	elif hero.anim != "idle":
		hero.speed_scale = 1.0
		hero.play("idle")
	# The pose scales the knight about his feet.
	hero.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE) * _pose * Vector2(_turn, 1.0)
	hero.position = Vector2(_hero_x() + snappedf(lunge + _dash + _ram - _recoil, 1.0) * PIXEL_SCALE
		- hero.rig.anchor * hero.scale.x, _ground_y() - (FEET_ROW + 1) * hero.scale.y + (2 - roundf(_hop)) * PIXEL_SCALE)
	_sync_feel(delta)

	if c.runs != _run: # a new run (or another stage): clear the road of opened chests
		_run = c.runs
		for chest in _opened:
			chest.queue_free()
		_opened.clear()
		for body in _fallen:
			body.queue_free()
		_fallen.clear()
	_sync_enemies(delta)
	_sync_aura()
	_sync_vigil()
	_sync_recovery()
	_sync_tempo()
	_sync_moon()
	_sync_fire()
	_sync_rush(delta)
	_sync_void(delta)
	_sync_cat(delta)
	if is_visible_in_tree(): # else it would call out unseen, over the camp
		owl.step(delta, Vector2(_hero_x(), _ground_y()), size.x)

	_stage_bar.size = Vector2(StageBar.WIDTH, StageBar.HEIGHT)
	_stage_bar.position = Vector2(roundf((size.x - StageBar.WIDTH) / 2.0), 8)
	_stage_bar.show_progress(s, c)
	_auto.position = size - AutoButton.SIZE - Vector2(8, 8)
	favor_button.position = Vector2(8, size.y - favor_button.size.y - 8.0)
	buffs.size = buffs.get_combined_minimum_size()
	buffs.position = Vector2(size.x - buffs.size.x - 8.0, BUTTON_Y - 4.0)
	_sync_spoils(delta)
	_sync_biome(delta)
	_sync_boss_bar(delta)
	_curtain.color.a = c.fade_alpha()
	queue_redraw()
	_overlay.queue_redraw()


func _sync_enemies(delta := 0.0) -> void:
	var alive := {}
	for e in Game.combat.enemies:
		var id: int = e["id"]
		alive[id] = true
		if e["chest"]:
			_sync_chest(e)
			continue
		var sprite: EnemySprite = _enemy_sprites.get(id)
		if sprite == null:
			sprite = EnemySprite.new()
			sprite.setup(e["kind"])
			_world.add_child(sprite)
			_world.move_child(sprite, hero.get_index()) # behind the hero
			_enemy_sprites[id] = sprite
		# A wave stands and waits for him; bosses and Trial monsters walk while they close in.
		var x: float = e["x"]
		var moving: bool = (e["boss"] or e["trial"]) and absf(x - float(sprite.get_meta("last_x", INF))) > 0.01
		sprite.set_meta("last_x", x)
		if e["trial"]:
			_enter(sprite, Promotion.MONSTERS[e["rank"]][2], x, moving)
		if e["trial"] and _sync_roar(e, sprite): # it rears up as for its special
			var since := _time - float(sprite.get_meta("roar_began"))
			sprite.pose(delta, _time, false, maxf(Combat.SPECIAL_WINDUP - since, EnemySprite.TREMBLE), true)
			sprite.set_meta("lunge", int(_time * 24.0) % 2)
		else:
			sprite.pose(delta, _time + id * 0.37, moving, Game.combat.until_blow(e), Combat.is_special(e))
		var lunge: float = sprite.get_meta("lunge", 0.0) + sprite.get_meta("kb", 0.0)
		_sync_windup(e, sprite)
		if sprite.get_meta("winding", false) and Game.combat.until_blow(e) < EnemySprite.TREMBLE:
			lunge += int(_time * 20.0) % 2
		sprite.stand_at(_hero_x() + (x - lunge) * PIXEL_SCALE, _ground_y())
	for id in _enemy_sprites.keys():
		if not alive.has(id):
			_enemy_sprites[id].queue_free()
			_enemy_sprites.erase(id)
	for body: EnemySprite in _fallen.duplicate(): # the road carries the fallen away
		body.stand_at(_hero_x() + (body.get_meta("fell_at") - Game.combat.distance) * PIXEL_SCALE, _ground_y())
		if body.modulate.a <= 0.0:
			_fallen.erase(body)
			body.queue_free()


## A boss glows as it winds up its special, and growls as it starts.
func _sync_windup(e: Dictionary, sprite: EnemySprite) -> void:
	var on := Game.combat.winding(e)
	var calm := Color.WHITE
	if e["fury"]: # duller while a broken special has hold of it
		calm = Color.WHITE.lerp(FURY_GLOW, 0.35 if e["lifted"] > 0.0 else 0.75 + 0.25 * sin(_time * 5.0))
		sprite.self_modulate = calm
	if on:
		var k := 1.0 - Game.combat.until_blow(e) / Combat.SPECIAL_WINDUP
		sprite.self_modulate = calm.lerp(WIND_GLOW, k * (0.75 + 0.25 * sin(_time * 24.0)))
		if not sprite.get_meta("winding", false):
			Sound.play_battle("boss_windup")
	elif sprite.get_meta("winding", false):
		sprite.self_modulate = calm
	sprite.set_meta("winding", on)


## The lap's treasure chest: it stands on the road, turned toward the knight, and the road brings it in.
func _sync_chest(e: Dictionary) -> void:
	var id: int = e["id"]
	var chest: Sprite2D = _enemy_sprites.get(id)
	if chest == null:
		chest = Sprite2D.new()
		chest.texture = CHEST_TEX
		chest.hframes = 4
		chest.centered = false
		chest.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
		chest.modulate = Color.WHITE.lerp(Biomes.for_stage(Game.state.stage)["light"], 0.4)
		chest.set_meta("base", chest.modulate)
		chest.set_meta("chest", true)
		_world.add_child(chest)
		_world.move_child(chest, hero.get_index())
		_enemy_sprites[id] = chest
	chest.position = Vector2(
		snappedf(_hero_x() + (e["x"] - CHEST_ANCHOR) * PIXEL_SCALE, PIXEL_SCALE),
		_ground_y() - CHEST_FLOOR * PIXEL_SCALE + 2 * PIXEL_SCALE)


## The lid flies open in a burst of light, and coins and an EXP orb fly to the loot tally.
## The open chest stays where it is until the fade.
func _open_chest(e: Dictionary) -> void:
	Sound.play_battle("chest")
	var chest: Sprite2D = _enemy_sprites.get(e["enemy"])
	if chest == null:
		return
	_enemy_sprites.erase(e["enemy"])
	_opened.append(chest)
	var t := chest.create_tween()
	t.tween_method(func(f: float): chest.frame = int(f), 1.0, 3.99, 0.4)
	var at := _enemy_body(chest)
	_drop_coins(at, e["gold"], CHEST_COINS)
	_drop_orb(at, e["exp"])
	_float_text("Treasure!", _enemy_head(chest), UITheme.GOLD, 30)


## A Trial monster on its way in: its entrance, and the road shaking under its feet.
func _enter(sprite: EnemySprite, way: String, x: float, moving: bool) -> void:
	sprite.enter(way, clampf(inverse_lerp(Combat.SPAWN_X, Combat.INTRO_X, x), 0.0, 1.0))
	var step := int(_time * FOOTFALLS)
	if moving and step != sprite.get_meta("step", step) and ENTRANCES[way] > 0.0:
		_add_trauma(ENTRANCES[way])
	sprite.set_meta("step", step)


## Now and then a cat by the road (CatCameo): a chance at the start of each stage
## and every so often while staying on one, until the day has had its cat. The developer cheat makes it every time.
func _sync_cat(delta: float) -> void:
	var cheat := bool(Game.state.settings.get("dev_cats", false))
	if _cat != null:
		_cat.step(delta, Game.combat.distance, _hero_x(), _ground_y(), size.x, PIXEL_SCALE)
		if _cat.gone:
			_cat.queue_free()
			_cat = null
			_cat_wait = 0.0
		return
	_cat_wait += delta
	var stage: int = Game.state.stage
	var roll := false
	if stage != _cat_stage:
		_cat_stage = stage
		roll = true
	elif _cat_wait >= (CatCameo.CHEAT_GAP if cheat else CatCameo.FARM_ROLL):
		roll = true
	if roll:
		_cat_wait = 0.0
		if is_visible_in_tree() and CatCameo.roll(Game.state, Vesper.now()["day"], _cat_rng, CatCameo.CHANCE, cheat): # never unseen
			spawn_cat()


## Puts a cat just off the right edge of the road (a random one, or the given cat and scene).
func spawn_cat(which := "", what := "") -> CatCameo:
	if _cat != null:
		_cat.queue_free()
	_cat = CatCameo.make(_cat_rng, which, what)
	_cat.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	_cat.say = _float_text
	_cat.modulate = Color.WHITE.lerp(Biomes.for_stage(Game.state.stage)["light"], 0.4)
	_cat.world_x = Game.combat.distance + (size.x - _hero_x()) / PIXEL_SCALE + 4
	_world.add_child(_cat)
	_world.move_child(_cat, 0) # behind the knight and the enemies
	_cat.step(0.0, Game.combat.distance, _hero_x(), _ground_y(), size.x, PIXEL_SCALE)
	return _cat


## Shows a looping aura under the hero while any buff skill is active.
func _sync_aura() -> void:
	var buffs := Game.combat.buffs
	_aura.visible = not buffs.is_empty() and Game.combat.dead_timer <= 0.0 and Game.combat.fade_alpha() <= 0.0
	if not _aura.visible:
		return
	var id: String = buffs[buffs.size() - 1]["id"]
	if id != _aura_id:
		_aura_id = id
		_aura.modulate = Color(SkillDB.grade_color(id), 0.85)
	_aura.frame = int(_time * 8.0) % 4
	_aura.position = Vector2(_hero_x() - FX_FRAME / 2.0 * PIXEL_SCALE,
		_ground_y() - (FX_FRAME - 4) * PIXEL_SCALE + 2 * PIXEL_SCALE)


## Sprites hit by the skill cast at events[index]: the skill hits that follow it.
## (Read from the events, not the live enemy list: the target may already be dead.)
func _skill_targets(events: Array, index: int) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for j in range(index + 1, events.size()):
		var ev: Dictionary = events[j]
		if ev["type"] in ["kill", "status", "dash"]:
			continue
		if ev["type"] != "hit" or not ev.get("skill", false):
			break
		var sprite: Node2D = _enemy_sprites.get(ev["enemy"])
		if sprite and not sprite in out:
			out.append(sprite)
	return out


## Plays one pass of an effect sheet centered on `at`, tinted `color`, at `size` x the art scale.
## Sheets are a row of square frames. `seconds` 0 plays it in FX_SECONDS; `delay` waits first.
func _play_fx(kind: String, at: Vector2, color: Color, flip := false, size := 1.0, seconds := 0.0,
		delay := 0.0) -> void:
	var tex: Texture2D = FX_TEX[kind] if FX_TEX.has(kind) else _skill_sheet(kind)
	var frames := tex.get_width() / tex.get_height()
	var fx := Sprite2D.new()
	fx.texture = tex
	fx.hframes = frames
	fx.scale = Vector2(-PIXEL_SCALE if flip else PIXEL_SCALE, PIXEL_SCALE) * size
	fx.position = at
	fx.modulate = color
	fx.visible = delay <= 0.0
	_fx.add_child(fx)
	var t := create_tween()
	if delay > 0.0:
		t.tween_interval(delay)
		t.tween_callback(fx.show)
	t.tween_method(func(f: float): fx.frame = mini(int(f), frames - 1), 0.0, float(frames),
		seconds if seconds > 0.0 else FX_SECONDS)
	t.tween_callback(fx.queue_free)


func _skill_sheet(id: String) -> Texture2D:
	if not _skill_tex.has(id):
		_skill_tex[id] = load(SKILL_FX_DIR % id)
	return _skill_tex[id]


## Plays a skill's own sheet at `at`.
func _play_skill_fx(id: String, at: Vector2, delay := 0.0) -> void:
	var tex := _skill_sheet(id)
	_play_fx(id, at, Color.WHITE, false, 1.0, tex.get_width() / tex.get_height() / SKILL_FX_FPS, delay)


func _hero_mid() -> Vector2:
	return Vector2(_hero_x() + _dash * PIXEL_SCALE, _ground_y() - 30 * PIXEL_SCALE)


## Where a sheet standing on the road under the knight is centered (its ground row is ~90% down).
func _hero_feet(id: String) -> Vector2:
	var h := _skill_sheet(id).get_height()
	return Vector2(_hero_x() + _dash * PIXEL_SCALE, _ground_y() + 2 * PIXEL_SCALE - h * 0.4 * PIXEL_SCALE)


## Plays a skill's effect; `named` (a cast, not a passive's proc) also floats its name and
## puts the knight in a cast pose.
func _show_skill(id: String, targets: Array[Node2D], named := true, note := "") -> void:
	var look: Dictionary = SKILL_FX[id]
	var color := SkillDB.grade_color(id)
	if named:
		_float_name(id, note)
		_cast_pose(id, color)
	if look.has("draw"): # each cut plays the skill's own sheet, and its shake and stop, as it opens
		var w := _skill_sheet(look["draw"]).get_height()
		_play_skill_fx(look["draw"], _hero_mid() + Vector2((w / 2.0 - 8.0) * PIXEL_SCALE, 0))
		return
	match look["at"]:
		"target", "hits":
			if targets.is_empty():
				_play_skill_fx(id, _hero_mid() + Vector2(40 * PIXEL_SCALE, 0))
			elif look["at"] == "target":
				for target in targets:
					_play_skill_fx(id, _enemy_body(target))
			# "hits": each hit plays it as it is read (_on_events).
		"throw":
			_throw(id, _enemy_body(targets[0]) if not targets.is_empty() else _hero_mid() + Vector2(90 * PIXEL_SCALE, 0))
		"feet":
			_play_skill_fx(id, _hero_feet(id))
		"moon":
			_play_skill_fx(id, _moon_mid())
		"hero":
			_play_skill_fx(id, _hero_mid())
		"front":
			var h := _skill_sheet(id).get_height()
			_play_skill_fx(id, _hero_mid() + Vector2((h / 2.0 - 14.0) * PIXEL_SCALE, 0))
	if look.has("shake") and (not targets.is_empty() or look["at"] in ["front", "feet"]):
		_add_trauma(look["shake"])
	if look.has("stop") and not targets.is_empty():
		_hit_stop(look["stop"])


## Void Heart, an innate skill, beats once in his chest as a big hit lands, and never else.
func _beat_heart(id: String) -> void:
	if SkillDB.big_hit(id) and Game.state.skills.has("void_heart"):
		Sound.play_battle("skill_void_heart")
		_play_skill_fx("void_heart", _hero_mid() + Vector2(0, 10 * PIXEL_SCALE))


## Floats a cast skill's name over him, with a `note` after it; names cast together stack.
func _float_name(id: String, note := "") -> void:
	_float_over_him(SkillDB.info(id)["name"] + note, SkillDB.grade_color(id).lightened(0.2), 26)


func _float_over_him(text: String, color: Color, font_size: int) -> void:
	_name_slot = _name_slot + 1 if _time - _name_time < 0.5 else 0
	_name_time = _time
	_float_text(text, Vector2(_hero_x() - 30, _ground_y() - 210 - _name_slot * 30), color, font_size)


## A Form goes off: Echo says that the skill just cast will strike again, and Last Stand has him back on his feet, glowing.
func _show_form(id: String) -> void:
	var color := Techniques.color(id).lightened(0.25)
	match id:
		"echo":
			_float_over_him(Forms.LIST[id]["name"], color, 22)
		"last_stand":
			Sound.play_battle("skill_battle_cry")
			_float_over_him(Forms.LIST[id]["name"] + "!", UITheme.GOLD, 34)
			_play_fx("burst", _hero_mid(), Color(1.0, 0.85, 0.45), false, 1.5)
			_add_trauma(0.5)
			_hit_stop(BREAK_STOP)
			create_tween().tween_method(func(v): hero.flash(Color("ffd870"), v), 0.9, 0.0, 0.9)


## A cast: the knight flashes in the skill's grade color. Skills that don't swing (heals, buffs,
## support) also stretch him up tall and settle him back.
func _cast_pose(id: String, color: Color) -> void:
	create_tween().tween_method(func(v): hero.flash(color.lightened(0.4), v), 0.45, 0.0, 0.25)
	if SkillDB.info(id)["kind"] in ["strike", "aoe"]:
		return
	var t := create_tween()
	t.tween_property(self, "_pose", Vector2(0.88, 1.14), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_pose", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A dash over `ground` art px: the battle has already moved him, so the view stays behind, he darts
## across the screen to his target, and then the view catches up with him.
## A special throws him back: he flies off with the view going after him, so he dips toward the edge for a moment.
func _throw_hero(ground: float) -> void:
	if _dash_tween:
		_dash_tween.kill()
	_lag -= ground
	_dash = ground
	_dash_tween = create_tween().set_parallel()
	_dash_tween.tween_property(self, "_dash", 0.0, FLIGHT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_dash_tween.tween_property(self, "_lag", 0.0, DASH_CATCH_UP).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var high := HOP * minf(ground / Balance.BOSS_THROW[1], 1.0)
	_dash_tween.tween_method(func(k: float): _hop = sin(k * PI) * high, 0.0, 1.0, FLIGHT)
	_dash_tween.chain().tween_callback(func(): _play_fx("spark", Vector2(_hero_x(), _ground_y()), Color(0.75, 0.68, 0.6, 0.9)))


## The bar of the boss or Trial monster he's fighting.
func _sync_boss_bar(delta: float) -> void:
	var c := Game.combat
	var foe := {}
	for e in c.enemies:
		if e["boss"] or e["trial"]:
			foe = e
	_boss_bar.visible = not foe.is_empty() and c.intro <= 0.0 and _card.modulate.a <= 0.0
	if foe.is_empty():
		return
	_boss_bar.position = Vector2(roundf((size.x - BossBar.BAR.x) / 2.0), BUTTON_Y)
	if foe["trial"]:
		_boss_bar.show_fight(foe, Promotion.monster_name(foe["rank"]), c.trial_timer, Promotion.TRIAL_TIME, delta,
			Promotion.TWISTS.get(foe["kind"], {}).get("text", "") if foe["fury"] else "", foe["lifted"] > 0.0)
	else:
		_boss_bar.show_fight(foe, String(foe["kind"]).capitalize(), c.boss_timer, Balance.BOSS_TIME, delta)


## Alistair brings what he earned while away once there's a quiet stretch of road on screen to see it.
func _sync_spoils(delta: float) -> void:
	var c := Game.combat
	spoils.fighting = c.boss_active or c.trial_active or c.intro > 0.0
	spoils.place(size.x, _ground_y() - HEADS)
	if not is_visible_in_tree():
		return
	if spoils.arriving and spoils.visible and not courier.is_out() and get_viewport().get_embedded_subwindows().is_empty():
		courier.bring(spoils)
	courier.step(delta, size.x, Vector2(_hero_x(), _ground_y()), spoils.fighting)
	spoils.step(delta)


## A boss's special on its way: a ring closes on the boss, and the blow falls as it shuts.
func _draw_windup(e: Dictionary, sprite: Node2D) -> void:
	var k := 1.0 - Game.combat.until_blow(e) / Combat.SPECIAL_WINDUP
	var radius := lerpf(RING[0], RING[1], k)
	var color := UITheme.GOLD.lerp(Color("ff4a30"), k)
	color.a = minf(k * 6.0, 1.0)
	var middle := _enemy_body(sprite)
	var dots := int(TAU * radius)
	for i in dots:
		if k < 0.6 and i % 3 == 2: # broken at first, whole as it closes
			continue
		var at := Vector2.from_angle(TAU * i / dots) * radius
		_overlay.draw_rect(Rect2((middle + at.round() * PIXEL_SCALE).snapped(Vector2.ONE * PIXEL_SCALE), Vector2.ONE * PIXEL_SCALE * (2 if k > 0.75 else 1)), color)


func _dash_forward(ground: float) -> void:
	hero.thrust(DASH_TIME)
	if ground <= 0.0:
		return
	if _dash_tween:
		_dash_tween.kill()
	_lag += ground
	_dash = -ground
	_dash_tween = create_tween()
	_dash_tween.tween_property(self, "_dash", 0.0, DASH_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_dash_tween.tween_property(self, "_lag", 0.0, DASH_CATCH_UP).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## A skill's sheet, turning over as it flies from the knight's hand to `to`.
func _throw(id: String, to: Vector2) -> void:
	var tex := _skill_sheet(id)
	var fx := Sprite2D.new()
	fx.texture = tex
	fx.hframes = tex.get_width() / tex.get_height()
	fx.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	var from := _hero_mid() + Vector2(14 * PIXEL_SCALE, 0)
	fx.position = from
	_fx.add_child(fx)
	var t := create_tween()
	t.tween_method(func(k: float):
		fx.position = from.lerp(to, k).snapped(Vector2(PIXEL_SCALE, PIXEL_SCALE))
		fx.frame = mini(int(k * fx.hframes), fx.hframes - 1), 0.0, 1.0, THROW_TIME)
	t.tween_callback(fx.queue_free)


## A knocked-back enemy slides out to where it now stands, kicking up dust.
func _knock_back(sprite: Node2D, dist: float) -> void:
	sprite.set_meta("kb", dist)
	var t := sprite.create_tween()
	t.tween_method(func(v: float): sprite.set_meta("kb", v), dist, 0.0, KNOCKBACK_SLIDE) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_play_fx("spark", Vector2(_enemy_body(sprite).x, _ground_y()), Color(0.75, 0.68, 0.6, 0.9))


func _add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


## Freezes the battle for `seconds` (real time) by slowing the whole game to STOP_SCALE.
func _hit_stop(seconds: float) -> void:
	if seconds <= 0.0 or not is_visible_in_tree():
		return # nothing to feel, and the pages would stutter
	_stop_left = maxf(_stop_left, seconds)
	Engine.time_scale = STOP_SCALE


## Runs the hit-stop and the screen shake on real time (delta is slowed during a stop). A stop
## begins partway through a frame (from Game's events), and that frame's delta was measured at
## the speed before it, so real time divides by the speed the frame started at.
func _sync_feel(delta: float) -> void:
	var real := delta / _frame_scale if _frame_scale > 0.0 else delta
	if _stop_left > 0.0:
		_stop_left -= real
		if _stop_left <= 0.0:
			Engine.time_scale = 1.0
	_real_time += real
	_trauma = maxf(_trauma - SHAKE_DECAY * real, 0.0)
	var k := _trauma * _trauma * SHAKE_PX
	_shake = Vector2(sin(_real_time * 61.0), sin(_real_time * 47.0 + 1.3)) * k
	_shake = _shake.snapped(Vector2(PIXEL_SCALE, PIXEL_SCALE)) if k > 0.0 else Vector2.ZERO
	_world.position = _shake + _zoom_offset()
	_world.scale = Vector2.ONE * _zoom
	_fx.position = _shake
	_overlay.position = _shake + _zoom_offset()
	_overlay.scale = Vector2.ONE * _zoom
	_frame_scale = Engine.time_scale


func _exit_tree() -> void:
	if _stop_left > 0.0:
		_stop_left = 0.0
		Engine.time_scale = 1.0


## A skill's looping sheet under the knight, hidden until it's needed.
func _loop_under_hero(id: String) -> Sprite2D:
	var loop := Sprite2D.new()
	loop.texture = _skill_sheet(id)
	loop.hframes = loop.texture.get_width() / loop.texture.get_height()
	loop.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	loop.visible = false
	_world.add_child(loop)
	_world.move_child(loop, 0)
	return loop


## Motes of green light rise around him while Second Wind goes on healing.
func _sync_recovery() -> void:
	var c := Game.combat
	_recovery.visible = c.recover_time > 0.0 and c.dead_timer <= 0.0 and c.fade_alpha() <= 0.0
	_recovery.frame = int(_time * 8.0) % _recovery.hframes
	_recovery.position = _hero_feet("recovery")


## Strokes of light keep time beside him while he's at full tempo.
func _sync_tempo() -> void:
	var c := Game.combat
	_tempo.visible = c.stacks.has("battle_tempo") and c.full_tempo("battle_tempo") and c.dead_timer <= 0.0 \
		and c.fade_alpha() <= 0.0
	_tempo.frame = int(_time * 12.0) % _tempo.hframes
	_tempo.position = _hero_feet("full_tempo")


func _moon_mid() -> Vector2:
	return (_hero_mid() + MOON_AT * PIXEL_SCALE).snapped(Vector2(PIXEL_SCALE, PIXEL_SCALE))


## Full Moon's moon waxes with each skill he casts, and breathes light once it's full.
func _sync_moon() -> void:
	var c := Game.combat
	var filled: int = c.stacks.get("full_moon", 0)
	_moon.visible = filled > 0 and c.dead_timer <= 0.0 and c.fade_alpha() <= 0.0
	if not _moon.visible:
		return
	_moon.frame = filled - 1 if not c.full_moon("full_moon") else 3 + [0, 1, 2, 1][int(_time * 5.0) % 4]
	_moon.position = _moon_mid()


## Ember Wave runs along the road and dies down at its end; and his blade glows with Cinderbrand's heat, white and
## breathing once it has all of it.
func _sync_fire() -> void:
	var c := Game.combat
	_wave.visible = not c.wave.is_empty() and c.dead_timer <= 0.0 and c.fade_alpha() <= 0.0
	if _wave.visible:
		var x: float = c.wave["x"]
		var left := 1.0 - x / Combat.reach_px(SkillDB.reach(c.wave["id"]))
		_wave.frame = int(_time * SKILL_FX_FPS) % _wave.hframes
		_wave.modulate.a = clampf(left * 5.0, 0.0, 1.0)
		_wave.position = Vector2(_hero_x() + snappedf(x - ROLL_FRONT, 1.0) * PIXEL_SCALE, _hero_feet(ROLL).y)
	var heat := c.heat("cinderbrand") if c.stacks.has("cinderbrand") else 0.0
	hero.heat(heat * 0.75 if heat < 1.0 else 0.92 + 0.08 * sin(_time * 5.0))


## A charge: he leans into it (or is a streak of embers) and gets ahead of the view; once he has stopped, its blow goes on alone.
func _sync_rush(delta: float) -> void:
	var c := Game.combat
	var on := not c.rush.is_empty() and c.dead_timer <= 0.0 and c.fade_alpha() <= 0.0
	var carried := on and c.rushing()
	_rush_lead = move_toward(_rush_lead, RUSH_LEAD if carried else 0.0, (RUSH_LEAD_SPEED if carried else RUSH_BACK_SPEED) * delta)
	_rush.visible = on
	if carried and c.rush["id"] == "cinder_step":
		hero.modulate.a = 0.0 # nothing left of him but fire
	elif carried:
		hero.ram(0.08)
	if not on:
		return
	var id: String = RUSH[c.rush["id"]]
	_rush.texture = _skill_sheet(id)
	_rush.hframes = _rush.texture.get_width() / _rush.texture.get_height()
	_rush.frame = int(_time * SKILL_FX_FPS) % _rush.hframes
	_rush.position = _hero_feet(id) + Vector2(0.0 if carried else snappedf(c.rush["ahead"] + RUSH_BLOW, 1.0) * PIXEL_SCALE, 0)


## Void Rend's tear hangs where it was cut, and Black Sun over the road, falling at the end, with the background dark
## behind the fighters while it's up.
func _sync_void(delta: float) -> void:
	var c := Game.combat
	var on := c.dead_timer <= 0.0 and c.fade_alpha() <= 0.0
	_tear.visible = on and not c.tear.is_empty() and c.tear["time"] < SkillDB.effect(c.tear["id"])["time"] - 0.2 # the cut's own sheet opens it
	if _tear.visible:
		_tear.frame = int(_time * 10.0) % _tear.hframes
		var cut: Node2D = _enemy_sprites.get(c.tear["enemy"])
		_tear.position = _enemy_body(cut) if cut else Vector2(_hero_x() + snappedf(c.tear["x"], 1.0) * PIXEL_SCALE, _hero_mid().y)
	_sun.visible = on and not c.sun.is_empty()
	_dark = move_toward(_dark, 1.0 if _sun.visible else 0.0, DARK_SPEED * delta)
	if _sun.visible:
		var up: float = SkillDB.info(c.sun["id"])["pulls"] - c.sun["time"]
		var f := int(up * SKILL_FX_FPS)
		_sun.frame = f if f < SUN_OPENS else SUN_OPENS + (f - SUN_OPENS) % (_sun.hframes - SUN_OPENS)
		_place_sun()
		_sun.position = _sun_high.lerp(_sun_low, pow(clampf(1.0 - c.sun["time"] / SUN_DROP, 0.0, 1.0), 2.0)).snapped(Vector2.ONE * PIXEL_SCALE)


## Where the sun hangs and where it falls: over the enemies it bunches up, or over the head of a boss or Trial monster
## and onto its body, as high as the bar at the top leaves room for.
func _place_sun() -> void:
	_sun_high = Vector2(_hero_x() + SUN_AT.x * PIXEL_SCALE, _ground_y() + SUN_AT.y * PIXEL_SCALE)
	_sun_low = Vector2(_sun_high.x, _ground_y() + SUN_LOW * PIXEL_SCALE)
	for e in Game.combat.enemies:
		var sprite: Node2D = _enemy_sprites.get(e["id"])
		if sprite and (e["boss"] or e["trial"]):
			_sun_low = _enemy_body(sprite)
			var top: float = (sprite as EnemySprite).head().y - SUN_CLEAR * PIXEL_SCALE
			_sun_high = Vector2(_sun_low.x, clampf(top, BUTTON_Y + 62 + SUN_CLEAR * PIXEL_SCALE, _sun_high.y))


## A slow blow begins: its name floats up and he leans back, weapon raised, for `seconds`. Before a draw
## or a stab he sinks into a low stance instead.
func _raise(id: String, seconds: float) -> void:
	_float_name(id)
	_cast_pose(id, SkillDB.grade_color(id))
	var stabs: bool = SKILL_FX[id].get("move", "") == "stab"
	var low: bool = stabs or SKILL_FX[id].has("draw")
	if low:
		hero.ram(seconds + 0.1)
	else:
		hero.raise(seconds)
	create_tween().tween_property(self, "_ram", STAB_LEAN if stabs else STANCE_LEAN if low else RAISE_LEAN, seconds * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The raised weapon comes down, or with `stab` goes straight in, as he steps `step` art px forward.
func _bring_down(step := RAISE_STEP, stab := false) -> void:
	if stab:
		hero.hold(0.2)
	else:
		hero.bring_down()
	var t := create_tween()
	t.tween_property(self, "_ram", step, 0.05).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.12)
	t.tween_property(self, "_ram", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Turns him round `rounds` times on the spot, weapon out.
func _spin(rounds: int) -> void:
	hero.hold(rounds * SPIN_TIME)
	var t := create_tween()
	t.tween_method(func(k: float): _turn = -1.0 if fmod(k, 1.0) >= 0.5 else 1.0, 0.0, float(rounds), rounds * SPIN_TIME)
	t.tween_callback(func(): _turn = 1.0)


## Throws him shoulder first into `target`, which is jolted back and slides home.
func _shoulder_charge(target: Node2D) -> void:
	hero.ram(0.2)
	var t := create_tween()
	t.tween_property(self, "_ram", RAM, 0.06).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.08)
	t.tween_property(self, "_ram", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if target:
		_knock_back(target, -RAM_JOLT)


## Vigil's quiet watch: a ring at the knight's feet that brightens as the blows harden him.
func _sync_vigil() -> void:
	var c := Game.combat
	var share: float = c.stacks.get("vigil", 0) / float(SkillDB.info("vigil")["max"])
	var on: bool = c.dead_timer <= 0.0 and c.fade_alpha() <= 0.0 and share > 0.0
	if on and not _vigil.visible:
		Sound.play_battle("skill_vigil")
	_vigil.visible = on
	if on:
		_vigil.frame = int(_time * 8.0) % _vigil.hframes
		_vigil.position = _hero_feet("vigil")
		_vigil.modulate.a = 0.3 + 0.7 * share


## True if the enemy hit at events[index] dies from it (its kill follows in the same batch).
static func _killed_by(events: Array, index: int) -> bool:
	var id: int = events[index]["enemy"]
	for j in range(index + 1, events.size()):
		var ev: Dictionary = events[j]
		if ev["type"] == "kill" and ev["enemy"] == id:
			return true
		if ev["type"] == "hit" and ev["enemy"] == id:
			return false
	return false


func _on_events(events: Array) -> void:
	_cast_id = ""
	for i in events.size():
		var e: Dictionary = events[i]
		match e["type"]:
			"swing":
				hero.swing(e["windup"])
				if Game.combat.buffs.any(func(b): return b["id"] == "frenzy"):
					var h := _skill_sheet("frenzy_swing").get_height()
					_play_skill_fx("frenzy_swing", _hero_mid() + Vector2((h / 2.0 - 18.0) * PIXEL_SCALE, 2 * PIXEL_SCALE), e["windup"])
			"hit":
				var sprite: Node2D = _enemy_sprites.get(e["enemy"])
				var skill: bool = e.get("skill", false)
				var dot: String = e.get("dot", "")
				if e.has("form"): # a second strike (Echo), or what was left of a blow (Follow-Through)
					if sprite and not _killed_by(events, i):
						var tint := Techniques.color(e["form"])
						_flash_enemy(sprite)
						_play_fx("spark", _enemy_body(sprite), tint, false, 1.5)
						_float_text(Stats.short(e["dmg"]) + ("!" if e["crit"] else ""), _enemy_head(sprite) + Vector2(24, -20), tint.lightened(0.3), 26)
					continue
				if dot != "":
					if sprite and not _killed_by(events, i):
						_dot_tick(sprite, dot, e["dmg"])
					continue
				if not skill:
					_cast_id = ""
					Sound.play_battle("crit" if e["crit"] else "hit")
					if hero.is_heavy():
						_trauma = maxf(_trauma, HEAVY_SHAKE)
				if e.has("cut"): # one cut of a draw, as it opens
					_cast_id = e["id"]
					_cast_hit = e["cut"]
					_open_cut(e, sprite)
				if e.has("wave") or e.has("rush"): # the wave or the charge gets to one more enemy
					_cast_id = e["id"]
					if sprite:
						_play_skill_fx(_cast_id, _enemy_body(sprite))
					if e.get("wave", 0) == 1 or e.get("rush", 0) == 1:
						_beat_heart(_cast_id)
						_add_trauma(SKILL_FX[_cast_id]["shake"])
						_hit_stop(SKILL_FX[_cast_id].get("stop", 0.0))
				var delay := 0.0
				var spread := Vector2.ZERO
				if skill and _cast_id != "":
					if SKILL_FX[_cast_id]["at"] == "hits" and sprite:
						delay = 0.0 if e.has("cut") else _cast_hit * HIT_GAP
						spread = Vector2((_cast_hit % 3 - 1) * 26, -(_cast_hit % 4) * 12)
						if not e.has("cut"):
							_play_skill_fx(_cast_id, _enemy_body(sprite), delay)
					elif SKILL_FX[_cast_id]["at"] == "throw":
						delay = THROW_TIME
					elif e.has("round"):
						delay = e["round"] * SPIN_TIME
						spread = Vector2((int(e["round"]) % 2) * 26 - 13, -int(e["round"]) * 14)
					elif e.has("bunched"): # they stand so close that their numbers would cover each other
						spread = Vector2(int(e["bunched"]) * 20, -int(e["bunched"]) * 26)
					_cast_hit += 1
				if sprite and not _killed_by(events, i): # a kill shows the death burst and the loot instead
					_flash_enemy(sprite)
					var opening: bool = e.get("opening", false) # the swing after a parry
					if not skill:
						_play_fx("spark", _enemy_body(sprite) - Vector2(8 * PIXEL_SCALE, 0),
							SkillDB.grade_color("riposte").lightened(0.5) if opening else HIT_SPARK, false, 1.5 if opening else 1.0)
					var crit: bool = e["crit"]
					var burst: bool = e.get("burst", false) or e.get("blast", false) # an ember going off, or Cinder Step's fire
					var shut: bool = e.get("low", false) # a tear closing on one low on HP
					var color := UITheme.GOLD if crit else (DOT_COLOR["burn"] if burst else UITheme.CYAN if skill else Color.WHITE)
					_float_text(Stats.short(e["dmg"]) + ("!" if crit else ""), _enemy_head(sprite) + spread,
						color, 42 if shut else 34 if crit or burst or e.has("collapse") else 26, delay)
			"kill":
				Sound.play_battle("kill")
				if e.get("boss", false):
					Sound.play_battle("coin")
				var sprite: Node2D = _enemy_sprites.get(e["enemy"])
				if sprite and _cast_id != "" and sprite is EnemySprite and sprite.info["boss"]:
					_hit_stop(BOSS_HIT_STOP) # a skill fells a boss or the Trial monster
					_add_trauma(0.6)
				if sprite:
					_enemy_sprites.erase(e["enemy"])
					if e["gold"] > 0.0:
						_drop_coins(_enemy_body(sprite), e["gold"], 4 if e.get("boss", false) else 1)
					if e.get("exp", 0.0) > 0.0:
						_drop_orb(_enemy_body(sprite), e["exp"])
					_die(sprite, sprite is EnemySprite and sprite.info["boss"])
			"hero_hit":
				var attacker: Node2D = _enemy_sprites.get(e["enemy"])
				if attacker is EnemySprite:
					attacker.struck(e.get("special", false))
					_enemy_lunge(attacker)
					if e.get("special", false):
						_add_trauma(SPECIAL_SHAKE)
				if e.get("parried", false): # turned aside: he thrusts back instead of rocking from it
					hero.thrust(SKILL_WINDUP)
				else:
					_knock_back_hero()
					if not Game.combat.running:
						hero.react("hit")
					Sound.play_battle("hero_hit")
					hero.flash(Color("ff3030"), 0.6)
					create_tween().tween_method(func(v): hero.flash(Color("ff3030"), v), 0.6, 0.0, 0.25)
				_float_text("-" + Stats.short(e["dmg"]), Vector2(_hero_x(), _ground_y() - 150), Color("ff6060"), 24)
			"form":
				_show_form(e["id"])
			"thrown":
				Sound.play_battle("boss_throw")
				_throw_hero(e["ground"])
			"break":
				var broken: EnemySprite = _enemy_sprites.get(e["enemy"])
				Sound.play_battle("boss_break")
				_add_trauma(0.4)
				_hit_stop(BREAK_STOP)
				if broken:
					_play_fx("burst", _enemy_body(broken), Color(1.0, 0.85, 0.45))
					_knock_back(broken, -RAM_JOLT)
					_float_text("Broken!", _enemy_head(broken) - Vector2(16, 44), UITheme.GOLD, 32) # over the numbers
			"chest_opened":
				_open_chest(e)
			"hero_died":
				Sound.play_battle("hero_died")
				_banner("Defeated...", Color("ff6060"))
			"boss_spawned":
				Sound.play_battle("boss")
				_banner("BOSS APPROACHES", Color("ff6060"))
			"boss_failed":
				Sound.play_battle("boss_failed")
				_banner("The boss escaped" if e["reason"] == "time" else "Defeated by the boss", Color("ff8a80"))
			"skill":
				var id: String = e["id"]
				Sound.play_battle("skill_" + id)
				_cast_id = id
				_cast_hit = 0
				var passive: bool = e.get("passive", false) # rides on a swing or a blow taken
				var raised: bool = e.get("raised", false) # its name floated up when he raised it
				if raised:
					var stab: bool = SKILL_FX[id].get("move", "") == "stab"
					_bring_down(STAB_STEP if stab else DRAW_STEP if SKILL_FX[id].has("draw") else RAISE_STEP, stab)
				elif SkillDB.info(id).has("pulls"): # he lifts his weapon to the sun he calls
					hero.raise(Combat.SUN_LIFT - 0.1)
				elif SkillDB.info(id).has("rush"): # he runs into them (_sync_rush)
					pass
				elif not passive and SkillDB.info(id)["kind"] in ["strike", "aoe"] and hero.anim != "attack" \
						and Game.combat.dead_timer <= 0.0:
					hero.swing(SKILL_WINDUP)
				elif not passive and not Game.combat.running and Game.combat.dead_timer <= 0.0:
					hero.react("cast")
				var targets := _skill_targets(events, i)
				if e.get("moonlit", false): # the moon's light goes into this one
					_play_skill_fx("full_moon", _enemy_body(targets[0]) if not targets.is_empty() else _hero_mid())
				match SKILL_FX[id].get("move", ""):
					"spin": _spin(SkillDB.info(id)["hits"])
					"ram": _shoulder_charge(targets[0] if not targets.is_empty() else null)
				if not SKILL_FX[id].has("draw") and not SKILL_FX[id]["at"] in ["road", "way", "sky"] \
						and SkillDB.effect(id).get("kind", "") != "collapse": # those land later
					_beat_heart(id)
				_show_skill(id, targets, not passive and not raised, " +%d%%" % roundi(e["value"] * 100.0) if e.has("value") else "")
			"collapse":
				_cast_id = e["id"]
				Sound.play_battle("void_close")
				var sprite: Node2D = _enemy_sprites.get(e["enemy"])
				var low := false
				if i + 1 < events.size():
					low = events[i + 1].get("low", false)
				var at := _enemy_body(sprite) if sprite else Vector2(_hero_x() + e["x"] * PIXEL_SCALE, _hero_mid().y)
				var tex := _skill_sheet(TEAR_SHUT)
				_play_fx(TEAR_SHUT, at, Color.WHITE, false, TEAR_LOW if low else 1.0, tex.get_width() / tex.get_height() / SKILL_FX_FPS)
				if sprite:
					_beat_heart(e["id"])
					_add_trauma(TEAR_SHAKE)
					_hit_stop(TEAR_STOP)
			"sunfall":
				_cast_id = e["id"]
				Sound.play_battle("sun_fall")
				_play_skill_fx(e["id"], _sun_low)
				if not e["enemies"].is_empty():
					_beat_heart(e["id"])
					_add_trauma(SUN_SHAKE)
					_hit_stop(SUN_STOP)
			"cinders":
				_cast_id = e["id"]
				Sound.play_battle(BURST)
				_play_skill_fx(BURST, _hero_feet(BURST) + Vector2(18 * PIXEL_SCALE, 0))
				_add_trauma(0.45)
				_hit_stop(0.05)
			"ember":
				_cast_id = "heartfire"
				Sound.play_battle("ember_burst")
				var sprite: Node2D = _enemy_sprites.get(e["enemy"])
				if sprite:
					_play_skill_fx("ember_burst", _enemy_body(sprite))
				_add_trauma(0.4)
				_hit_stop(0.05)
			"status":
				var sprite: Node2D = _enemy_sprites.get(e["enemy"])
				if sprite and e["status"] == "knockback":
					var eff: Dictionary = SkillDB.effect(_cast_id) if _cast_id != "" else {}
					_knock_back(sprite, eff.get("dist", 0.0))
				elif sprite and e["status"] == "flinch":
					_knock_back(sprite, -FLINCH)
				# Bleed, burn, stun and armor break show as markers over the enemy (_draw_overlay).
			"raise":
				_raise(e["id"], e["time"])
			"dash":
				_dash_forward(e["ground"])
			"heal":
				if e.get("quiet", false): # one per crit, or a second of recovery: summed into one number
					if _heal_sum <= 0.0:
						get_tree().create_timer(HEAL_SUM_WAIT).timeout.connect(_float_heal_sum)
					_heal_sum += e["amount"]
				else:
					Sound.play_battle("heal")
					_float_text("+" + Stats.short(e["amount"]), Vector2(_hero_x(), _ground_y() - 170), HEAL_COLOR, 28)
			"hp_cost":
				_float_text("-" + Stats.short(e["amount"]), Vector2(_hero_x(), _ground_y() - 150), Color("ff6060"), 24)
			"trial_spawned":
				Sound.play_battle("trial")
				_loot.clear() # the trial timer takes its place
			"fury":
				var furious: EnemySprite = _enemy_sprites.get(e["enemy"])
				if furious:
					_float_text("Furious!", _enemy_head(furious) - Vector2(16, 44), Color("ff6a50"), 34)
			"twist":
				var twister: Node2D = _enemy_sprites.get(e["enemy"])
				if twister:
					_float_text(TWIST_WORDS[e["kind"]], _enemy_head(twister) - Vector2(16, 44), Color("ff9a60"), 28)
			"trial_failed":
				Sound.play_battle("trial_failed")
				_banner("Trial lost: out of time" if e["reason"] == "time" else "Trial lost", Color("ff8a80"))
			"promoted":
				Sound.play_battle("promoted")
			"level_up":
				# A violet glow on the knight; the game shows the "Level N!" banner and plays the sound.
				create_tween().tween_method(func(v): hero.flash(UITheme.EXP.lightened(0.3), v), 0.9, 0.0, 0.6)
				_play_fx("burst", Vector2(_hero_x(), _ground_y() - 30 * PIXEL_SCALE),
					UITheme.EXP.lightened(0.2))
			"stage_clear":
				Sound.play_battle("stage_clear")
				var text := Biomes.place_name(e["stage"])
				var r: Dictionary = e["reward"]
				if not r.is_empty():
					text += "\nFirst clear: " + Game.reward_text(r)
				_banner(text, UITheme.CYAN)


## One cut of a draw opens on `sprite`: a crescent, turned the other way each time, and the last bigger.
func _open_cut(cut: Dictionary, sprite: Node2D) -> void:
	if not sprite:
		return
	var id: String = cut["id"]
	var last: bool = cut["last"]
	var tex := _skill_sheet(id)
	_play_fx(id, _enemy_body(sprite), Color.WHITE, int(cut["cut"]) % 2 == 1, 1.5 if last else 1.0,
		tex.get_width() / tex.get_height() / SKILL_FX_FPS)
	if last:
		_beat_heart(id)
		_add_trauma(SKILL_FX[id]["shake"])
		_hit_stop(SKILL_FX[id]["stop"])


## A bleed or burn tick: a small number in its color and a tint on the enemy, no flash or sound.
func _dot_tick(sprite: Node2D, dot: String, dmg: float) -> void:
	var color: Color = DOT_COLOR.get(dot, Color.WHITE)
	_float_text(Stats.short(dmg), _enemy_head(sprite) + Vector2(randf_range(-14, 14), 10), color, 20)
	if sprite is Sprite2D:
		sprite.modulate = sprite.get_meta("base") * Color(1.0, 0.75, 0.7).lerp(color, 0.5) * 1.4
		_settle(sprite, 0.2)


func _float_heal_sum() -> void:
	if _heal_sum > 0.0:
		_float_text("+" + Stats.short(_heal_sum), Vector2(_hero_x(), _ground_y() - 170), HEAL_COLOR, 28)
	_heal_sum = 0.0


## An enemy's blow: a quick lunge at the knight, then a step back to where it stood.
func _enemy_lunge(sprite: Sprite2D) -> void:
	var set_lunge := func(v: float): sprite.set_meta("lunge", v)
	var t := sprite.create_tween() # owned by the sprite, so it stops if the enemy dies mid-lunge
	t.tween_method(set_lunge, 0.0, ENEMY_LUNGE, ENEMY_LUNGE_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(set_lunge, ENEMY_LUNGE, 0.0, ENEMY_LUNGE_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## The knight rocks back a little from a blow.
func _knock_back_hero() -> void:
	var t := create_tween()
	t.tween_property(self, "_recoil", HERO_RECOIL, 0.05).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_recoil", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _enemy_head(sprite: Node2D) -> Vector2:
	if sprite.has_meta("chest"):
		return sprite.position + Vector2(22, 18) * PIXEL_SCALE
	var head := (sprite as EnemySprite).head()
	return Vector2(head.x, maxf(head.y, _ground_y() - NUMBER_ROWS * PIXEL_SCALE))


func _enemy_body(sprite: Node2D) -> Vector2:
	if sprite is EnemySprite:
		return sprite.body()
	return _enemy_head(sprite) + Vector2(0, 22 * PIXEL_SCALE)


func _flash_enemy(sprite: Node2D) -> void:
	sprite.modulate = Color(3, 3, 3)
	_settle(sprite, 0.15)


## A flashed enemy's colors go back to its own. The tween is the sprite's, and is dropped if it falls meanwhile.
func _settle(sprite: Node2D, seconds: float) -> void:
	var t := sprite.create_tween()
	t.tween_property(sprite, "modulate", sprite.get_meta("base"), seconds)
	sprite.set_meta("flash", t)


## Enemies burst into red bits and sparks, and fall where they stood.
func _die(sprite: Node2D, boss := false) -> void:
	_play_fx("death", _enemy_body(sprite), Color.WHITE, false, BOSS_BURST if boss else 1.0)
	if sprite.has_meta("flash"):
		sprite.get_meta("flash").kill()
	sprite.set_meta("fell_at", Game.combat.distance + sprite.get_meta("last_x", 0.0))
	_fallen.append(sprite)
	sprite.fall()


## Coins pop out of a fallen enemy and fly to the loot tally, which adds `gold` when the first lands.
func _drop_coins(at: Vector2, gold: float, count: int) -> void:
	for k in count:
		var coin := Sprite2D.new()
		coin.texture = LootPanel.COIN
		coin.position = at
		_fx.add_child(coin)
		var pop := at + Vector2(randf_range(-40, 40), randf_range(-90, -60))
		var t := create_tween()
		t.tween_property(coin, "position", pop, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(0.05 * k)
		t.tween_property(coin, "position", _loot.target(), 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(coin.queue_free)
		if k == 0:
			t.tween_callback(func(): _loot.add(gold))


## An EXP orb pops out beside the coin and flies to the "+EXP" line of the loot tally.
func _drop_orb(at: Vector2, amount: float) -> void:
	var orb := Sprite2D.new()
	orb.texture = LootPanel.ORB
	orb.scale = Vector2(0.8, 0.8)
	orb.position = at
	_fx.add_child(orb)
	var pop := at + Vector2(randf_range(-50, 30), randf_range(-110, -70))
	var t := create_tween()
	t.tween_property(orb, "position", pop, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(orb, "position", _loot.exp_target(), 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(orb.queue_free)
	t.tween_callback(func(): _loot.add_exp(amount))


func _float_text(text: String, at: Vector2, color: Color, font_size: int, delay := 0.0) -> void:
	var l := UITheme.outlined_label(text, font_size, color)
	l.position = at - Vector2(40, 0)
	_fx.add_child(l)
	if delay > 0.0:
		l.modulate.a = 0.0
	var t := create_tween().set_parallel()
	if delay > 0.0:
		t.tween_property(l, "modulate:a", 1.0, 0.01).set_delay(delay)
	t.tween_property(l, "position:y", at.y - 70, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).set_delay(delay)
	t.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3 + delay)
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
	l.position = Vector2(0, BUTTON_Y + 96 + slot * 46) # under the loot tally
	_fx.add_child(l)
	l.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.2)
	t.tween_interval(1.6)
	t.tween_property(l, "modulate:a", 0.0, 0.4)
	t.tween_callback(func():
		_banner_slots.erase(slot)
		l.queue_free())


func challenge_button() -> Button:
	return _stage_bar.boss_button


## Switches the background when the stage enters a new biome: a cross-fade
## and a banner naming the land (no banner for the first one at startup).
func _sync_biome(delta: float) -> void:
	var b := Biomes.for_stage(Game.state.stage)
	var new_look := Biomes.new_look(Game.state.settings)
	if b["id"] != _biome or new_look != _new_look:
		var first := _biome == ""
		var arrived: bool = b["id"] != _biome
		_new_look = new_look
		_even_pixels(new_look)
		_biome = b["id"]
		_old_layers = _layers
		_layers = Biomes.layers(_biome, _new_look)
		_fade = 1.0 if first else 0.0
		if arrived and not first:
			_banner("Chapter %d · %s" % [Biomes.chapter_of(Game.state.stage), b["name"]], UITheme.GOLD)
	_fade = minf(_fade + delta / BIOME_FADE, 1.0)


## The new lands' art pixels are all one width on any screen, and their far and middle layers glide (see _draw_layer).
func _even_pixels(on: bool) -> void:
	if on and material == null:
		var even := ShaderMaterial.new()
		even.shader = preload("res://scripts/battle/even_pixels.gdshader")
		material = even
	elif not on:
		material = null


func _draw() -> void:
	draw_set_transform(_shake + _zoom_offset(), 0.0, Vector2.ONE * _zoom)
	if _layers.is_empty():
		_layers = Biomes.layers(Biomes.for_stage(Game.state.stage)["id"], Biomes.new_look(Game.state.settings))
	if _fade < 1.0 and not _old_layers.is_empty():
		_draw_biome(_old_layers, 1.0)
	_draw_biome(_layers, _fade if not _old_layers.is_empty() else 1.0)
	_draw_motes(Biomes.for_stage(Game.state.stage)["motes"])
	if _dark > 0.0: # behind the fighters, who are nodes of their own
		draw_rect(Rect2(Vector2.ZERO, size).grow(SHAKE_PX), Color(DARK, DARK.a * _dark))


## Drifting snow, embers, fireflies, dust... worked out from the clock alone,
## so they need no state: each mote has a fixed random start and drifts from it.
func _draw_motes(m: Dictionary) -> void:
	var count: int = m["count"]
	var drift: Vector2 = m["drift"]
	var wobble: float = m["wobble"]
	var flicker: float = m["flicker"]
	var area := Vector2(size.x, _ground_y() + 12 * PIXEL_SCALE)
	for i in count:
		var h := hash(i * 7919 + 17)
		var start := Vector2(float(h % 1000) / 1000.0 * area.x, float((h / 1000) % 1000) / 1000.0 * area.y)
		var speed := 0.6 + float((h / 1000000) % 100) / 125.0
		var phase := float(h % 628) / 100.0
		var p := start + drift * speed * _time
		p.x += sin(_time * 1.3 + phase) * wobble
		p.y += cos(_time * 0.9 + phase * 1.7) * wobble * 0.5
		p = Vector2(fposmod(p.x, area.x), fposmod(p.y, area.y))
		var c: Color = m["color"]
		c.a = 1.0 - flicker * (0.5 + 0.5 * sin(_time * 3.0 + phase * 3.0))
		var px := float(PIXEL_SCALE) * (2.0 if i % 5 == 0 else 1.0)
		draw_rect(Rect2(p.snapped(Vector2(PIXEL_SCALE, PIXEL_SCALE)), Vector2(px, px)), c)


func _draw_biome(layers: Dictionary, alpha: float) -> void:
	var dist := (Game.combat.distance - _lag - _rush_lead + _pan) * PIXEL_SCALE
	var tint := Color(1, 1, 1, alpha)
	var top := _scene_top()
	if top > 0.0: # the sky's top row carries on up
		draw_rect(Rect2(0, 0, size.x, top + PIXEL_SCALE), _sky_top(layers["sky"]) * tint)
	_draw_layer(layers["sky"], 0.0, top, dist, tint)
	_draw_layer(layers["far"], 0.15, top, dist, tint, _new_look)
	if layers.has("books"):
		FlyingBooks.draw(self, layers["books"], false, top, dist, _time, PIXEL_SCALE, tint)
	_draw_layer(layers["mid"], 0.45, top, dist, tint, _new_look)
	if layers.has("books"):
		FlyingBooks.draw(self, layers["books"], true, top, dist, _time, PIXEL_SCALE, tint)
	_draw_layer(layers["ground"], 1.0, _ground_y(), dist, tint)
	_draw_layer(layers["fog"], 0.8, _ground_y() - 22 * PIXEL_SCALE, dist, tint)


## The color at the top of a sky texture (cached per texture).
func _sky_top(sky: Texture2D) -> Color:
	if not _sky_tops.has(sky):
		_sky_tops[sky] = sky.get_image().get_pixel(0, 0)
	return _sky_tops[sky]


## `glide`: it moves by less than an art pixel at a time. The road doesn't, since the fighters' feet move by whole ones.
func _draw_layer(texture: Texture2D, speed: float, y: float, dist: float, tint := Color.WHITE, glide := false) -> void:
	var w := texture.get_width() * PIXEL_SCALE
	var h := texture.get_height() * PIXEL_SCALE
	var x := -fposmod(dist * speed, w)
	if not glide:
		x = snappedf(x, PIXEL_SCALE)
	while x < size.x:
		draw_texture_rect(texture, Rect2(x, y, w, h), false, tint)
		x += w


## HP bars, drawn above the sprites. (Stage progress is on the stage bar.)
func _draw_overlay() -> void:
	var c := Game.combat
	# Enemy HP bars.
	for e in c.enemies:
		var sprite: Node2D = _enemy_sprites.get(e["id"])
		if sprite == null:
			continue
		if e["trial"] or e["boss"]: # BossBar shows its health
			if c.winding(e):
				_draw_windup(e, sprite)
		elif e["hp"] < e["max_hp"]:
			var head := _enemy_head(sprite)
			_bar(Rect2(head.x - 30, head.y - 16, 60, 7), e["hp"] / e["max_hp"], Color("c0392b"))
		if e.has("ember"): # Heartfire's, growing in its chest
			var ember: Dictionary = e["ember"]
			var grown := clampi(int((1.0 - ember["time"] / ember["full"]) * EMBER_SIZES), 0, EMBER_SIZES - 1)
			var tex := _skill_sheet("ember_glow")
			var side := tex.get_height()
			_overlay.draw_texture_rect_region(tex, Rect2((_enemy_body(sprite) - Vector2.ONE * side * PIXEL_SCALE / 2.0).snapped(Vector2.ONE * PIXEL_SCALE),
				Vector2.ONE * side * PIXEL_SCALE), Rect2((grown * 2 + int(_time * 8.0) % 2) * side, 0, side, side))
		_draw_statuses(e, sprite)
	# Hero HP.
	_bar(Rect2(_hero_mid().x - 36, _ground_y() + 14, 72, 8), c.hero_hp / c.stats["hp"], UITheme.GOOD)


## Markers over an enemy for each status on it now: bleed, burn, stun, armor break.
func _draw_statuses(e: Dictionary, sprite: Node2D) -> void:
	if e["chest"]:
		return
	var on: Array[String] = []
	for kind in STATUS_ORDER:
		var active := false
		match kind:
			"stun": active = e.get("stun", 0.0) > 0.0
			"armor_break": active = e.get("vuln_time", 0.0) > 0.0
			_: active = e.get("dots", []).any(func(d): return d["kind"] == kind)
		if active:
			on.append(kind)
	var cell := 8 * PIXEL_SCALE
	var head := _enemy_head(sprite)
	var x := head.x - on.size() * (cell + 3) / 2.0
	for kind in on:
		var frame := STATUS_ORDER.find(kind) * 2 + int(_time * 4.0) % 2
		_overlay.draw_texture_rect_region(STATUS_TEX, Rect2(x, head.y - 22 - cell, cell, cell),
			Rect2(frame * 8, 0, 8, 8))
		x += cell + 3


func _bar(r: Rect2, fraction: float, color: Color) -> void:
	_overlay.draw_rect(r.grow(2), Color("0b0c10"))
	_overlay.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(fraction, 0.0, 1.0), r.size.y)), color)

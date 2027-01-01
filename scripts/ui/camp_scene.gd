class_name CampScene
extends Control
## The picture of the camp: the clearing by Vesper's shop, with the fire going, the knight beside it and the land he's
## crossing on the horizon, in the light of the hour (Camp). The layers and where they go are tools/art/camp.py's; each
## wears the camp_light shader, so the fire lights them all alike.
##
## arrive() walks the knight up to the fire; he then sits until the next arrival. While owl_wanted, Alistair (Owl) flies down to
## its perch and stays.

signal book_down ## The book lies by the perch, and Alistair sits over it.
signal seated ## The knight has sat down.

const PX := 3.0 ## Canvas pixels per art pixel, as everywhere.
const WIDTH := 240 ## The camp's own width in art pixels, a phone's; wider screens see more wood at the sides.
const HEIGHT := 363 ## Rows a phone shows, from row 0.
const WOODS := 800 ## The wide layers' width...
const SIDE := 280 ## ...of which this much is left of the camp...
const BELOW := 77 ## ...and below; the rest of a taller screen's rows show more treetops.
const HORIZON := 205
const FAR := Vector2i(320, 137) ## A land's far layer.
const MOON := 47 ## The column of a land's sky at the camp's left edge, so that the moon is between the trees...
const LAND := 15 ## ...and of its far layer.
const SHOP := Rect2(14, 106, 113, 120)
const DOOR := Vector2(70, 72) ## The open doorway, in the shop's picture...
const BOARD := Vector2(60, 43) ## ...and the board with its name.
const ROOM_WIDTH := 19.0 ## The doorway's width, which is all of Vesper's walk behind her counter that shows.
const VESPER_ROW := 8.0 ## Her head's row in it.
const VESPER_WIDTH := 13.0
const VESPER_STOP := 6.0 ## The column she stops at...
const VESPER_STAY := 5.0 ## ...for this long.
const VESPER_PACE := 8.0 ## Art pixels a second.
const VESPER_FIRST := Vector2(4, 12) ## Seconds until she comes by after the camp opens...
const VESPER_AGAIN := Vector2(25, 60) ## ...and between one time and the next.
const NAME := {"day": Color(1, 1, 1), "dusk": Color(0.95, 0.88, 0.82), "night": Color(0.86, 0.78, 0.72)} ## The light on that.
const SPILL := {"day": 0.3, "dusk": 0.45, "night": 0.5} ## How strongly its light falls on the ground.
const FIRE := Vector2(158, 248) ## The flames' middle.
const SEAT := Vector2(74, 202) ## The knight's 64x64 frame as he sits.
const STAND_ROW := 199.0 ## The same frame's row as he walks up...
const FEET := Vector2(28, 55) ## The middle of his shadow in it.
const WALK := 46.0 ## ...from this far to the left...
const WALK_SECONDS := 1.5 ## ...in this time.
const WEAPON := Vector2(70, 256) ## Where his weapon meets the ground, behind him...
const WEAPON_FOOT := Vector2(32, 64) ## ...in its cell...
const WEAPON_COLUMNS := 9 ## ...of a sheet with a cell a rank.
const WEAPON_WARMTH := 0.5 ## The share of the fire's glow it takes, so that its own colors can be told.
const CAT := Vector2(180, 236)
const CAT_FEET := Vector2(191, 258)
const CAT_CHANCE := 0.4
const PERCH := Vector2(217, 257) ## The perch's foot...
const PERCH_FOOT := Vector2(24, 42) ## ...in its picture...
const BRANCH := Vector2(217, 217) ## ...and where the owl's feet are on it.
const OWL_AFTER := 0.7 ## Seconds into the walk before the owl sets off.
const BOOK := Vector2(214, 272) ## The foot of the book Alistair drops, in the grass before the perch...
const BOOK_HELD := 8.0 ## ...how far over the feet of the owl's frame its top is as it's carried...
const BOOK_FALL := 190.0 ## ...and how fast it falls.
const DECOR := {"pumpkin": Vector2(63, 231), "fir": Vector2(124, 236)} ## The feet of a holiday's piece, at its left...
const ROOTS := Vector2(8, 8) ## ...and how much wider and lower its picture is, for the grass at them.
const FIRE_FPS := 9.0
const SPARKS := 9
const FLAKES := 130

const SHADER := preload("res://scripts/ui/camp_light.gdshader")
const ART := "res://assets/sprites/camp/%s.png"
const OWL_ART := "res://assets/sprites/owl/%s.png"
## The light of each hour: on the camp, on the wood behind (far to near), how strong the fire's is, and the haze over the
## land on the horizon with how thick it is.
const LIGHT := {
	"day": {"tint": Color(0.92, 0.96, 0.94), "woods": ["8b9896", "66746d", "46534a"], "glow": 0.08, "haze": "98a1a6", "thick": 0.62},
	"dusk": {"tint": Color(0.80, 0.66, 0.64), "woods": ["7a4a46", "4f3338", "30232a"], "glow": 0.55, "haze": "8a5450", "thick": 0.45},
	"night": {"tint": Color(0.46, 0.50, 0.66), "woods": ["2b2a3c", "1d1f2b", "14161c"], "glow": 1.0, "haze": "000000", "thick": 0.0},
}
const SNOW_NIGHT := {"tint": Color(0.60, 0.65, 0.80), "woods": ["3f5472", "2b3c56", "1c283b"]} ## Snow lights up the night.
const WOODS_GREY := 200.0 / 255.0 ## What the woods' flat color is in their files.
const ON_KNIGHT := {"day": Color(0.97, 0.98, 0.97), "dusk": Color(1.0, 0.86, 0.78), "night": Color(0.98, 0.82, 0.74)}

var knight := SeatedHero.new()
var owl := Owl.new()
var owl_wanted := false ## It's the owl's time of day (CampScreen).
var _owl_wait := 0.0
var _book: Sprite2D
var _book_state := "" ## "", "wanted" (it flies off for it), "carried", "falling" or "down".
var _world := Node2D.new()
var _dark := ColorRect.new() ## The night above the land's own sky.
var _walker := HeroSprite.new()
var _fire: Sprite2D
var _weapon: Sprite2D
var _vesper: Sprite2D
var _vesper_time := 0.0 ## Seconds into her walk past the door; below 0, until it.
var _vesper_leaves_left := false
var _cat: Sprite2D
var _cat_scene := ""
var _air := Node2D.new() ## Sparks and snow.
var _mists: Array[Sprite2D] = []
var _lit := {} ## Name -> the piece's Sprite2D.
var _time := 0.0
var _walk := -1.0 ## Seconds into the walk up, or -1.
var _shown := [] ## What the picture was last built for.
var _snowing := false
var _at := "day"
var _glow := 1.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_rng.randomize()
	_world.scale = Vector2(PX, PX)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dark)
	add_child(_world)
	_piece("sky", Vector2(-SIDE, -100))
	_piece("stars", Vector2(-SIDE, -100))
	_piece("night", Vector2(-FAR.x, HORIZON - FAR.y))
	_piece("far", Vector2(-FAR.x, HORIZON - FAR.y))
	for i in 3:
		_piece("woods_%d" % i, Vector2(-SIDE, -60))
		var mist := _piece("mist_%d" % i, Vector2(-SIDE, HORIZON - 46))
		mist.region_enabled = true
		mist.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_mists.append(mist)
	_piece("ground", Vector2(-SIDE, 180))
	_piece("trees", Vector2(-SIDE, -100))
	_piece("shop", SHOP.position)
	_piece("shop_lit", SHOP.position)
	_piece("doorway", SHOP.position + DOOR)
	_vesper = _piece("vesper", Vector2.ZERO)
	_vesper.region_enabled = true
	_piece("counter", SHOP.position + DOOR)
	_piece("shop_name", SHOP.position + BOARD)
	_piece("tent", Vector2(158, 231 - 61))
	_piece("hem", Vector2(-SIDE, HORIZON - 5))
	_piece("decor", Vector2.ZERO)
	_piece("spill", SHOP.position + DOOR + Vector2(-16, 39))
	for who in ["knight", "cat"]:
		_piece("shade_" + who, Vector2.ZERO).texture = load(ART % ("shade_" + who))
	_lit["shade_cat"].position = CAT_FEET - _lit["shade_cat"].texture.get_size() / 2.0
	_weapon = _piece("weapons", WEAPON - WEAPON_FOOT)
	_weapon.hframes = WEAPON_COLUMNS
	_weapon.vframes = ceili(float(Balance.RANKS) / WEAPON_COLUMNS)
	_fire = _piece("fire", FIRE - Vector2(24, 34))
	_fire.hframes = 8
	_walker.hide_weapon() # it stands by the fire already
	_world.add_child(_walker)
	_world.add_child(knight)
	_cat = _piece("cat", CAT)
	_piece("perch", PERCH - PERCH_FOOT)
	owl.perch = BRANCH
	_light_up("owl", owl)
	_book = _piece("book", Vector2.ZERO)
	_book.texture = load("res://assets/sprites/icons/nav/journal.png") # its own picture in the menu
	_book.visible = false
	_piece("front", Vector2(-SIDE, -100))
	_piece("canopy", Vector2.ZERO)
	_air.draw.connect(_draw_air)
	_world.add_child(_air)
	resized.connect(_place)


func _ready() -> void:
	Game.look_changed.connect(dress)
	dress()
	refresh()
	_sit()


func _piece(piece: String, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.position = at
	_light_up(piece, s)
	return s


## Puts a piece in the scene, in the camp's light.
func _light_up(piece: String, s: Sprite2D) -> void:
	s.material = ShaderMaterial.new()
	s.material.shader = SHADER
	_world.add_child(s)
	_lit[piece] = s


## The knight in what he wears now, and the weapon he has equipped (with none, the first, as in battle).
func dress() -> void:
	var s := Game.state
	var armor: int = s.equipped["armor"]
	var grade := -1 if armor < 0 else Balance.grade_of(armor)
	for hero in [knight, _walker]:
		hero.apply_look(s.appearance, s.equipped["weapon"], grade)
	_weapon.frame = maxi(s.equipped["weapon"], 0)


## Sets the picture for the day, the hour and the land, if any of them changed.
func refresh() -> void:
	var now := Vesper.now()
	var land: String = Biomes.for_stage(Game.state.stage)["id"]
	_at = Camp.time_of(now["hour"])
	_snowing = Camp.snows(now["day"], land)
	var decor := Camp.decoration(now["day"])
	var want := [land, _at, _snowing, decor, Wardrobe.worn(Wardrobe.VESPER_AT_DOOR)]
	if want == _shown:
		return
	_shown = want
	var light: Dictionary = LIGHT[_at].duplicate()
	if _snowing and _at == "night":
		light.merge(SNOW_NIGHT, true)
	_glow = light["glow"]
	var night := _at == "night"
	var snow := "_snow" if _snowing else ""
	_lit["sky"].visible = not night
	_lit["sky"].texture = load(ART % ("sky_dusk" if _at == "dusk" else "sky_day"))
	_lit["stars"].visible = night
	_lit["stars"].texture = load(ART % "stars")
	_lit["night"].visible = night
	_tile(_lit["night"], Camp.night_sky(land), MOON)
	_dark.color = Camp.night_sky(land).get_image().get_pixel(0, 0)
	_tile(_lit["far"], Camp.far_layer(land), LAND)
	_lit["far"].material.set_shader_parameter("haze", Color(Color(light["haze"]), light["thick"]))
	for i in 3:
		_lit["woods_%d" % i].texture = load(ART % ("woods_%d" % i))
		_tint("woods_%d" % i, Color(light["woods"][i]) / WOODS_GREY)
		_mists[i].texture = load(ART % "mist")
		_mists[i].modulate.a = 0.5
		_tint("mist_%d" % i, Color(light["woods"][0]))
	for piece in ["ground", "trees", "shop", "tent", "hem", "front", "weapons"]:
		_lit[piece].texture = load(ART % (piece + snow))
	_lit["perch"].texture = load(OWL_ART % ("perch" + snow))
	_lit["vesper"].texture = Wardrobe.sheet(Wardrobe.VESPER_AT_DOOR)
	for piece in ["shop_lit", "doorway", "counter", "shop_name", "spill", "fire", "canopy"]:
		_lit[piece].texture = load(ART % piece)
	_tint("shop_name", NAME[_at])
	_lit["spill"].modulate.a = SPILL[_at]
	_lit["shop_lit"].visible = _at != "day"
	_lit["decor"].visible = decor != ""
	if decor != "":
		_lit["decor"].texture = load(ART % decor)
		_lit["decor"].position = DECOR[decor] + Vector2(-ROOTS.x, ROOTS.y - _lit["decor"].texture.get_height())
	for piece in ["ground", "trees", "shop", "tent", "hem", "front", "canopy", "cat", "perch", "shade_knight", "shade_cat"]:
		_tint(piece, light["tint"], _glow)
	_tint("book", light["tint"].lerp(Color.WHITE, 0.35), _glow)
	_tint("owl", light["tint"].lerp(Color.WHITE, 0.35), _glow) # a face to talk to
	_tint("weapons", light["tint"].lerp(Color.WHITE, 0.35), _glow * WEAPON_WARMTH)
	_tint("decor", light["tint"].lerp(Color.WHITE, 0.5), _glow) # they carry lights of their own
	for hero in [knight, _walker]:
		hero.light(ON_KNIGHT[_at])


func _tint(piece: String, color: Color, glow := 0.0) -> void:
	_lit[piece].material.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	_lit[piece].material.set_shader_parameter("glow", glow)


## A land's layer, repeated across the widest screen.
static func _tile(sprite: Sprite2D, texture: Texture2D, from: int) -> void:
	sprite.texture = texture
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.region_enabled = true
	sprite.region_rect = Rect2(from, 0, FAR.x * 3, FAR.y)


## Fits the camp to the screen: the phone's part in the middle, and a taller screen's extra rows both below and above.
func _place() -> void:
	var rows := size.y / PX
	var top := minf(rows - HEIGHT, 0.0) + maxf(rows - HEIGHT, 0.0) - minf(maxf(rows - HEIGHT, 0.0) * 0.55, BELOW)
	_world.position = Vector2(roundf((size.x / PX - WIDTH) / 2.0), roundf(top)) * PX
	_lit["canopy"].position = Vector2(-SIDE, -_world.position.y / PX)


## A place in the camp, in this control's pixels.
func at(spot: Vector2) -> Vector2:
	return _world.position + spot * PX


## The knight walks the last steps to the fire, and a cat may have found it first, if the day has had none (CatCameo.roll).
## `owl_here`: Alistair is on its perch already.
func arrive(owl_here := false) -> void:
	refresh()
	_walk = 0.0
	_walker.visible = true
	_walker.speed_scale = 0.65
	_walker.play("run", true)
	knight.visible = false
	if owl_here:
		owl.sit()
	else:
		owl.vanish()
	_owl_wait = OWL_AFTER
	take_book()
	_vesper_time = -_rng.randf_range(VESPER_FIRST.x, VESPER_FIRST.y)
	set_cat(["sit", "sleep", "groom"][_rng.randi() % 3] \
		if CatCameo.roll(Game.state, Vesper.now()["day"], _rng, CAT_CHANCE) else "")
	_step_knight(0.0)


func walking() -> bool:
	return _walk >= 0.0


## Ends the walk at once, and the owl's flight.
func skip() -> void:
	if owl_wanted and not owl.is_sitting():
		owl.sit()
	if _book_state in ["wanted", "carried"]:
		_drop_book()
	if _book_state == "falling":
		_book.position.y = INF # it lies there with the next step
	if walking():
		_sit()


func _sit() -> void:
	_walk = -1.0
	_walker.visible = false
	knight.visible = true
	knight.position = SEAT
	_shade_knight(SEAT)
	seated.emit()


## The cat by the fire: "sit", "sleep", "groom", or "" for none.
func set_cat(scene: String) -> void:
	_cat_scene = scene
	_cat.visible = scene != ""
	_lit["shade_cat"].visible = _cat.visible
	if _cat.visible:
		_cat.texture = CatCameo.TEX[CatCameo.CATS[_rng.randi() % CatCameo.CATS.size()]]
		_cat.hframes = _cat.texture.get_width() / CatCameo.FRAME_W


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_fire.frame = int(_time * FIRE_FPS) % 8
	_step_knight(delta)
	_step_cat()
	_step_vesper(delta)
	_step_owl(delta)
	for i in 3:
		_mists[i].region_rect = Rect2(floorf(_time * (1.5 + i)) + i * 70, 0, WOODS, 52)
	var flicker := _glow * (1.0 + 0.05 * sin(_time * 7.3) * sin(_time * 3.1) + 0.03 * sin(_time * 17.0))
	var origin := get_global_transform_with_canvas() * _world.position
	for piece: String in _lit:
		var m: ShaderMaterial = _lit[piece].material
		m.set_shader_parameter("origin", origin)
		m.set_shader_parameter("pixel", PX)
		if m.get_shader_parameter("glow"):
			m.set_shader_parameter("glow", flicker * (WEAPON_WARMTH if piece == "weapons" else 1.0))
	_air.queue_redraw()


func _step_knight(delta: float) -> void:
	if not walking():
		return
	_walk += delta
	var left := maxf(1.0 - _walk / WALK_SECONDS, 0.0)
	_walker.position = Vector2(roundf(SEAT.x - WALK * left), STAND_ROW)
	_shade_knight(_walker.position)
	if left <= 0.0:
		_sit()


func _shade_knight(frame: Vector2) -> void:
	var shade: Sprite2D = _lit["shade_knight"]
	shade.position = Vector2(frame.x, SEAT.y) + FEET - (shade.texture.get_size() / 2.0).floor()


## The owl comes when it's wanted and leaves when it isn't.
func _step_owl(delta: float) -> void:
	_owl_wait -= delta
	if owl_wanted and owl.is_away() and _owl_wait <= 0.0:
		owl.come()
		if _book_state == "wanted":
			_book_state = "carried"
	elif not owl_wanted and owl.is_sitting():
		owl.leave()
	owl.step(delta)
	_step_book(delta)


## Alistair flies in with the book, going off for it first if it's here, and drops it before its perch.
func bring_book() -> void:
	_book_state = "wanted"
	if owl.is_sitting():
		owl.leave()


func has_book() -> bool:
	return _book_state != ""


## The book is gone from the camp.
func take_book() -> void:
	_book_state = ""
	_book.visible = false


func _drop_book() -> void:
	_book_state = "falling"
	_book.visible = true
	_book.position.x = BOOK.x - _book.texture.get_width() / 2.0


func _step_book(delta: float) -> void:
	var low := BOOK.y - _book.texture.get_height()
	match _book_state:
		"carried":
			_book.visible = true
			_book.modulate.a = owl.modulate.a
			_book.position = (owl.position + Owl.FEET + Vector2(-_book.texture.get_width() / 2.0, -BOOK_HELD)).round()
			if not owl.is_coming():
				_drop_book()
		"falling":
			_book.modulate.a = 1.0
			_book.position.y = minf(_book.position.y + BOOK_FALL * delta, low)
			if _book.position.y >= low and owl.is_sitting():
				_book_state = "down"
				Sound.play("equip")
				book_down.emit()


func has_cat() -> bool:
	return _cat.visible


func _step_cat() -> void:
	match _cat_scene:
		"sit":
			_cat.frame = CatCameo.F["sit_blink" if fmod(_time, 3.4) > 3.15 else "sit"]
		"sleep":
			_cat.frame = CatCameo.F["sleep1" if fmod(_time, 1.8) < 0.9 else "sleep2"]
		"groom":
			var cycle := fmod(_time, 6.0)
			_cat.frame = CatCameo.F["sit" if cycle > 2.5 else ("groom1" if fmod(cycle, 0.5) < 0.25 else "groom2")]


## Vesper goes by behind her counter now and then: in from the right, a look out of the door, and on or back again.
func _step_vesper(delta: float) -> void:
	_vesper_time += delta
	_vesper.visible = _vesper_time >= 0.0
	if not _vesper.visible:
		return
	var come := (ROOM_WIDTH - VESPER_STOP) / VESPER_PACE
	var away := _vesper_time - come - VESPER_STAY
	var x := VESPER_STOP
	var pose := 3 if fmod(_vesper_time - come, 2.6) > 2.4 else 2
	if _vesper_time < come:
		x = ROOM_WIDTH - _vesper_time * VESPER_PACE
	elif away > 0.0:
		x += away * VESPER_PACE * (-1.0 if _vesper_leaves_left else 1.0)
	if _vesper_time < come or away > 0.0:
		pose = int(_vesper_time * 4.0) % 2
	_show_vesper(roundf(x), pose, away > 0.0 and not _vesper_leaves_left)
	if x >= ROOM_WIDTH or x <= -VESPER_WIDTH:
		_vesper_time = -_rng.randf_range(VESPER_AGAIN.x, VESPER_AGAIN.y)
		_vesper_leaves_left = _rng.randf() < 0.5
		_vesper.visible = false


## Only what's inside the doorway shows. `turned`: she faces right.
func _show_vesper(x: float, pose: int, turned: bool) -> void:
	var from := maxf(-x, 0.0)
	var wide := minf(x + VESPER_WIDTH, ROOM_WIDTH) - maxf(x, 0.0)
	_vesper.position = SHOP.position + DOOR + Vector2(maxf(x, 0.0), VESPER_ROW)
	_vesper.flip_h = turned
	_vesper.region_rect = Rect2(pose * VESPER_WIDTH + (VESPER_WIDTH - from - wide if turned else from), 0, maxf(wide, 0.0), _vesper.texture.get_height())


## Sparks over the fire, and falling snow. Each particle's path comes from its number and the time.
func _draw_air() -> void:
	for i in SPARKS:
		var life := fposmod(_time * (0.28 + 0.03 * (i % 4)) + i * 0.37, 1.0)
		var p := FIRE + Vector2((i * 13) % 26 - 13 + sin(_time * 2.0 + i) * 4.0 * life, -14.0 - life * 78.0)
		_air.draw_rect(Rect2(p.round(), Vector2.ONE), Color(0.94, 0.63, 0.27, (1.0 - life) * (0.35 if _at == "day" else 1.0)))
	if _snowing:
		var rows := size.y / PX
		var top := -_world.position.y / PX
		for i in FLAKES:
			var speed := 14.0 + (i % 5) * 4.0
			var y := top + fposmod(i * 47.0 + _time * speed, rows)
			var x := fposmod(i * 83.0 - _time * 5.0 + sin(_time + i) * 4.0, float(WOODS)) - SIDE
			_air.draw_rect(Rect2(Vector2(x, y).round(), Vector2.ONE), Color(0.9, 0.94, 1.0, 0.85 if i % 3 else 0.5))

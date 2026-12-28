class_name FlyingBooks
extends RefCounted
## The books on the wing in the new Sunken Library, worked out from the clock alone, as the motes are. BattleView draws the
## far ones behind the cases and the near ones before them, both behind the fighters. The sheet is from tools/art/forge_lands.py.

const SIDE := 22 ## A frame's, in art px. Row 0 holds the near book's frames, row 1 the far one's.
const FRAMES := 8
const FRAME_TIME := 0.08
const ROUND := 7.68 ## Seconds for one whole round: 12 beats of the covers.
const REPEAT := 320.0 ## Art px after which the flock comes again, as the land's layers do.
const SPEED := {true: 0.35, false: 0.25} ## How fast near and far ones slide by as he runs, against the ground's 1.
## Each flies a flat figure of eight: its middle, how wide and high, where on it it starts (0-1), which way round, its first frame.
const FLOCK := [
	{"near": true, "at": Vector2(62, 58), "reach": Vector2(26, 9), "start": 0.0, "way": 1, "beat": 0},
	{"near": true, "at": Vector2(128, 42), "reach": Vector2(34, 7), "start": 0.45, "way": -1, "beat": 3},
	{"near": true, "at": Vector2(232, 60), "reach": Vector2(30, 8), "start": 0.7, "way": 1, "beat": 5},
	{"near": false, "at": Vector2(180, 74), "reach": Vector2(40, 6), "start": 0.15, "way": 1, "beat": 2},
	{"near": false, "at": Vector2(84, 88), "reach": Vector2(30, 5), "start": 0.6, "way": -1, "beat": 6},
	{"near": false, "at": Vector2(284, 48), "reach": Vector2(26, 6), "start": 0.35, "way": 1, "beat": 4},
]


## The middle of a book at a time, in art px from the sky's top left, before the land slides by.
static func place(book: Dictionary, time: float) -> Vector2:
	var a: float = TAU * (book["start"] + book["way"] * time / ROUND)
	return book["at"] + Vector2(cos(a), sin(2.0 * a)) * book["reach"]


static func frame(book: Dictionary, time: float) -> int:
	return (int(time / FRAME_TIME) + int(book["beat"])) % FRAMES


## `dist`: how far he has come, in screen px. `px`: screen px to an art px.
static func draw(on: Control, sheet: Texture2D, near: bool, top: float, dist: float, time: float, px: float, tint: Color) -> void:
	for book in FLOCK:
		if book["near"] != near:
			continue
		var p := place(book, time)
		var x := fposmod(p.x - dist / px * SPEED[near], REPEAT) - REPEAT # one whole repeat off the left edge, so none pops in
		while (x - SIDE) * px < on.size.x:
			var corner := (Vector2(x, p.y) - Vector2.ONE * SIDE / 2.0).round() * px + Vector2(0, top)
			on.draw_texture_rect_region(sheet, Rect2(corner, Vector2.ONE * SIDE * px),
				Rect2(frame(book, time) * SIDE, 0 if near else SIDE, SIDE, SIDE), tint)
			x += REPEAT

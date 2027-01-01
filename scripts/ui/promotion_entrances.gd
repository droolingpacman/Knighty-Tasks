class_name PromotionEntrances
extends RefCounted
## How each rank's crest makes its entrance on the promotion screen (PromotionScreen plays them), about what its name means.
## Times are on the screen's clock: the old crest is gone at 1.7, and everything is in place at `peak`, when the fanfare plays.
## Places and sizes are in art pixels from the crest's middle: the screen reaches about 60 to the sides, 85 up and 128 down.
##
## peak; tones: its five colors, brightest first; title: the name's color; light: what shines behind it, `glow` how much and `rays`
##   how strong its rays are; burn: how the old crest goes (promotion_burn.gdshader's `way`)
## parts: the rows of its sheet (crests.py; 0 is the halo) and how each comes:
##   at, secs: when, and how long it takes; from: where from; slam: it speeds up till it lands (otherwise it slows down)
##   split: its halves come from both sides, `from` being the left one's
##   sweep: it's drawn into place: "down", "round" or "out"; glow: seconds it takes to cool once there; dark: it's a black shape until then
##   idle: what it does after: "out" (moves off and back the way it came), "flicker"
## open: when its wings or eye open; beat: what they do after, "wings" or "eye"
## hits: [time, place, sparks, shake, sound]; flashes: [time, how bright]; burst: [how many, shapes] at the peak; rings at the peak
## fire, shaft: [from, until, half its width]; core: [from, until, size] of a light that grows in the middle
## bolts: [time, from, to, seconds], `cracks` the same but still; arcs: lightning that plays over it after, a second
## motes: its particles. `from` says where: "box" (`at`, give or take `box`), "edge" (the crest's upper edges), "ring" (they fall in to the
##   middle from `box.x` to `box.y` away), "round" (the head of a sweep, `box.x` from the middle), "orbit", "part" (a row on its way)

const IDLE := INF ## For as long as it stays open.

const IRON := ["fff6d8", "ffd88a", "c0c8d4", "6c7684", "33363f"]
const GOLD := ["fffbe0", "fde07c", "efb83a", "c98620", "5c2e0a"]
const BRONZE := ["fff0c4", "ecbd74", "cd8b42", "a4602a", "48200f"]
const RED := ["ffe0cc", "ff7c66", "d0383a", "981e28", "3a0a12"]
const GREEN := ["f4ffd0", "c8f08c", "7cc46a", "2f7a3e", "0f2f1c"]
const MITHRIL := ["f0ffff", "94ecf2", "4cb4c8", "2b7a90", "0e2c3a"]
const BLUE := ["e8f6ff", "94c8ff", "4f92e4", "2c5fb8", "10204a"]
const VIOLET := ["f6eaff", "c69cff", "9058dc", "6030a8", "210e42"]
const LEAF := ["fffde0", "f8e88c", "dcbc44", "b08c22", "4a340a"]
const STORM := ["f0fbff", "7cc4ff", "2f74e0", "1b3a7c", "0f1830"]
const EMBER := ["fff6c8", "ffd050", "ff9a28", "d8401a", "5a2420"]
const GRAVE := ["eefff0", "86f4b0", "2fa870", "1f5540", "12261e"]
const TEAL := ["f0fffc", "74f4e4", "1fa8a8", "165860", "0e2428"]
const VOID := ["fdeaff", "e07cff", "9a30d8", "4a1a70", "1c0e2c"]
const WHITE := ["ffffff", "f8f9fc", "e2e6f0", "bcc2d8", "56587a"]

static var ALL := {
	1: { # Squire: a plain shield drops, and two hammer blows put the chevron on it.
		"peak": 2.75, "tones": IRON, "title": "d2dee9", "light": "8fa4c0", "glow": 0.45, "rays": 0.0, "burst": [34, ["dot"]], "rings": 1,
		"parts": [
			{"row": 1, "at": 1.75, "secs": 0.35, "from": Vector2(0, -95), "slam": true},
			{"row": 2, "at": 2.4, "secs": 0.0, "glow": 1.3},
		],
		"hits": [[2.1, Vector2(0, 20), 26, 1.2, "skill_shoulder_bash"], [2.4, Vector2(-5, 2), 18, 0.7, "hit"], [2.75, Vector2(5, 2), 22, 0.9, "crit"]],
		"motes": [
			{"from": "edge", "when": [2.75, IDLE], "rate": 5.0, "life": [0.4, 0.8], "star": 1.0},
			{"from": "box", "at": Vector2(0, -20), "box": Vector2(50, 60), "when": [2.75, IDLE], "rate": 7.0, "vel": Vector2(0, 5), "life": [1.5, 3.0], "tones": ["c0c8d4", "6c7684", "4a4e58"], "behind": true},
		]},
	2: { # Sellsword: two blades clash, the buckler lands on them, and the pay comes down.
		"peak": 2.65, "tones": BRONZE, "title": "ecbd74", "light": "c88a40", "glow": 0.5, "rays": 0.0, "burn": 3, "burst": [46, ["coin", "dot"]], "rings": 1,
		"parts": [
			{"row": 1, "at": 1.7, "secs": 0.26, "from": Vector2(72, 72), "slam": true},
			{"row": 2, "at": 1.98, "secs": 0.26, "from": Vector2(-72, 72), "slam": true},
			{"row": 3, "at": 2.38, "secs": 0.27, "from": Vector2(0, -90), "slam": true},
		],
		"hits": [[1.96, Vector2(-8, -8), 8, 0.4, "skill_cleave"], [2.24, Vector2.ZERO, 34, 1.0, "skill_riposte"], [2.65, Vector2.ZERO, 10, 1.3, "skill_shoulder_bash"]],
		"motes": [
			{"from": "box", "at": Vector2(0, -92), "box": Vector2(52, 4), "when": [2.65, IDLE], "rate": 5.0, "vel": Vector2(0, 30), "pull": Vector2(0, 12), "life": [3.0, 4.0], "shape": "coin", "tones": GOLD.slice(0, 4), "behind": true},
			{"from": "edge", "when": [2.65, IDLE], "rate": 4.0, "life": [0.4, 0.8], "star": 1.0},
		]},
	3: { # Vanguard: three spears go up one after the other, and the red cloth is tied round them.
		"peak": 2.85, "tones": RED, "title": "ff8a74", "light": "c03a34", "glow": 0.5, "rays": 0.0, "burst": [44, ["cloth", "dot"]], "rings": 1,
		"parts": [
			{"row": 1, "at": 1.6, "secs": 0.24, "from": Vector2(50, 81), "slam": true},
			{"row": 2, "at": 1.84, "secs": 0.24, "from": Vector2(-50, 81), "slam": true},
			{"row": 3, "at": 2.08, "secs": 0.26, "from": Vector2(0, 95), "slam": true},
			{"row": 4, "at": 2.5, "secs": 0.35, "sweep": "down", "glow": 0.3},
		],
		"hits": [[1.84, Vector2(-18, -18), 12, 0.7, "skill_lunge"], [2.08, Vector2(18, -18), 12, 0.7, "skill_lunge"], [2.34, Vector2(0, -24), 20, 1.3, "skill_heavy_blow"]],
		"motes": [
			{"from": "box", "at": Vector2(0, 16), "box": Vector2(14, 6), "when": [2.85, IDLE], "rate": 5.0, "vel": Vector2(-10, 4), "spread": Vector2(8, 6), "pull": Vector2(0, 5), "life": [1.6, 3.0], "shape": "cloth", "sway": 3.0, "tones": RED.slice(1)},
			{"from": "box", "at": Vector2(0, 100), "box": Vector2(56, 10), "when": [1.6, IDLE], "rate": 8.0, "vel": Vector2(-6, -16), "spread": Vector2(6, 8), "life": [2.0, 3.5], "tones": ["a88a74", "796452", "4a3a32"], "behind": true},
			{"from": "box", "at": Vector2(0, -18), "box": Vector2(20, 5), "when": [2.85, IDLE], "rate": 3.0, "life": [0.4, 0.8], "star": 1.0, "tones": IRON.slice(0, 1)},
		]},
	4: { # Knight: light falls on his shield, the sword comes down it, and the shield takes wing.
		"peak": 3.15, "tones": GREEN, "title": "c8f08c", "light": "ffe49a", "glow": 0.55, "rays": 0.0, "burn": 1, "burst": [60, ["dot", "leaf"]], "rings": 1,
		"open": [2.85, 3.15], "beat": "wings",
		"parts": [
			{"row": 1, "at": 2.85, "secs": 0.0, "glow": 0.5},
			{"row": 2, "at": 1.6, "secs": 0.7, "from": Vector2(0, 70), "glow": 0.0},
			{"row": 3, "at": 2.35, "secs": 0.5, "from": Vector2(0, -110), "slam": true, "glow": 0.6},
		],
		"shaft": [1.9, 3.9, 17.0],
		"hits": [[2.85, Vector2(0, -4), 36, 1.3, "skill_heavy_blow"]],
		"motes": [
			{"from": "box", "at": Vector2(0, -50), "box": Vector2(15, 40), "when": [2.0, 3.6], "rate": 34.0, "vel": Vector2(0, 14), "life": [0.8, 1.6], "tones": GOLD.slice(0, 3)},
			{"from": "box", "at": Vector2(0, 20), "box": Vector2(44, 50), "when": [3.15, IDLE], "rate": 12.0, "vel": Vector2(0, -8), "spread": Vector2(3, 4), "life": [1.2, 2.6], "star": 0.25, "tones": GOLD.slice(0, 4), "behind": true},
			{"from": "box", "at": Vector2(0, -88), "box": Vector2(50, 4), "when": [3.15, IDLE], "rate": 1.6, "vel": Vector2(0, 15), "life": [5.0, 7.0], "shape": "feather", "sway": 5.0, "tones": WHITE, "behind": true},
			{"from": "edge", "when": [3.15, IDLE], "rate": 3.0, "life": [0.4, 0.8], "star": 1.0},
		]},
	5: { # Griffonheart: it stoops out of the sky on folded wings and throws them open.
		"peak": 3.1, "tones": MITHRIL, "title": "94ecf2", "light": "38c8e8", "glow": 0.75, "rays": 0.5, "burn": 3, "burst": [90, ["feather", "dot", "feather"]], "rings": 1,
		"open": [2.72, 3.1], "beat": "wings",
		"parts": [
			{"row": 1, "at": 1.75, "secs": 0.95, "from": Vector2(64, -105), "glow": 0.0},
			{"row": 2, "at": 1.75, "secs": 0.95, "from": Vector2(64, -105), "glow": 0.0},
		],
		"hits": [[1.75, Vector2(40, -60), 0, 0.0, "wings"], [2.72, Vector2.ZERO, 16, 1.2, "skill_second_wind"]],
		"motes": [
			{"from": "box", "at": Vector2(66, -20), "box": Vector2(6, 90), "when": [1.3, 3.0], "rate": 46.0, "vel": Vector2(-190, 55), "spread": Vector2(40, 10), "life": [0.5, 0.8], "shape": "gust", "tones": MITHRIL.slice(1, 4), "behind": true},
			{"from": "part", "row": 2, "box": Vector2(18, 18), "when": [1.75, 2.6], "rate": 40.0, "vel": Vector2(14, -20), "spread": Vector2(10, 10), "life": [0.5, 1.0], "star": 0.2},
			{"from": "box", "at": Vector2(0, -88), "box": Vector2(54, 4), "when": [3.1, IDLE], "rate": 3.4, "vel": Vector2(0, 16), "spread": Vector2(4, 4), "life": [5.0, 7.0], "shape": "feather", "sway": 7.0, "tones": MITHRIL.slice(0, 4), "behind": true},
			{"from": "box", "at": Vector2(66, 0), "box": Vector2(4, 80), "when": [3.1, IDLE], "rate": 5.0, "vel": Vector2(-70, 8), "spread": Vector2(20, 4), "life": [1.6, 2.2], "shape": "gust", "tones": MITHRIL.slice(2), "behind": true},
			{"from": "edge", "when": [3.1, IDLE], "rate": 12.0, "vel": Vector2(-3, -7), "spread": Vector2(4, 4), "life": [0.6, 1.2], "star": 0.3},
		]},
	6: { # Runeblade: the crescents close on the falling sword, and its runes light one by one.
		"peak": 3.3, "tones": BLUE, "title": "94c8ff", "light": "3c78e8", "glow": 0.75, "rays": 0.5, "burn": 1, "burst": [90, ["rune", "dot"]], "rings": 1,
		"parts": [
			{"row": 1, "at": 1.6, "secs": 0.5, "from": Vector2(-66, 0), "split": true, "glow": 0.0},
			{"row": 2, "at": 2.05, "secs": 0.35, "from": Vector2(0, -112), "slam": true},
			{"row": 3, "at": 2.62, "secs": 0.0, "glow": 0.9, "idle": "flicker"},
			{"row": 4, "at": 2.84, "secs": 0.0, "glow": 0.9, "idle": "flicker"},
			{"row": 5, "at": 3.06, "secs": 0.0, "glow": 0.9, "idle": "flicker"},
			{"row": 6, "at": 2.05, "secs": 0.35, "from": Vector2(0, -112), "slam": true},
		],
		"hits": [[2.4, Vector2(0, 10), 36, 1.5, "skill_heavy_blow"], [2.62, Vector2(0, -13), 12, 0.0, "skill_moon_flurry"], [2.84, Vector2(0, -6), 12, 0.0, "skill_moon_flurry"], [3.06, Vector2(0, 1), 12, 0.0, "skill_moon_flurry"]],
		"motes": [
			{"from": "ring", "box": Vector2(34, 60), "when": [2.5, 3.1], "rate": 60.0, "life": [0.4, 0.65], "shape": "rune"},
			{"from": "box", "at": Vector2(0, 26), "box": Vector2(40, 34), "when": [3.3, IDLE], "rate": 8.0, "vel": Vector2(0, -15), "spread": Vector2(2, 5), "life": [1.6, 2.8], "shape": "rune", "behind": true},
			{"from": "edge", "when": [3.3, IDLE], "rate": 16.0, "vel": Vector2(0, -9), "spread": Vector2(3, 4), "life": [0.5, 1.1], "star": 0.2},
		]},
	7: { # Oathsworn: a ring of gold is drawn, the cross closes on it, and a stone seals the oath.
		"peak": 3.3, "tones": BLUE, "title": "d8ecff", "light": "9cccff", "glow": 0.8, "rays": 0.6, "burn": 2, "burst": [100, ["dot"]], "rings": 2,
		"parts": [
			{"row": 1, "at": 1.6, "secs": 0.75, "sweep": "round", "glow": 0.0},
			{"row": 2, "at": 2.35, "secs": 0.3, "from": Vector2(-66, 0), "split": true, "slam": true},
			{"row": 3, "at": 2.6, "secs": 0.34, "from": Vector2(0, -112), "slam": true},
			{"row": 4, "at": 3.3, "secs": 0.0, "glow": 1.0},
		],
		"shaft": [2.7, 4.3, 14.0], "core": [2.95, 3.3, 5.0],
		"hits": [[2.65, Vector2(0, -1), 20, 0.9, "skill_cleave"], [2.94, Vector2(0, -1), 30, 1.4, "skill_heavy_blow"]],
		"motes": [
			{"from": "round", "box": Vector2(18, 0), "at": Vector2(0, -1), "when": [1.6, 2.35], "rate": 110.0, "spread": Vector2(16, 16), "pull": Vector2(0, 30), "life": [0.3, 0.7], "tones": GOLD},
			{"from": "ring", "box": Vector2(30, 56), "when": [2.6, 3.1], "rate": 60.0, "life": [0.4, 0.6]},
			{"from": "box", "at": Vector2(0, 30), "box": Vector2(48, 50), "when": [3.3, IDLE], "rate": 16.0, "vel": Vector2(0, -10), "spread": Vector2(2, 4), "life": [1.4, 2.8], "star": 0.3, "behind": true},
			{"from": "orbit", "box": Vector2(30, 34), "when": [3.3, IDLE], "rate": 9.0, "life": [1.2, 2.0], "tones": GOLD.slice(0, 4)},
		]},
	8: { # Nightwarden: stars come out, the moon fills, a lantern is let down into it and lit.
		"peak": 3.45, "tones": VIOLET, "title": "c69cff", "light": "7a54ff", "glow": 0.85, "rays": 0.35, "burn": 1, "burst": [70, ["dot"]], "rings": 1,
		"parts": [
			{"row": 1, "at": 1.6, "secs": 1.0, "sweep": "round", "glow": 0.3},
			{"row": 2, "at": 2.2, "secs": 1.0, "from": Vector2(0, -105), "glow": 0.0},
			{"row": 3, "at": 3.45, "secs": 0.0, "glow": 0.8, "idle": "flicker"},
			{"row": 4, "at": 2.2, "secs": 1.0, "from": Vector2(0, -105), "glow": 0.0},
		],
		"core": [3.2, 3.45, 4.0],
		"hits": [[1.6, Vector2(0, -22), 0, 0.0, "skill_full_moon"], [3.2, Vector2(0, 8), 6, 0.3, "equip"], [3.45, Vector2.ZERO, 0, 0.0, "skill_moonwell"]],
		"motes": [
			{"from": "box", "box": Vector2(58, 84), "when": [0.5, IDLE], "rate": 16.0, "life": [1.2, 2.6], "star": 0.25, "tones": ["6030a8", "c69cff", "f6eaff", "c69cff", "40307a"], "behind": true},
			{"from": "round", "box": Vector2(20, 0), "when": [1.6, 2.6], "rate": 70.0, "spread": Vector2(8, 8), "life": [0.5, 1.0], "tones": WHITE},
			{"from": "box", "at": Vector2(0, 4), "box": Vector2(44, 46), "when": [3.45, IDLE], "rate": 7.0, "vel": Vector2(0, -4), "spread": Vector2(6, 5), "life": [1.8, 3.4], "shape": "firefly", "sway": 6.0, "tones": ["9058dc", "f6eaff", "fff6b8", "c69cff", "6030a8"]},
		]},
	9: { # Dawnbringer: the sun comes up, and its rays break out.
		"peak": 3.35, "tones": GOLD, "title": "ffd460", "light": "ffae30", "glow": 1.0, "rays": 1.0, "burst": [130, ["dot"]], "rings": 2, "light_row": 6,
		"parts": [
			{"row": 1, "at": 2.86, "secs": 0.16, "from": Vector2(0, 11), "idle": "out"},
			{"row": 2, "at": 2.94, "secs": 0.16, "from": Vector2(8, 8), "split": true, "idle": "out"},
			{"row": 3, "at": 3.02, "secs": 0.16, "from": Vector2(11, 0), "split": true, "idle": "out"},
			{"row": 4, "at": 3.1, "secs": 0.16, "from": Vector2(8, -8), "split": true, "idle": "out"},
			{"row": 5, "at": 3.18, "secs": 0.16, "from": Vector2(0, -11), "idle": "out"},
			{"row": 6, "at": 1.4, "secs": 1.45, "from": Vector2(0, 140), "glow": 0.7, "hot": 1.0},
		],
		"flashes": [[3.35, 0.4]],
		"hits": [[2.86, Vector2.ZERO, 30, 0.8, "sun_fall"]],
		"motes": [
			{"from": "box", "at": Vector2(0, 118), "box": Vector2(58, 8), "when": [1.2, IDLE], "rate": 22.0, "vel": Vector2(0, -34), "spread": Vector2(4, 12), "life": [2.2, 4.2], "star": 0.15, "behind": true},
			{"from": "part", "row": 6, "box": Vector2(13, 6), "when": [1.5, 2.8], "rate": 60.0, "vel": Vector2(0, 30), "spread": Vector2(12, 12), "life": [0.5, 1.1]},
			{"from": "orbit", "box": Vector2(25, 30), "when": [3.35, IDLE], "rate": 14.0, "life": [1.0, 2.0], "star": 0.2},
			{"from": "edge", "when": [3.35, IDLE], "rate": 20.0, "vel": Vector2(0, -12), "spread": Vector2(4, 4), "life": [0.5, 1.1], "star": 0.2},
		]},
	10: { # Champion: the laurel grows up both sides leaf by leaf, then the stone is set.
		"peak": 3.25, "tones": LEAF, "title": "f8e88c", "light": "c878ff", "glow": 0.8, "rays": 0.7, "burn": 2, "burst": [130, ["leaf", "dot", "leaf"]], "rings": 2,
		"parts": [
			{"row": 1, "at": 1.55, "secs": 0.25, "sweep": "out"},
			{"row": 2, "at": 1.8, "secs": 0.1, "from": Vector2(3, 4), "split": true}, {"row": 3, "at": 1.92, "secs": 0.1, "from": Vector2(3, 4), "split": true},
			{"row": 4, "at": 2.04, "secs": 0.1, "from": Vector2(2, 4), "split": true}, {"row": 5, "at": 2.16, "secs": 0.1, "from": Vector2(1, 4), "split": true},
			{"row": 6, "at": 2.28, "secs": 0.1, "from": Vector2(0, 4), "split": true}, {"row": 7, "at": 2.4, "secs": 0.1, "from": Vector2(-2, 4), "split": true},
			{"row": 8, "at": 2.6, "secs": 0.3, "from": Vector2(0, -100), "slam": true},
			{"row": 9, "at": 3.25, "secs": 0.0, "glow": 0.6},
		],
		"core": [2.95, 3.25, 6.0],
		"hits": [[1.8, Vector2(-11, 13), 6, 0.0, "task_check"], [1.8, Vector2(11, 13), 6, 0.0, ""], [2.04, Vector2(-17, 3), 6, 0.0, "task_check"], [2.04, Vector2(17, 3), 6, 0.0, ""],
			[2.28, Vector2(-17, -10), 6, 0.0, "task_check"], [2.28, Vector2(17, -10), 6, 0.0, ""], [2.9, Vector2.ZERO, 30, 1.3, "skill_shoulder_bash"]],
		"motes": [
			{"from": "ring", "box": Vector2(30, 56), "when": [2.6, 3.05], "rate": 70.0, "life": [0.4, 0.6], "tones": VIOLET},
			{"from": "box", "at": Vector2(0, -88), "box": Vector2(56, 4), "when": [3.25, IDLE], "rate": 8.0, "vel": Vector2(0, 22), "spread": Vector2(5, 7), "life": [4.0, 6.0], "shape": "leaf", "sway": 5.0, "tones": LEAF.slice(0, 4), "behind": true},
			{"from": "box", "box": Vector2(9, 12), "when": [3.25, IDLE], "rate": 5.0, "life": [0.4, 0.8], "star": 1.0, "tones": VIOLET.slice(0, 2)},
			{"from": "edge", "when": [3.25, IDLE], "rate": 14.0, "vel": Vector2(0, -8), "spread": Vector2(4, 4), "life": [0.5, 1.2], "star": 0.3},
		]},
	11: { # Dragonsbane: eyes open in the dark, the dragon rears up, and the sword ends it.
		"peak": 3.3, "tones": RED, "title": "ff7c66", "light": "e02838", "glow": 0.95, "rays": 0.7, "burst": [150, ["dot", "shard"]], "rings": 2,
		"parts": [
			{"row": 1, "at": 2.3, "secs": 0.18, "from": Vector2(12, 10), "split": true, "dark": true}, {"row": 2, "at": 2.42, "secs": 0.18, "from": Vector2(12, 2), "split": true, "dark": true},
			{"row": 3, "at": 2.54, "secs": 0.18, "from": Vector2(10, -4), "split": true, "dark": true},
			{"row": 4, "at": 2.0, "secs": 0.5, "from": Vector2(0, 16), "dark": true},
			{"row": 5, "at": 1.75, "secs": 0.0, "glow": 0.5, "idle": "flicker"},
			{"row": 6, "at": 3.0, "secs": 0.3, "from": Vector2(0, -112), "slam": true, "glow": 0.7},
		],
		"flashes": [[3.3, 0.35]],
		"hits": [[2.3, Vector2(0, 0), 0, 1.3, "roar"], [3.3, Vector2(0, -8), 60, 2.0, "boss_break"]],
		"motes": [
			{"from": "box", "at": Vector2(0, 10), "box": Vector2(22, 16), "when": [2.3, 3.0], "rate": 70.0, "vel": Vector2(0, -24), "spread": Vector2(20, 14), "life": [0.5, 1.0], "shape": "flame", "behind": true},
			{"from": "edge", "when": [3.3, IDLE], "rate": 60.0, "vel": Vector2(0, -9), "spread": Vector2(2, 3), "pull": Vector2(0, -8), "life": [0.3, 0.7], "shape": "flame", "behind": true},
			{"from": "box", "at": Vector2(0, 100), "box": Vector2(56, 14), "when": [1.8, IDLE], "rate": 12.0, "vel": Vector2(0, -28), "spread": Vector2(5, 9), "life": [2.4, 4.2], "tones": RED.slice(1), "behind": true},
			{"from": "box", "at": Vector2(0, -14), "box": Vector2(1, 12), "when": [3.3, IDLE], "rate": 4.0, "life": [0.4, 0.8], "star": 1.0, "tones": WHITE},
		]},
	12: { # Stormcrown: lightning finds a helm in the rain, and its last bolt is the crown.
		"peak": 3.2, "tones": STORM, "title": "7cc4ff", "light": "2870ff", "glow": 1.0, "rays": 0.5, "burn": 1, "burst": [130, ["dot"]], "rings": 2, "arcs": 2.2,
		"parts": [
			{"row": 1, "at": 1.6, "secs": 0.0, "dark": true},
			{"row": 2, "at": 2.85, "secs": 0.0, "glow": 1.0},
			{"row": 3, "at": 2.85, "secs": 0.0, "glow": 0.5, "idle": "flicker"},
			{"row": 4, "at": 3.2, "secs": 0.0, "glow": 1.0},
		],
		"bolts": [[1.6, Vector2(-42, -86), Vector2(-18, -20), 0.24], [2.05, Vector2(46, -86), Vector2(18, -20), 0.24], [2.85, Vector2(-8, -86), Vector2(0, -22), 0.4], [2.85, Vector2(14, -86), Vector2(0, -22), 0.32],
			[3.2, Vector2(0, -22), Vector2(-56, 40), 0.3], [3.2, Vector2(0, -22), Vector2(56, 34), 0.3]],
		"flashes": [[1.6, 0.1], [2.05, 0.1], [2.85, 0.4]],
		"hits": [[1.6, Vector2(-18, -20), 18, 0.7, "boss_break"], [2.05, Vector2(18, -20), 18, 0.7, "crit"], [2.85, Vector2(0, -20), 50, 2.0, "sun_fall"]],
		"motes": [
			{"from": "box", "at": Vector2(14, -92), "box": Vector2(74, 6), "when": [0.9, IDLE], "rate": 55.0, "vel": Vector2(-26, 165), "spread": Vector2(2, 20), "life": [1.3, 1.5], "shape": "rain", "tones": ["4a6a9c", "2c4470"], "behind": true},
			{"from": "edge", "when": [3.2, IDLE], "rate": 22.0, "vel": Vector2(0, -8), "spread": Vector2(14, 10), "life": [0.3, 0.7], "star": 0.3},
		]},
	13: { # Cinderborn: the phoenix out of the old crest's ash.
		"peak": 3.5, "tones": EMBER, "title": "ffb04a", "light": "ff7a24", "glow": 1.0, "rays": 1.0, "burst": [110, ["dot"]], "rings": 1, "halo": 3.32,
		"open": [3.25, 3.5], "beat": "wings",
		"parts": [{"row": 1, "at": 2.75, "secs": 0.5, "from": Vector2(0, 26), "dark": true, "lit": 3.25, "glow": 0.9}],
		"fire": [2.4, 3.7, 30.0], "core": [1.6, 2.75, 7.0], "flashes": [[2.4, 0.55]],
		"hits": [[2.4, Vector2.ZERO, 0, 1.9, "skill_ember_wave"]],
		"motes": [
			{"from": "ring", "box": Vector2(36, 64), "when": [1.3, 2.05], "rate": 120.0, "life": [0.5, 0.75], "tones": ["fff6c8", "ffd050", "ff9a28", "d8401a"]},
			{"from": "box", "at": Vector2(0, 15), "box": Vector2(22, 55), "when": [2.4, 3.5], "rate": 120.0, "vel": Vector2(0, -65), "spread": Vector2(26, 25), "life": [0.4, 0.8], "star": 0.2},
			{"from": "edge", "when": [3.5, IDLE], "rate": 108.0, "vel": Vector2(0, -10), "spread": Vector2(2, 3), "pull": Vector2(0, -8), "life": [0.4, 0.85], "shape": "flame", "behind": true},
			{"from": "edge", "when": [3.5, IDLE], "rate": 17.0, "vel": Vector2(0, -11), "spread": Vector2(9, 5), "pull": Vector2(0, -5), "life": [1.0, 2.0], "star": 0.3},
			{"from": "box", "at": Vector2(0, 110), "box": Vector2(56, 0), "when": [3.5, IDLE], "rate": 8.0, "vel": Vector2(0, -26), "spread": Vector2(4, 8), "life": [2.5, 4.5], "tones": ["ffd050", "ff9a28", "d8401a", "5a2420"], "behind": true},
		]},
	14: { # Deathless: two lights in the dark, a grave fire, the skull in it, and its crown comes back to it.
		"peak": 3.65, "tones": GRAVE, "title": "86f4b0", "light": "28d880", "glow": 1.0, "rays": 0.6, "burst": [130, ["wisp", "dot"]], "rings": 2,
		"parts": [
			{"row": 1, "at": 2.45, "secs": 0.6, "from": Vector2(0, 44), "dark": true, "lit": 3.1, "glow": 0.5},
			{"row": 2, "at": 2.45, "secs": 0.6, "from": Vector2(0, 44), "dark": true, "lit": 3.1, "glow": 0.5},
			{"row": 3, "at": 1.75, "secs": 0.0, "glow": 0.4, "idle": "flicker"},
			{"row": 4, "at": 3.2, "secs": 0.45, "from": Vector2(0, -100), "slam": true, "glow": 0.7},
		],
		"fire": [2.3, 3.5, 26.0], "flashes": [[2.3, 0.35]],
		"hits": [[1.75, Vector2(0, 2), 0, 0.0, "skill_void_heart"], [2.3, Vector2.ZERO, 0, 1.5, "skill_abyssal_pact"], [3.65, Vector2(0, -14), 40, 1.8, "skill_heavy_blow"]],
		"motes": [
			{"from": "box", "at": Vector2(0, 110), "box": Vector2(56, 10), "when": [1.0, IDLE], "rate": 12.0, "vel": Vector2(0, -32), "spread": Vector2(4, 10), "life": [2.6, 4.6], "shape": "wisp", "sway": 4.0, "behind": true},
			{"from": "box", "at": Vector2(0, 15), "box": Vector2(18, 55), "when": [2.3, 3.5], "rate": 90.0, "vel": Vector2(0, -60), "spread": Vector2(22, 22), "life": [0.4, 0.9], "star": 0.2},
			{"from": "edge", "when": [3.65, IDLE], "rate": 80.0, "vel": Vector2(0, -9), "spread": Vector2(2, 3), "pull": Vector2(0, -7), "life": [0.4, 0.8], "shape": "flame", "behind": true},
		]},
	15: { # Doomseer: eyes blink in the dark, black plates close into a diamond, and the great eye opens and looks round.
		"peak": 3.45, "tones": TEAL, "title": "74f4e4", "light": "18d0c8", "glow": 1.0, "rays": 0.8, "burn": 2, "burst": [120, ["dot", "shard"]], "rings": 2,
		"open": [3.0, 3.45], "beat": "eye",
		"parts": [
			{"row": 1, "at": 2.1, "secs": 0.35, "from": Vector2(-46, -56), "split": true, "slam": true}, {"row": 2, "at": 2.25, "secs": 0.35, "from": Vector2(-66, 0), "split": true, "slam": true},
			{"row": 3, "at": 2.4, "secs": 0.35, "from": Vector2(-42, 66), "split": true, "slam": true},
			{"row": 4, "at": 1.75, "secs": 0.5, "sweep": "out", "glow": 0.3},
			{"row": 5, "at": 2.0, "secs": 0.0, "glow": 0.6}, {"row": 6, "at": 2.0, "secs": 0.0, "glow": 0.0},
		],
		"hits": [[2.45, Vector2(0, -18), 14, 0.6, "merge"], [2.6, Vector2.ZERO, 14, 0.6, "merge"], [2.75, Vector2(0, 18), 14, 0.9, "merge"], [3.0, Vector2.ZERO, 0, 0.0, "skill_black_sun"]],
		"motes": [
			{"from": "box", "box": Vector2(52, 78), "when": [0.7, 3.0], "rate": 5.0, "life": [0.8, 1.5], "shape": "eye", "tones": ["1fa8a8", "74f4e4", "74f4e4", "1fa8a8"], "behind": true},
			{"from": "ring", "box": Vector2(40, 64), "swirl": 2.6, "when": [2.4, 3.2], "rate": 90.0, "life": [0.5, 0.8]},
			{"from": "orbit", "box": Vector2(30, 48), "when": [3.45, IDLE], "rate": 26.0, "life": [1.4, 2.8], "star": 0.15},
			{"from": "box", "at": Vector2(0, 20), "box": Vector2(54, 90), "when": [3.45, IDLE], "rate": 1.8, "life": [1.0, 2.0], "shape": "eye", "tones": ["165860", "1fa8a8", "1fa8a8", "165860"], "behind": true},
		]},
	16: { # Voidbreaker: the dark cracks, a rift tears open, and the pieces of a black ring are dragged round it.
		"peak": 3.3, "tones": VOID, "title": "e07cff", "light": "b428f0", "glow": 1.0, "rays": 0.8, "burn": 2, "burst": [150, ["shard", "dot"]], "rings": 2,
		"parts": [
			{"row": 1, "at": 2.55, "secs": 0.3, "from": Vector2(-44, 76), "split": true, "slam": true, "idle": "out"}, {"row": 2, "at": 2.75, "secs": 0.3, "from": Vector2(-70, 0), "split": true, "slam": true, "idle": "out"},
			{"row": 3, "at": 2.95, "secs": 0.35, "from": Vector2(-44, -76), "split": true, "slam": true, "idle": "out"},
			{"row": 4, "at": 2.1, "secs": 0.3, "sweep": "out", "glow": 0.9, "idle": "flicker"},
		],
		"cracks": [[1.3, Vector2.ZERO, Vector2(-44, -40), 2.0], [1.4, Vector2.ZERO, Vector2(50, -30), 1.9], [1.5, Vector2.ZERO, Vector2(-54, 26), 1.8], [1.6, Vector2.ZERO, Vector2(40, 54), 1.7],
			[1.7, Vector2.ZERO, Vector2(-16, 74), 1.6], [1.75, Vector2.ZERO, Vector2(10, -72), 1.55]],
		"flashes": [[2.1, 0.4]],
		"hits": [[1.3, Vector2.ZERO, 8, 0.5, "hit"], [1.6, Vector2.ZERO, 12, 0.7, "crit"], [2.1, Vector2.ZERO, 50, 1.8, "skill_void_rend"], [2.85, Vector2(0, 18), 14, 0.6, "merge"], [3.05, Vector2.ZERO, 14, 0.6, "merge"], [3.3, Vector2.ZERO, 0, 1.6, "void_close"]],
		"motes": [
			{"from": "ring", "box": Vector2(40, 72), "swirl": 1.8, "when": [2.1, 3.3], "rate": 110.0, "life": [0.5, 0.9], "shape": "shard"},
			{"from": "ring", "box": Vector2(40, 68), "swirl": 1.6, "when": [3.3, IDLE], "rate": 42.0, "life": [1.0, 1.6], "tones": ["4a1a70", "9a30d8", "e07cff", "fdeaff"], "behind": true},
			{"from": "box", "box": Vector2(3, 24), "when": [3.3, IDLE], "rate": 20.0, "spread": Vector2(16, 10), "life": [0.5, 1.0], "star": 0.3},
		]},
	17: { # Legend: a star falls out of the sky, white wings take it up, and it's crowned.
		"peak": 4.1, "tones": ["ffffff", "fff0b0", "ffce54", "c98620", "5c2e0a"], "title": "ffe48a", "light": "ffe090", "glow": 1.0, "rays": 1.3, "burst": [190, ["dot", "feather", "dot"]], "rings": 3,
		"open": [3.0, 3.45], "beat": "wings",
		"parts": [
			{"row": 1, "at": 3.0, "secs": 0.0, "glow": 0.9},
			{"row": 2, "at": 1.7, "secs": 0.85, "from": Vector2(58, -112), "slam": true, "glow": 1.0, "hot": 1.0},
			{"row": 3, "at": 3.5, "secs": 0.6, "from": Vector2(0, -100), "glow": 0.6},
		],
		"shaft": [2.55, 5.4, 24.0], "flashes": [[2.55, 0.5]],
		"hits": [[1.7, Vector2(40, -80), 0, 0.0, "summon_rare"], [2.55, Vector2.ZERO, 70, 2.0, "sun_fall"], [3.0, Vector2.ZERO, 0, 0.3, "wings"], [4.1, Vector2(0, -16), 30, 0.8, "awaken"]],
		"motes": [
			{"from": "box", "at": Vector2(0, -10), "box": Vector2(58, 76), "when": [0.5, IDLE], "rate": 14.0, "life": [1.0, 2.4], "star": 0.35, "tones": ["c98620", "fff0b0", "ffffff", "ffce54", "5c2e0a"], "behind": true},
			{"from": "part", "row": 2, "box": Vector2(4, 4), "when": [1.7, 2.55], "rate": 150.0, "vel": Vector2(18, -34), "spread": Vector2(12, 12), "life": [0.5, 1.1], "star": 0.3},
			{"from": "box", "at": Vector2(0, -60), "box": Vector2(20, 40), "when": [2.7, IDLE], "rate": 22.0, "vel": Vector2(0, 14), "spread": Vector2(3, 5), "life": [1.2, 2.6], "star": 0.3, "behind": true},
			{"from": "box", "at": Vector2(0, -88), "box": Vector2(52, 4), "when": [4.1, IDLE], "rate": 3.0, "vel": Vector2(0, 16), "life": [5.0, 7.0], "shape": "feather", "sway": 7.0, "tones": WHITE, "behind": true},
			{"from": "edge", "when": [4.1, IDLE], "rate": 30.0, "vel": Vector2(0, -9), "spread": Vector2(4, 4), "life": [0.6, 1.3], "star": 0.35},
			{"from": "orbit", "box": Vector2(32, 42), "when": [4.1, IDLE], "rate": 12.0, "life": [1.4, 2.4], "star": 0.3, "tones": MITHRIL.slice(0, 4)},
		]},
}

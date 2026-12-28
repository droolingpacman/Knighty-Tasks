# The camp

Everything about the knight's camp: what happens there, how it looks, and how to add to it. Its look is settled. Change it only for what's in the
[roadmap](ROADMAP.md#14-the-camp-last-light-as-a-place-of-its-own) or what the user asks for.

![The camp at night](screenshots/camp.png)

## What it's for
A quiet place away from the fight: a clearing in the forest by Vesper's shop, where the knight sits by his fire. The Shop is entered from it, and
[Last Light](DESIGN.md#last-light), the evening check-in, is held in it. It's the knight's own place, so nothing here hurries or scolds the player.

## How it works
- **The Camp tab opens it** over the whole screen but the top bar and the tabs. It fades in, the knight walks up to the fire and sits, in whatever he wears;
  a tap skips the walk. The fight goes on unseen and unheard, and Vesper's requests wait.
- **The shop's door is the way into the Shop**, which takes the same space; its Back button returns to the camp. The Shop's red dot shows on the Camp tab and on the
  board over the door. Vesper's guiding light goes to the tab, then to the door.
- **Last Light's button** is at the bottom from 5 PM until midnight (until 5 AM for a talk [put off](DESIGN.md#last-light)), then shows how long the knight stays rested. The Camp tab has a red dot while Last Light waits. It begins a talk with
  [Alistair](ALISTAIR.md), the owl, whose words and the answers to tap go in the grass below the fire. A screen too short for them all moves them up over the scene.
- **The owl's perch** stands before the tent all day. Alistair sits there from 5 PM until midnight, and is seen flying down to it once an evening.
- **The land being crossed is on the horizon.** The Hollow Cathedral and the Sunken Library have views from outside of their own, since those lands are painted from the inside. They're painted with the forge's kit, like the lands.
- **The light follows the clock:** day from 8, dusk from 5 PM and at dawn, night from 8 PM.
- **Snow** lies from December to February, and always in Frostfang Pass. A pumpkin comes out for Halloween, a decorated fir for Christmas, and Vesper and Alistair [dress up](VESPER.md#her-outfits).
- **His weapon** stands behind him, the one he has equipped, and changes with it.
- **Vesper goes by** behind her counter, 4 to 12 seconds after the camp opens and then every 25 to 60 (`VESPER_FIRST`,
  `VESPER_AGAIN` in `CampScene`): in from the right, a look out of the door, and on or back again.
- **One of the cats** is by the fire on some visits (`CAT_CHANCE`), sitting, asleep or washing, if the day hasn't had its one cat yet, by the road or here.
- **Sound:** a quiet lute and the fire's crackle, in the Shop too; none of the battle's.

| Where | What |
|---|---|
| `scripts/systems/camp.gd` (`Camp`) | The rules: hours, snow, holidays, the land's view and night sky |
| `scripts/ui/camp_screen.gd` (`CampScreen`) | The page: the door, Last Light's button, the owl's tap area, arriving |
| `scripts/ui/camp_scene.gd` (`CampScene`) | The picture: its layers from back to front, where each piece stands, the hour's colors, the walk, Vesper passing, sparks and snowfall |
| `scripts/ui/shop_door.gd` (`ShopDoor`) | The door as a button: its tap area, gold edge and red dot |
| `scripts/ui/seated_hero.gd` (`SeatedHero`) | [The knight sitting](KNIGHT.md#who-he-is-on-screen) |
| `scripts/ui/camp_light.gdshader` | The hour's color and the fire's glow on every piece |
| `tools/art/camp.py` | Makes everything in `assets/sprites/camp/`, plain and under snow, from PixelLab's drawings. The shop's board, open door and doorway, and the weapons, it draws itself |

## How it looks
**The clearing.** Old trees frame it, leaves hang across the top, and the land shows through a gap in misty woods. The undergrowth is thick. Feet have worn the ground
bare round the fire, to the shop's door and at the tent's mouth.

**From left to right:** Vesper's shop, crooked, with a slate roof and a lamp post at its door; the knight's weapon, before the shop's corner; the knight, facing
right; the fire in its ring of stones; the cat; the owl's perch, before the right side of the tent; the tent, with a great dead tree well behind it. A mossy stump stands at the lower left and a fallen log at the lower right.

**The shop's front**
- The door stands wide open on hinges at the right: a whole arched door seen at a slant, with planks, iron bands and a brass handle.
- Inside, close up, is her counter with a skull on it, a lantern hanging over it and shelves of bottles behind. That light falls on the steps and the ground. Vesper is
  drawn between the room (`doorway.png`) and the counter (`counter.png`), and only what's inside the doorway shows.
- A gold edge breathes slowly round the doorway and the door together, brightest under a finger. It says they can be tapped.
- The board over the door has an arched top, a frame of the house's own timber, and a worn gilt line round a violet field. The name and a small moon are in gold.
  It darkens with the house, its letters a little less. The red dot has its upper right corner, so nothing else goes there (`board()`).

**The knight** sits on the ground, leaning back with one knee up. Never on or behind a log, and never standing.

**The knight's weapon** is stuck in the ground behind him, leaning a little away. It's drawn from [its own outline](WEAPONS.md), blade or head down: blades and
points are sunk in, clubs and hammers rest on their heads. The Censer, the Crozier and the Orbstaff stand upright, since they'd make no sense the other way. Each has a
shadow and grass at its foot. It takes only half of the fire's glow, or its own colors would be lost.

**The light.** Every piece is drawn once, in plain daylight, and lit in the game. By day the sky is overcast grey and the fire adds almost nothing. At dusk it's violet
over orange, and at night dark blue with the moon in the gap between the trees. The fire's glow flickers in dithered steps, and windows, lamp and doorway stay lit.

## Rules for its art
- **Trees are whole.** Pick a drawing whose crown ends inside its picture; only the edge of the screen may cut one off. The leaves across the top are clumps of the oak's
  crown (`clump()`).
- **Nothing stands on a straight edge.** Trim the whole strip of ground a drawing came with, then stand it with `rooted()`: a soft shadow under it, a curved, uneven
  foot, and grass growing up over it. The shop's and the tent's grass is a layer before them (`hem()`). The knight and the cats have a shadow each.
- **Nothing stands on something else's roots.** Leave ground, and some undergrowth, between the big pieces.
- **Nothing repeats side by side.** Plants grow in mixed clusters (`FAR_CLUSTERS`, `NEAR_CLUSTERS`, `BY_WALLS`), no two alike, and a wide screen shows different great trees,
  not copies.
- **What can be tapped is part of the scene.** It's drawn in the camp's own pixels, colors and light, and stands out by light. Never a plate from the menus. The talk with the owl is no
  part of it: that's a pop-up's panel, laid over the grass.
- **The grass in the middle below the fire stays low and quiet:** the talk with the owl goes there.
- **It fills any screen.** It's laid out on 240 art pixels, a phone's width at 3×. The wide layers go on for 280 more at each side, and a taller screen shows more undergrowth
  and treetops. Check both Fold screens.

## Adding a piece
1. Describe it in `tools/art/images.json` under `camp`, draw a few seeds and pick one ([how](ART_DIRECTION.md#trying-seeds)). Small pictures often come with a creature or a strip
   of ground: pass over the first, and trim the second in `load()`.
2. Give it a place in `camp.py`, or in `CampScene` if it comes and goes or moves. `muted()` brings a plant's green in line with the others, `rooted()` stands it in
   the grass, `snowed()` makes its winter one.
3. A piece of its own in `CampScene` goes in the lists that load it (with its `_snow` picture) and tint it. One that gives light isn't tinted.
4. Run `camp.py`, import, and look at it (`tools/dev/screenshots.sh one OUT 200 4 quiet`): by day, dusk and night, in snow, and on both Fold screens. The hour and the
   season come from `clock=2026-12-22T21`, the cat from `campcat=`, Vesper at the door from `campvesper=3`, his weapon from `allgear weapon=RANK`.
5. Finish with [the usual checks](ART_DIRECTION.md#before-it-goes-in).

## Changing the shop's front or the weapons
These are drawn in code (`camp.py`), since they're smaller than PixelLab draws well, so they come out the same every time and cost nothing to try.
- **The board:** `board()` has its shape and colors, `LETTERS` and `MOON` what's on it, a `#` for each pixel, and `BOARD` its place. If that moves, move `CampScene.BOARD` with it, and the
  red dot in `ShopDoor`.
- **The doorway** is 19 pixels wide and 39 high. The skull, the lantern and Vesper are rows of letters, a letter for each color (`SMALL`, `VESPER`). What's nearer than Vesper goes into
  `counter.png`, the rest into `doorway.png`. They aren't darkened by the hour, so draw them as lamplight shows them.
- **Vesper there** is a small likeness of [her portrait](VESPER.md#how-she-looks) in its colors: veil, circlet, black bob, pale face. Her eyes are darker than in the portrait, or they'd be lost.
- **The weapons** follow their outlines. A new one goes in head down; `UPRIGHT` and `RESTING` list those that stand on their foot or rest on their head.

# The knight

How he looks and is put together: his body, armor, capes, hair and outfits, and how to draw more. What he holds is in
[Weapons](WEAPONS.md). What the player can pick, and how outfits are earned, is in
[Customization](GEAR_AND_CUSTOMIZATION.md#5-character-customization).

![The knight in each grade's armor, with the one star weapon and both icons](screenshots/armor.png)

He exists in two versions while [the redrawn one](#the-redrawn-knight) is being judged: Settings › Cheats › **New knight** switches between them.
Unless it says otherwise, this page describes the one the game shows by default.

## The rig
What the game knows about his art is data: `rig.json` beside his sheets, read by `HeroRig`, which lists every field. `assets/sprites/hero/` is the usual
knight and `assets/sprites/player/` the redrawn one, each with its own slots, frames and animations, and `HeroLook.rig_name` says which is on.
Everything that shows him follows it: battle, portrait, Look page and camp.
- **A slot is a folder of sheets.** `slots` gives their order, bottom to top.
- **A piece fills every slot that has a sheet of its name** (`<slot>/<piece>.png`), over what an earlier piece put there: the plain body, plain cape, hair,
  clothes, then the outfit (`HeroLook.worn_pieces`). So a piece covers as little or as much of him as it was drawn for, and what it leaves out falls back to the
  plain one. No code lists which piece goes where.
- **An animation is a list of cells**, with where his weapon is in each. An optional one (`hit`, `death`, `cast`, `raise`, `ram`, `sit`) is used if it's
  there; without it he makes do with a frame of another.
- **A stance is how he holds what's in his hands.** `stances` names one for a weapon, and an animation called `idle/two_hands` is the one he does in it. What a stance
  has none of he does as usual, so a new stance can start with one animation. With his hands empty (walking into camp) he's in `empty_hands`.

## Who he is on screen
A small swordsman in the anime style: big head, spiky hair over his face, a long coat and a red cape. He faces right, stands about
38 pixels tall in a 64×64 frame, feet on row 59, with an ink outline (`#0b0c10`).

**Never changes**, whatever he wears: his face, size, 16 poses and their places, and the hand that holds the weapon. Everything
else is a layer over that.

![Idle, run and attack](screenshots/hero-sample.gif)

## Layers
He is a stack of sheets with the same frames, so any armor goes with any cape, hair, outfit and weapon. Bottom to top
(the slots of `rig.json`, `HeroSprite`):

| Layer | Holds | Made by |
|---|---|---|
| `cape/` | His plain cape, the capes of three armors, the mantles | `armor.py`, `heads.py` |
| `body/` | His own coat, and an armor per grade. No head, no cape | `armor.py` |
| `head/` | His face with a hair style, or under a hood or helm | `armor.py` (spiky), `heads.py` |
| `gear/` | What lies over his head and shoulders: mask, crown, the front of a mantle | `heads.py` |
| `arc` | The slash, in the weapon's glow | `armor.py` |
| weapon | [The held weapon](WEAPONS.md), in full color | `weapons.py` |
| `hand/` | His gloves again, closed over the grip | `armor.py` |

**Frames:** 9 columns × 3 rows: idle (4, at 6 a second), run (8, at 12), attack (5, at 20).

**Recoloring:** all but the weapon are *indexed*. The red channel holds a color slot, and the `.json` beside a sheet says each
slot's color and its material: hair, skin, eyes, coat, scarf (the cape), collar, armor, blade, or none, which keeps its color.
The game moves all shades of a material together (`HeroLook.shift`), so the shading survives. A sheet has room for 63 colors.

## The redrawn knight
A stern young swordsman with messy navy hair, bold steel plates, a crimson scarf over his chin and a ragged cape. He stands 41 pixels tall, among the enemies' 39 to 42, with
their hard outline and contrast. He moves calmly: short steps, small swings, and arms that rise with his breath and swing as he jogs. His weapon is held out in front of him in his far hand, or in both, angled up and clear of his face.

He's made so that clothes and movement never have to be drawn together. It rests on one idea: **PixelLab animates a bald mannequin whose every part has its own color**, so the scripts know which pixel of each frame is
which part, and how that part is turned. A piece of clothing is then *one* drawing of him standing, and is laid on every pose.

![His whole wardrobe, a piece at a time](screenshots/new-knight.png)

| Picture in `tools/art/pixellab/player/` | What |
|---|---|
| `base.png` | Him in steel plates, standing (48×48). Every piece is an edit of it |
| `mannequin.png` | The same body in its colors, bald, with a pale pink cape and a pale blue scarf (`mannequin.py --master`). Every animation starts from it |
| `<animation>/NN.png`, `sitting.png` | The mannequin moving, and sitting |
| `clothes/`, `heads/` | The pieces, one drawing each, and for an armor two: `_stride` is drawn from `_fit` |

**His slots:** cape, legs, boots, body, arms, gloves, scarf, face, hair, gear, shoulder, arc, weapon, hand. An armor fills seven of them,
and each could come from another armor. The scarf takes the cape's color, and stays on without a cape.
Every armor also comes with [a scarf and cape of its own](#the-armors), worn when the Look page's Cape says "Armor's own".

**His animations:** idle, run, attack, thrust, stab (a thrust with a dart of light, for pointed weapons), raise, ram, hit, death, cast and sit, all in `ANIMS` in `mannequin.py`.

**His stances:** one hand (most weapons), two hands (`STANCES` in `player.py`: spears and everything else on a long shaft) and empty hands. For two hands nothing is drawn:
`hold` in `mannequin.py` lays his near arm anew on the mannequin, from the shoulder to a fist on the shaft, and every armor follows it.

His weapons are the same drawings as [the usual knight's](WEAPONS.md), once at each angle he uses. The rig says where his hand is, so a weapon needs nothing for a new animation.
His fist closes on the handle, below the guard: a sword whose guard would lie under it is slid forward in `SLIDE` in `player.py`.

**Colors:** the first hair color is the one he's drawn in (`as_drawn` in `rig.json`); the others recolor it.

### Adding to him
Each drawing costs 1 generation. Its words go in `images.json`: try seeds with `--tries`, keep one with `--pick`.
- **Clothes:** `player/clothes`, named in `CLOTHES` in `player.py` (an armor per grade is there by itself). [How an armor is drawn](#drawing-an-armor), step by step.
- **Hair, hood or helm:** `player/heads`, then `HAIR_STYLES` or `HOODS`. A mask or crown goes in `OVER_HAIR`. Ask for a helm with "no hair showing", or his hair sticks out of it.
- **Mantle:** a line in `CAPES`: four tones and a hem. The scarf that goes with it follows, and nothing is drawn. An armor's own scarf and cape: [step 6](#drawing-an-armor).
- **Animation:** `anims` of `player`. Call his limbs by color ("the red fist on the yellow arm"), or PixelLab moves the wrong one. Never mention a weapon, or it
  draws one: say the magenta fist is empty. Ask for small, calm movements. Then list its good frames in `ANIMS`
  with the weapon's angle in each. Every piece follows by itself.
- **Stance:** give the weapons' ranks a name in `STANCES`, and list its animations in `ANIMS` as `idle/<name>` and so on, with `drawn` for frames as they are or
  `both` for two hands on the shaft: the weapon's angle, how far the front hand is moved, and how far behind it the other one grips.
- **Slot:** add it to `SLOTS` and write its sheets.

Then `python3 tools/art/player.py` (or with the names of the pieces to build), and look at them with `player_preview.py`: `--anims` for every frame in a look, `--pieces` for the
whole wardrobe, `--gear` for every armor with its weapons and icons, `--poses` for the poses that go wrong first, `--mixed` for random mixes and `--beside` for him among the enemies.

### Drawing an armor
About 10 generations with the tries, icon included; up to 20 if the armor takes more than one round. Look at the ones there are first ([the armors](#the-armors)): a new one must be told from them at a glance, by its shoulder first.
1. **Words, standing.** Copy `armor_8` under `player/clothes` in `images.json` as `armor_<grade>` and change only the middle, between "below the neck:" and "High quality". The start and the end are
   what keeps his face, size and pose, and gives the shading. In the middle:
   - What it is in a few words ("living carapace armor of an ancient beast"), then **one huge shape for the near shoulder**. It's what the armor is known by.
   - Chest, belt, cloth over the thighs, knees, gauntlets and boots, each with its color and the color of its edge. Three or four colors in all.
   - **One thing that glows**, on the chest, in the grade's color.
   - Big plain shapes. Rivets, runes and patterns turn to noise at this size.
   - Dark armor: say "solid black" and "almost no grey" for the plates, and "one thin line of pale silver along its upper edge". Without the edge it's a black shape when small; with more than that it turns grey.
2. **Try three or four seeds** and pick: `pixellab.py --tries player/clothes armor_10 1 2 3 4`, then `--pick player/clothes armor_10 2`, and put the seed in `images.json`. Look for one clear shoulder,
   a chest you can read, his face and fists unchanged, and nothing above his head. A shoulder may rise 16 pixels behind him (`RISES`); what's higher is cut off. He's drawn bald on purpose:
   his hair would hide the shoulder, and his head isn't taken from this drawing.
   - **See a try on him before picking**, for free: copy it over `player/clothes/armor_10.png`, run `player.py armor_10`, then `--poses` and `--gear` (step 5). A good drawing can still turn to blotches at his size.
   - **The shoulder is right and the body isn't**, or the other way round: [edit that try](ART_DIRECTION.md#trying-seeds) (Wyrmforged took three rounds). Mid tones of one color read as camouflage; near black with light edges reads as armor.
3. **Mid-stride.** `player.py armor_10`, then `player_preview.py --fit armor_10`, and look at `armor_10_fit.png`: that's him running in it, with his chest filled in plainly. Copy the words of `armor_8_stride`
   (its `edit_of` is the new `_fit`), name the same chest, belt, cloth and boots, try two seeds, pick, and run `player.py armor_10` again. Only his chest and belt are taken from it, so a changed shoulder doesn't matter. Build the `_fit` without a `_stride` drawing in the folder,
   or it's drawn from its own old one.
4. **The icon** (`gear` in `images.json`): the same colors, shoulder and chest in the words, seen from the front as "one single empty suit". If the shape is right and the color isn't, make the icon an edit
   of that try (`armor_5` is one) rather than drawing it anew. Then `gear_icons.py`.
5. **Look**, on every pose: `player_preview.py --poses out.png armor_10`, and `--gear out.png` beside the other grades. Then in a fight at its real size, with [`/capture`](WORKFLOW.md#chat-shortcuts).
   | What to look for | What to do |
   |---|---|
   | The chest is a plain patch when he runs or attacks | The stride drawing is missing, or was made from an old `_fit` |
   | Stray pixels by the shoulder, or something showing under it | Another seed with a simpler shoulder; thin spikes leave specks |
   | Looks like another grade when small | A bigger or different shoulder, not more detail |
   | The sleeve is a flat patch with both hands on a shaft | Shade the upper arm more in the words |
   | It doesn't match its icon | Change the icon: it's cheaper |
6. **Its own scarf and cape**, free: a row in `OWN` in `capes.py`, and its collar (`capes.collar`) in `HeroLook.OWN_COLLARS`. A scarf, a cape or both, whichever fits the armor, and unlike every other grade's
   in more than color: its length, a torn or pointed edge, ribs, a glowing hem, a patch, stripes. The cape is mostly hidden by his body, so it's told by its hem and its light side; a pattern in the middle is lost.
   A cape in the color of the armor beside it turns to mush. Look with `armor_10+own`: a longer cape shows its faults when he runs, is hit and has empty hands.

**How a piece is laid on a pose:** each pixel of a limb is turned back to where it is on the standing body, and takes the color drawn there. Where a pose shows more of a limb than the
drawing does, it's filled with the plain cloth at the same height, in the shadow the pose has there, never a line or a bright trim; the far arm borrows from the near one.
An armor can have a second drawing, `<name>_stride.png`: his chest and belt in mid-stride (`STRIDE` in `player.py`), which his arm hides as he stands. It's an edit of the armor as it's laid on that
pose, and is used in every animation that shows more of his chest than the first. Headgear is moved and turned whole with his head, and the shoulder plate with
the top of his near arm. How far his arms swing as he jogs and strolls is `SWING` in `mannequin.py`, as a part of what PixelLab drew.

## The armors
One per grade, seen from the side on him and from the front on the icon. The two are separate drawings and must match in color, material and the shoulder plate.
Each has **a shape of its own**, not only a color, and they grow grander with the grades: Rusted and Iron are small and plain, the middle ones gain trim and cloth, and the last have the
biggest shoulders. Black, white and pale metal carry most of them; the grade's color is kept for the glow and the edges. The icons match [the redrawn knight](#the-redrawn-knight), whose armors these are; the usual one wears simpler ones in the same colors.

![Every grade: the armor's icon, and him in it with its four weapons](screenshots/gear-lineup.png)

This picture is the bar for a new one. It's made by `player_preview.py --gear docs/screenshots/gear-lineup.png`.

| Grade | Name | On him |
|---|---|---|
| Rusted | Coat | A patched brown leather jerkin over a tan shirt, a small rusty iron cap on one shoulder, a rope belt, bare hands |
| Iron | Greatcoat | A dark charcoal coat with tails, a round riveted iron shoulder plate, a leather belt |
| Steel | Brigandine | Polished pale steel, a shoulder plate of two rounded layers, a deep blue cloth skirt |
| Moonsteel | Mantle | Silver-lavender plates, a shoulder plate with a tall crescent moon, a violet gem and skirt |
| Ashen | Warplate | Ash-grey plates edged in glowing orange, a shoulder of three layers, an ember in his chest |
| Abyssal | Shroud | Jet black plates, the shoulder jagged with three spikes and one thin silver edge, a glowing crimson crack, a torn crimson cloth |
| Hallowed | Aegis | White plates with a golden wing sweeping up from the shoulder, a golden sun, golden knees |
| Eclipsed | Nightplate | Black plates, a dark sun on the shoulder with a crown of teal rays, a teal ring on his chest |
| Primordial | Carapace | Dark magenta shell with two horns on the shoulder and a hot pink core |
| Wyrmforged | Scalemail | Near-black dragon scale, an ivory dragon's skull with a lime eye for a shoulder, a lime core, ivory knees and claws |

**The scarf and cape each comes with** on the redrawn knight, humble at first and grander with the grades (`tools/art/capes.py`):

| Grade | Scarf and cape |
|---|---|
| Rusted | Ochre sackcloth: a scarf and a short torn cape with a rust-red patch |
| Iron | A soldier's green wool scarf with pale stripes, and no cape |
| Steel | Royal blue with a silver hem |
| Moonsteel | Violet with a pale lavender hem |
| Ashen | Charred grey, torn, its hem still burning |
| Abyssal | Black with a crimson hem |
| Hallowed | A long ivory cape with a golden hem |
| Eclipsed | A long black cape that fades into glowing teal; a teal scarf |
| Primordial | Magenta with a hot pink hem |
| Wyrmforged | A long dragon's wing: green skin, ivory ribs, a pointed lime edge; a green scarf |

The usual knight has only the capes three armors were drawn with (Moonsteel, Abyssal, Primordial).

A cape color picked instead shows on every armor. Either way his collar, his trim and the red cloth on his armor follow it; only Abyssal and Primordial keep their own.

## The outfits
Fabric and metal look used, colors stay muted, and one detail glows at most. Hoods and helms replace his hair; the mask and the crown go over
it; a mantle replaces his cape. The armor always stays.

## Drawing more of him
This is the usual knight; the redrawn one has [a recipe of his own](#adding-to-him).

**The master is his PixelLab frames** in `tools/art/pixellab/hero/`. Two pictures are made from them, and every edit starts from one:

| Picture | Made by | Used for |
|---|---|---|
| `hero/poses.png`: all 16 poses, hands empty | `armor.py --poses` | Armor and mantles |
| `hero/standing.png`: his first frame | `heads.py --standing` | Hair and headgear |

Never draw him anew from words: it gives another face and other poses. Editing all 16 poses at once is what keeps them in place.
Each edit costs 1 generation. PixelLab still draws some parts differently from frame to frame, so the scripts take only what's new
and fix the rest.

In the words: name the garment, material, color and where it sits; keep it plain, since fine detail flickers; say what
stays the same (the `style` in `images.json` does). "Bare head" makes it drop his hair.

### A new armor, or a new look for one
While he is the default, a new grade needs him drawn in it too, plainly and in few tries, as well as [sitting](#sitting-by-the-fire).
1. **The icon:** its words go under `gear` in `images.json`. [Try a few seeds](ART_DIRECTION.md#trying-seeds):
   `python3 tools/art/pixellab.py --tries gear armor_4 101 102 103`.
2. **On him:** its words go under `worn`, naming the same colors and shoulder plate as the icon. Try several seeds:
   `--tries worn armor_4 601 602 603`. Look for one that keeps his cape and poses in every frame. Hair, face and a stray sword in the last row don't matter: the script leaves them out.
3. `--pick` both, and put their seeds in `images.json`.
4. Build: `python3 tools/art/armor.py && python3 tools/art/gear_icons.py`.
5. Look for flicker: `python3 tools/art/knight_preview.py out.gif --strip strip.png`. The strip has every idle and run frame
   side by side.
6. Fix what's left in `armor.py`, before paying for more tries:
   - `FIXES`: bits of navy coat, brown boot or red hem that PixelLab left, recolored by grade.
   - `PLATES`: a shoulder plate drawn in code at the same place in every frame, when PixelLab's one jumps.
   - `BLACK_PLATE`: a black armor's darkest plate. Without it, plates as dark as the outline are taken for outline and leave holes.
   - `OWN_CAPE`, `DYED_CAPE`: an armor drawn with its own cape. Its collar is in `HeroLook.OWN_COLLARS`.

### A new hair style or headgear
1. Add it to `heads` in `images.json` and try seeds: `--tries heads NAME 801 802 803`. Hair is asked for in his dark blue, so it recolors.
2. Add the name to `HAIR`, `HIDES_HAIR` (hoods, helms) or `OVER_HAIR` (mask, crown) in `heads.py`, and run it. It lays the one drawing on all
   16 frames, so it can't flicker.
3. Hair: add it to `HeroLook.HAIR_STYLES`, at the end, since saves hold its number.

### A new mantle
Add it to `mantles` in `images.json`, and to `MANTLES` and `is_cloth` (which colors are its cloth) in `heads.py`. One with a hood needs an
entry of the same name in `heads`.

### A new outfit
Draw its headgear, mantle or both under one name, then add it to `Outfits.LIST`: `hides_hair`, `over` (it has a `gear/` sheet) and `mantle`
(his collar's color). `tests/test_hero_look.gd` checks that each shows.

### A new animation or pose
Every layer needs the new frames, so first see whether his 16 poses will do: the thrust is his ready and lunge poses, moved a few pixels, with
only the weapon drawn anew. Really new poses go in `characters.json` as an animation, then into `HERO` in `characters.py` and the pose grid, which
means drawing every armor and mantle again.

Finish with [the usual checks](ART_DIRECTION.md#before-it-goes-in). Look at the Look page (`sub=3 worn=armor_4`) and a capture of a run and a swing.

### Sitting by the fire
At [the camp](CAMP.md) he sits leaning back with one knee up (`SeatedHero`). It's a single still body for each armor and his coat, and a cape
(`tools/art/sit.py`, from PixelLab's edits in `images.json` under `sit`). His usual head and headgear go on top, moved to fit, so hair, hoods and helms need no drawing;
only a mantle's front is cut short above his lap. He breathes by a pixel's movement of the head. A new armor needs one more edit of `sit/armor_2`,
and a black one its two shades in `BLACK`, or its plates pass for outline and leave holes; if the black has a tint or a scale pattern, name it in `SCALES` too.
A red or magenta one also needs its grade beside 5 and 8 where `sit.py` and `armor.py` call `is_red`, or its red is taken for the cape and the collar.

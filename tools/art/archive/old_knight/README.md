# The old knight

The knight the game had before [the redrawn one](../../../../docs/KNIGHT.md), kept for reference. **Nothing here is in the game or run by a script**: `tools/` has a `.gdignore`, so Godot
never imports it and no build packs it, and `build_all.sh` and `check.py` leave it out.

![Him in each grade's armor, with the one star weapon and both icons](pictures/armor.png)

| Folder | What |
|---|---|
| `sprites/` | His finished sheets and `rig.json`, as they were in `assets/sprites/hero/` |
| `scripts/` | What made them: `armor.py`, `heads.py`, `sit.py` and the check `knight_preview.py`, with `characters.py` and `weapons.py` as they were, since both lost the parts only he needed |
| `pixellab/` | The PixelLab drawings the scripts read: his frames (`hero/`), armors (`worn/`), hair and headgear (`heads/`), mantles, and him sitting (`sit/`) |
| `candidates/` | Tries that weren't picked. `held/` is him with each weapon before they had outlines of their own; the 201s in `worn/` have a stray sword but good plates; `camp/` is other ways to sit |
| `words.json` | The words and seeds he was drawn from |
| `pictures/` | How he looked |

The scripts expect their old places, so they don't run from here. **To see him work**, in the game or the scripts, check out the last commit that had both knights beside this one:

```
git worktree add ../old-knight 8edce5468d
```

What follows is his part of the docs as it stood. Paths in it are the old ones.

## Who he is on screen
A small swordsman in the anime style: big head, spiky hair over his face, a long coat and a red cape. He faces right, stands about
38 pixels tall in a 64×64 frame, feet on row 59, with an ink outline (`#0b0c10`).

**Never changes**, whatever he wears: his face, size, 16 poses and their places, and the hand that holds the weapon. Everything
else is a layer over that.

![Idle, run and attack](pictures/hero-sample.gif)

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
| weapon | [The held weapon](../../../../docs/WEAPONS.md), in full color | `weapons.py` |
| `hand/` | His gloves again, closed over the grip | `armor.py` |

**Frames:** 9 columns × 3 rows: idle (4, at 6 a second), run (8, at 12), attack (5, at 20).

**Recoloring:** all but the weapon are *indexed*. The red channel holds a color slot, and the `.json` beside a sheet says each
slot's color and its material: hair, skin, eyes, coat, scarf (the cape), collar, armor, blade, or none, which keeps its color.
The game moves all shades of a material together (`HeroLook.shift`), so the shading survives. A sheet has room for 63 colors.

## Drawing more of him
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
1. **The icon:** its words go under `gear` in `images.json`. [Try a few seeds](../../../../docs/ART_DIRECTION.md#trying-seeds):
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

Finish with [the usual checks](../../../../docs/ART_DIRECTION.md#before-it-goes-in). Look at the Look page (`sub=3 worn=armor_4`) and a capture of a run and a swing.

### Sitting by the fire
At [the camp](../../../../docs/CAMP.md) he sits leaning back with one knee up (`SeatedHero`). It's a single still body for each armor and his coat, and a cape
(`tools/art/sit.py`, from PixelLab's edits in `images.json` under `sit`). His usual head and headgear go on top, moved to fit, so hair, hoods and helms need no drawing;
only a mantle's front is cut short above his lap. He breathes by a pixel's movement of the head. A new armor needs one more edit of `sit/armor_2`,
and a black one its two shades in `BLACK`, or its plates pass for outline and leave holes; if the black has a tint or a scale pattern, name it in `SCALES` too.
A red or magenta one also needs its grade beside 5 and 8 where `sit.py` and `armor.py` call `is_red`, or its red is taken for the cape and the collar.

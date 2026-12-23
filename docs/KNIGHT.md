# The knight

How he looks and is put together: his body, armor, capes, hair and outfits, and how to draw more. What he holds is in
[Weapons](WEAPONS.md). What the player can pick, and how outfits are earned, is in
[Customization](GEAR_AND_CUSTOMIZATION.md#5-character-customization).

![The knight in each grade's armor, with the one star weapon and both icons](screenshots/armor.png)

## Who he is on screen
A small swordsman in the anime style: big head, spiky hair over his face, a long coat and a red cape. He faces right, stands about
38 pixels tall in a 64×64 frame, feet on row 59, with an ink outline (`#0b0c10`).

**Never changes**, whatever he wears: his face, size, 16 poses and their places, and the hand that holds the weapon. Everything
else is a layer over that.

![Idle, run and attack](screenshots/hero-sample.gif)

## Layers
He is a stack of sheets with the same frames, so any armor goes with any cape, hair, outfit and weapon. Bottom to top
(`HeroLook.LAYERS`, `HeroSprite`):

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

## The armors
One per grade, seen from the side on him and from the front on the icon. The two are separate drawings and must match in color,
material and the shoulder plate.

| Grade | Name | On him |
|---|---|---|
| Rusted | Coat | Worn brown leather, patched, a small leather shoulder pad |
| Iron | Greatcoat | Dark charcoal coat, a riveted iron shoulder plate |
| Steel | Brigandine | Steel plates over blue cloth, polished shoulders and greaves |
| Moonsteel | Mantle | Violet tunic, pale lavender plates, silver trim; a violet cape of its own |
| Ashen | Warplate | Ash-grey plate, a thin orange edge, a round grey shoulder plate |
| Abyssal | Shroud | Black with glowing crimson cracks and ragged cloth; a black cape of its own |
| Hallowed | Aegis | Ivory white plate, gold trim, a tall golden shoulder plate |
| Eclipsed | Nightplate | Plain black plate, a black shoulder plate with a teal edge |
| Primordial | Carapace | Dark magenta plate, hot pink edges; a magenta cape of its own |

The picked cape color shows on every armor, and his collar and trim follow it.

## The outfits
Fabric and metal look used, colors stay muted, and one detail glows at most. Hoods and helms replace his hair; the mask and the crown go over
it; a mantle replaces his cape. The armor always stays.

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
1. **The icon:** its words go under `gear` in `images.json`. [Try a few seeds](ART_DIRECTION.md#trying-seeds):
   `python3 tools/art/pixellab.py --tries gear armor_4 101 102 103`.
2. **On him:** its words go under `worn`, naming the same colors and shoulder plate as the icon. Try several seeds:
   `--tries worn armor_4 601 602 603`. Look for one that keeps his hair, cape and poses in every frame.
3. `--pick` both, and put their seeds in `images.json`.
4. Build: `python3 tools/art/armor.py && python3 tools/art/gear_icons.py`.
5. Look for flicker: `python3 tools/art/knight_preview.py out.gif --strip strip.png`. The strip has every idle and run frame
   side by side.
6. Fix what's left in `armor.py`, before paying for more tries:
   - `FIXES`: bits of navy coat, brown boot or red hem that PixelLab left, recolored by grade.
   - `PLATES`: a shoulder plate drawn in code at the same place in every frame, when PixelLab's one jumps.
   - `OWN_CAPE`, `DYED_CAPE`: an armor drawn with its own cape. Also list it in `HeroLook.OWN_CAPES` with its collar color.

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
At [the camp](ART_DIRECTION.md#the-camp) he sits leaning back with one knee up (`SeatedHero`). It's a single still body for each armor and his coat, and a cape
(`tools/art/sit.py`, from PixelLab's edits in `images.json` under `sit`). His usual head and headgear go on top, moved to fit, so hair, hoods and helms need no drawing;
only a mantle's front is cut short above his lap. He breathes by a pixel's movement of the head. A new armor needs one more edit of `sit/armor_2`,
and a black one its two shades in `BLACK`, or its plates pass for outline and leave holes.

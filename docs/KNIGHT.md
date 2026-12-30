# The knight

How he looks and is put together: his body, armor, capes, hair and keepsakes, and how to draw more. What he holds is in
[Weapons](WEAPONS.md). What the player can pick, and how keepsakes (`Outfits` in the code) are earned, is in
[Customization](GEAR_AND_CUSTOMIZATION.md#5-character-customization).

![Idle, run, his blows with a sword, a naginata, a greataxe and a partisan, cast, raise, ram, hit and death](screenshots/knight.gif)

The knight he replaced, with his art, scripts and recipes, is kept in [`tools/art/archive/old_knight/`](../tools/art/archive/old_knight/README.md). Nothing in the game uses it.

## The rig
What the game knows about his art is data: `rig.json` beside his sheets, read by `HeroRig`, which lists every field. They're in `assets/sprites/player/`.
Everything that shows him follows it: battle, portrait, Look page and camp.
- **A slot is a folder of sheets.** `slots` gives their order, bottom to top.
- **A piece fills every slot that has a sheet of its name** (`<slot>/<piece>.png`), over what an earlier piece put there: the plain body, plain cape, hair,
  clothes, then the keepsake (`HeroLook.worn_pieces`). So a piece covers as little or as much of him as it was drawn for, and what it leaves out falls back to the
  plain one. No code lists which piece goes where.
- **An animation is a list of cells**, with where his weapon is in each.
- **A stance is how he holds what's in his hands.** `stances` names one for a weapon, and an animation called `idle/two_hands` is the one he does in it. What a stance
  has none of he does as usual, so a new stance can start with one animation. With his hands empty (walking into camp) he's in `empty_hands`.

## Who he is on screen
A stern young swordsman with messy navy hair, bold steel plates, a crimson scarf over his chin and a ragged cape. He stands 41 pixels tall, among the enemies' 39 to 42, with
their hard outline and contrast. He faces right in a 64×64 frame, feet on row 59. He moves calmly: short steps, small swings, and arms that rise with his breath and swing as he jogs. His weapon is held out in front of him in his far hand, or in both, angled up and clear of his face; a big axe or hammer rests on his shoulder.

He's made so that clothes and movement never have to be drawn together. It rests on one idea: **PixelLab animates a bald mannequin whose every part has its own color**, so the scripts know which pixel of each frame is
which part, and how that part is turned. A piece of clothing is then *one* drawing of him standing, and is laid on every pose.

![His whole wardrobe, a piece at a time](screenshots/wardrobe.png)

| Picture in `tools/art/pixellab/player/` | What |
|---|---|
| `base.png` | Him in steel plates, standing (48×48). Every piece is an edit of it |
| `mannequin.png` | The same body in its colors, bald, with a pale pink cape and a pale blue scarf (`mannequin.py --master`). Every animation starts from it |
| `<animation>/NN.png`, `sitting.png` | The mannequin moving, and sitting |
| `clothes/`, `heads/` | The pieces, one drawing each, and for an armor two: `_stride` is drawn from `_fit` |

**His slots:** cape, legs, boots, body, arms, gloves, scarf, face, hair, gear, shoulder, arc, weapon, hand. An armor fills seven of them,
and each could come from another armor. The scarf takes the cape's color, and stays on without a cape.
Every armor also comes with [a scarf and cape of its own](#the-armors), worn when the Look page's Cape says "Armor's own".

**His animations:** idle, run, raise, ram, hit, death, cast, sit, and [his blows](WEAPONS.md#how-he-attacks): attack, attack_rise, attack_sweep, thrust (with any weapon, for skills), stab, stab_high and
stab_low. All are in `ANIMS` in `mannequin.py`, and `COMBOS` there says which blows take turns.

**His stances** (`STANCES` in `player.py`): one hand (most weapons), two hands (spears and everything else on a long shaft), heavy (big axes and hammers) and empty hands. For two hands on a shaft nothing is drawn:
`hold` in `mannequin.py` lays his near arm anew on the mannequin, from the shoulder to a fist on the shaft, and every armor follows it.
Only the three heavy blows are drawn with both fists together. Between them a heavy weapon lies over his shoulder (`CARRY`): such an animation is `carried`, which stacks the weapon
on the shoulder plate and behind his scarf and head (`CARRIED` in `player.py`), slides it back through his hands and tips the plate back, so that its wing or horn still shows.

[His weapons](WEAPONS.md) are drawn once at each angle he uses. The rig says where his hand is, so a weapon needs nothing for a new animation.
His fist closes on the handle, below the guard: a sword whose guard would lie under it is slid forward in `SLIDE` in `player.py`.

**Sitting by the fire:** at [the camp](CAMP.md) he sits leaning back with one knee up (`SeatedHero`). It's the animation `sit`, one still frame, so all he wears follows by itself. He breathes by a pixel's movement of the head.

**Colors:** every sheet but the weapons' is *indexed*. The red channel holds a color slot, and the `.json` beside a sheet says each slot's color and its material: hair, skin, eyes, coat, scarf (the cape),
collar, armor, blade, or none, which keeps its color. The game moves all shades of a material together (`HeroLook.shift`), so the shading survives. A sheet has room for 63 colors.
The first hair color is the one he's drawn in (`as_drawn` in `rig.json`); the others recolor it.

### Adding to him
Each drawing costs 1 generation. Its words go in `images.json`: try seeds with `--tries`, keep one with `--pick`.
- **Clothes:** `player/clothes`, named in `CLOTHES` in `player.py` (an armor per grade is there by itself). [How an armor is drawn](#drawing-an-armor), step by step.
- **Hair, hood or helm:** `player/heads`, then `HAIR_STYLES` in `HeroLook` (at the end, since saves hold its number) or `HOODS`. A mask or crown goes in `OVER_HAIR`. Ask for a helm with "no hair showing", or his hair sticks out of it.
- **Mantle:** a line in `CAPES`: four tones and a hem. The scarf that goes with it follows, and nothing is drawn. An armor's own scarf and cape: [step 6](#drawing-an-armor).
- **Keepsake:** its headgear, mantle or both under one name, then a line in `Outfits.LIST`: `hides_hair`, `over` (it has a `gear/` sheet) and `mantle`
  (his collar's color). `tests/test_hero_look.gd` checks that each shows.
- **Animation:** `anims` of `player`. Call his limbs by color ("the red fist on the yellow arm"), or PixelLab moves the wrong one. Never mention a weapon, or it
  draws one: say the magenta fist is empty. Ask for small, calm movements, or for a blow a firm and clear one. Then list its good frames in `ANIMS`
  with the weapon's angle in each. Every piece follows by itself. If lines of speed or scraps of cape are left on him, name it in `UNTIDY`.
- **Blow:** an animation as above, whose `hit` is its third frame. Put it in `COMBOS`, and give the frame it lands on and the next one their light in `SWEEPS` or `DARTS` in `player.py`.
  A stance without its own version shows the usual one.
- **Stance:** give the weapons' ranks a name in `STANCES`, and list its animations in `ANIMS` as `idle/<name>` and so on, with `drawn` for frames as they are or
  `both` for two hands on the shaft: the weapon's angle, how far the front hand is moved, and how far behind it the other one grips.
- **Slot:** add it to `SLOTS` and write its sheets.

Then `python3 tools/art/player.py` (or with the names of the pieces to build), and look at them with `player_preview.py`: `--anims` for every frame in a look, `--pieces` for the
whole wardrobe, `--gear` for every armor with its weapons and icons, `--poses` for the poses that go wrong first, `--mixed` for random mixes, `--weapons` for every weapon in his hands and `--beside` for him among the enemies.
Finish with [the usual checks](ART_DIRECTION.md#before-it-goes-in): the Look page (`sub=4 worn=armor_4`) and a capture of a run and a swing.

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
biggest shoulders. Black, white and pale metal carry most of them; the grade's color is kept for the glow and the edges.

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

**The scarf and cape each comes with**, humble at first and grander with the grades (`tools/art/capes.py`):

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

A cape color picked instead shows on every armor. Either way his collar, his trim and the red cloth on his armor follow it; only Abyssal and Primordial keep their own.

## The keepsakes
Fabric and metal look used, colors stay muted, and one detail glows at most. Hoods and helms replace his hair; the mask and the crown go over
it; a mantle replaces his cape. The armor always stays.

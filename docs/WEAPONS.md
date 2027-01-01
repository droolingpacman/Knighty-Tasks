# Weapons

How the knight's weapons look, how he holds and swings them, and how to make more. What a weapon does for his stats,
and when it's found, is in [Gear](GEAR_AND_CUSTOMIZATION.md#2-gear). The knight himself is in [The knight](KNIGHT.md).

![Every weapon: icon, outline, in his hands and landing a blow](screenshots/weapons.png)

## The rules
- **One weapon per rank.** The four stars of a grade are four different *kinds* of weapon (a sword, a mace, an axe, a
  halberd), never one weapon with a bigger guard. They share only the grade's material, colors and mood.
- **Outline first.** Each can be told from the others in solid black, then by color.
- **One star is the plainest**, usually a sword. Two and three stars change the kind. **Four stars is the grade's
  showpiece** and gives off particles.
- **One outline, two uses.** The icon and the weapon in his hands are drawn from the same shape, so they always match.
  Never paste an icon into his hand.
- **Held, not stuck on.** His gloves close over the grip. The cutting edge is on the side that leads the swing. Nothing
  near his hand is big enough to cover his face.
- **Grander with the grade:** Rusted is farm tools and scrap, Iron and Steel are soldiers' arms, and from Moonsteel up
  the shapes turn strange and glow.

## The grades
A new weapon takes its colors from its grade's row. The glow, which colors the slash and the thrust, is `HeroLook.BLADE_BY_GRADE`.

| Grade | Material and mood | Metal, edge or light | Grip and fittings | ★ | ★★ | ★★★ | ★★★★ |
|---|---|---|---|---|---|---|---|
| Rusted | Pitted scrap iron and raw wood | `#b0a89c`, rust `#b06030` | wood `#7c5434` | Shortsword | Hatchet | Spiked Club | Pitchfork |
| Iron | Plain grey soldiers' steel | `#a8aeb8`, `#e4eaf2` | dark wood `#604230` | Arming Sword | Mace | War Axe | Halberd |
| Steel | Bright and knightly, with blue | `#ced6e4`, `#f0f6fc`, blue `#48a4fa` | blue leather `#3c4e8c` | Longsword | Rapier | Warhammer | Partisan |
| Moonsteel | Pale curves, moon shapes | `#d4c4f6`, white | violet `#7a4cb0`, pale gold `#e2ce8c` | Katana | Naginata | Crescent Axe | Ringblade |
| Ashen | Charred metal with fire in it | `#828692`, fire `#ff9e28` | wood `#604232`, gold `#ecb84c` | Emberblade | Censer | Greataxe | Flamberge |
| Abyssal | Black glass, jagged red edges | `#4a3e58`, `#ff3434` | dark haft `#56323e` | Voidglass Edge | Trident | Thornmaul | Twinfang |
| Hallowed | White and gold, suns and wings | `#fffdf4`, gold `#ffdc6e` | ivory `#faf6e8` | Greatsword | Morningstar | Crozier | Lance |
| Eclipsed | Black steel, cold teal edge, black sun | `#545a70`, `#28f0e2` | `#4a4e60` | Reaver | Kris | Orbstaff | Harvester |
| Primordial | Raw magenta crystal, white-hot core, loose shards | `#ff54ba`, `#fffcff` | `#96307a` | Worldcleaver | Starhammer | Riftspear | Genesis Axe |
| Wyrmforged | Dragon bone and scale, ivory with lime fire along the edge | ivory `#f0e8cc`, scale `#425c3a`, `#b4ff28` | dark hide `#564e38` | Fang | Jawbone | Wingblade | Dragonbreath |

## How he attacks
Every weapon has three blows that take turns (`COMBOS` in `mannequin.py`, `HeroRig.blow`), each following from where the last one ended:

| Weapon | First | Second | Third |
|---|---|---|---|
| In one hand, or both on a long shaft | A chop from above | A cut rising from the ground | A level sweep, turning his whole body |
| Pointed (Pitchfork, Rapier, Partisan, Trident, Lance, Riftspear, Dragonbreath) | A straight thrust | One from the shoulder, down into them | A long, low lunge |
| Heavy (Warhammer, Crescent Axe, Greataxe, Thornmaul, Starhammer, Genesis Axe) | A smash from overhead that ends in a crouch | A heave from the ground up, onto his toes | A wide swing round from behind his back |

- **They only look different.** Each lands on its third frame, 20 frames a second, so timing and damage never depend on the weapon or the blow.
- **A swing leaves an arc of light** in the grade's glow, along the way the blade went. A thrust leaves a dart. A weapon with a chopping blade swings, even on a pole
  (the Halberd, the Naginata).
- **Heavy weapons show their weight:** he carries them over his shoulder in both hands, behind his head, stays down a moment after a smash, and lifts the weapon back up
  after each blow. The arc is bigger, and each hit shakes the screen a little (`HEAVY_SHAKE`). Small axes and maces stay in one hand.
- **A slow blow he raises his weapon for** always comes down as the first of the three, and the combo goes on from there.

## Four star particles
They come off points on the weapon's own outline and follow it. They are whole pixels of his, never over his face, more
of them in the later grades and while he attacks. The numbers are `WeaponMotes.KINDS`.

| Grade | Particles | Grade | Particles | Grade | Particles |
|---|---|---|---|---|---|
| Rusted | Falling rust flakes | Moonsteel | Moonlight drifting up | Hallowed | Light lifting off |
| Iron | Sparks off the edge | Ashen | Rising embers | Eclipsed | Cold teal smoke |
| Steel | Blue glints | Abyssal | Red drips | Primordial | Pink and violet stars |
| Wyrmforged | Lime dragonfire, forward and up | | | | |

## Files
| File | What it holds |
|---|---|
| `tools/art/weapon_shapes.py` | Every outline as flat colored parts, in rank order. **This is the master** |
| `tools/art/weapons.py` | Draws an outline at any size and angle, names the weapons he thrusts with (`THRUSTS`), and makes the sketches PixelLab shades |
| `tools/art/player.py` | Makes the held sheets, and says which are held in both hands (`STANCES`) or slid through his fist (`SLIDE`) |
| `tools/art/pixellab/weapons/` | `sketch*.png` (from the outlines) and `shaded*.png` (PixelLab's shading: the icons). `SHEETS` says which rank is where |
| `tools/art/gear_icons.py` | Cuts the icons from `shaded*.png` |
| `assets/sprites/player/held/` | A sheet per rank: the weapon once at each angle he holds one at. `player/rig.json` says where it goes in each frame, and where particles start |
| `assets/sprites/camp/weapons.png`, `weapons_snow.png` | Each standing in the ground at [the camp](CAMP.md#how-it-looks), made by `camp.py` from the same outlines |
| `scripts/systems/gear_db.gd` | Names (`NAMES`), and the icon of any item (`GearDB.icon`) |
| `scripts/battle/hero_sprite.gd`, `weapon_motes.gd` | Show the held weapon and its attack; draw the particles |

A rank is grade × 4 + star − 1, from 0. Saves hold the rank, so a new look or name changes no save.

## Making or changing a weapon
1. **Pick the kind and the name.** Check that no other weapon of the grade, or a neighbor grade, has that outline.
2. **Draw the outline** in `weapon_shapes.py`, in its rank's place. A point is *(along, across)* in his pixels, from where
   his hand grips:
   - Along runs from the pommel (about −8 for a sword, −12 for a pole) to the tip, at most 35. A sword's
     blade starts at about 3, a pole weapon's head at about 14.
   - Across above 0 is the cutting edge. Before 8 along, stay within about 6 either way, or it covers his face.
   - `bar`, `mirrored`, `curve`, `disc` and `star` save typing. A part in the color `HOLE` cuts through.
   - A head or a creature needs its parts apart to read: the Dragonbreath was a blob until its jaws were open 4 pixels to each side of the flame.
   - Details under 2 pixels wide are lost. Two or three colors and one accent are enough.
3. **Pointed?** Add its rank to `THRUSTS` (and its name to the list in `test_pointed_weapons_thrust`).
   A long shaft, or a big axe or hammer? Add it to `two_hands` or `heavy` in `STANCES` in `player.py` too (a heavy one also to the list in
   `test_only_big_axes_and_hammers_are_heavy`), and he holds it in both hands. A sword whose guard lies under his fist is slid forward
   in `SLIDE` there.
4. **Build and look** (free, repeat until it's right):
   ```
   python3 tools/art/weapons.py --sketch && python3 tools/art/player.py
   python3 tools/art/player_preview.py --weapons out.png
   ```
   The picture has the solid outline of each, him holding it and a blow.
   The icons in it are still the old ones until step 5. Check the outline, the grip, his face and the size.
   Show the user the shapes before paying for the shading.
5. **Shade the icons** with PixelLab, a few seeds at a time ([how](ART_DIRECTION.md#trying-seeds)):
   ```
   python3 tools/art/pixellab.py --tries weapons shaded_stars 706 707 708
   python3 tools/art/pixellab.py --pick weapons shaded_stars 706
   python3 tools/art/gear_icons.py
   ```
   A picture is shaded whole. A grade past the first nine has one of its own, `shaded_grade_<grade>` with its four weapons: copy the entry of `shaded_grade_9` in `images.json`, make it an
   edit of `weapons/sketch_grade_<grade>`. In the first nine, `shaded` holds the one star weapons and `shaded_stars` the rest, and the other weapons on it
   change slightly too: to keep them, copy only the new 32×32 cell into the old picture, and say so in its
   `description` in `images.json`. Pick the seed that keeps the shapes and adds no speckle.
6. **Name it** in `GearDB.NAMES`.
7. **Stand it at the camp:** run `python3 tools/art/camp.py`. Look at it there in `assets/sprites/camp/weapons.png`, and
   [change how it stands](CAMP.md#changing-the-shops-front-or-the-weapons) if head down makes no sense for it (`UPRIGHT`), or it's blunt and rests on its head (`RESTING`). A head with a face or a fire in it stands `UPRIGHT`.
8. **Check it** in the game, with [the usual checks](ART_DIRECTION.md#before-it-goes-in):
   `tools/dev/screenshots.sh capture out.gif 60 2 1 sub=4 allgear weapon=RANK`.

**Particles for something new:** add or change a row of `KINDS`. Short lives (under a second) keep them close to the weapon;
long ones look like loose dirt.

## What didn't work
- Three stars as bigger versions of the first: they read as the same weapon.
- PixelLab drawing him with each weapon: size, grip and even the direction of the blade changed from try to try.
- Asking PixelLab for a new shape: it's good at shading an outline that's already right.
- Particles behind him: a wide blade hides them. In front of him: they cross his face, so those are skipped.

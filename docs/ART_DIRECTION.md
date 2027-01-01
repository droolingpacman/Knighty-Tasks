# Art Direction: Knightly Tasks

The style everything shares, how art and sound are made, and the lands, shop and crests. The rest has its own document:

| Document | Holds |
|---|---|
| [The knight](KNIGHT.md) | His layers, armor, capes, hair and keepsakes, and how to draw more |
| [Weapons](WEAPONS.md) | His weapons, his attacks, the four star particles, and how to make more |
| [Vesper](VESPER.md) | The shopkeeper, and how to draw her outfits |
| [Alistair](ALISTAIR.md) | The owl at the camp: its character, voice and looks |
| [The Shade](SHADE.md) | The second guide, not in the game yet: his story, voice and look |
| [The camp](CAMP.md) | The clearing by the shop: what happens there, its look, and how to add to it |
| [Menus](MENUS.md) | The UI kit, pages, fonts and sizes |
| [The forge](FORGE.md) | Our own tool that draws pixel art from code, and its rules |

**One-line pitch:** gritty, dark-fantasy pixel art with an anime edge. A lone swordsman climbs a ruined world
floor by floor, framed by cold, glowing "system" menus, like being trapped inside a game that's trying to
kill you.

**Inspiration, not imitation:** the mood takes cues from Sword Art Online's "trapped in a VRMMO" feel, pushed
darker and dirtier. None of its characters, names, locations, logos or UI are used; all art and sound in
this project is original. Names are original too, and gritty (gear runs from Rusted to Wyrmforged).

---

## Mood keywords
Grim · weathered · lonely · determined · cold neon against rust and ash · anime silhouettes · bloodied steel

## Visual pillars
1. **Two worlds collide.** A muted, desaturated fantasy world (ash, rust, stone) overlaid with crisp, glowing
   cyan "system" UI: HP bars, damage numbers, level-up popups, the task checklist.
2. **Readable silhouettes.** Characters must read at small sizes: long coats, big swords, sharp hair shapes.
3. **Wear and tear.** Chipped armor, torn cloth, cracked stone. Nothing looks new.
4. **Light is precious.** Mostly dark scenes; light comes from the moon, torches, glowing blades and the UI.

## Palette
| Role | Color | Hex |
|---|---|---|
| Void / background | Near-black blue | `#0d0f14` |
| Stone / ruins | Charcoal | `#1f1d24` |
| Ground / dirt | Burnt umber | `#221e1c` |
| Steel | Cold grey | `#6b7480` / highlight `#a3adba` |
| Blood / danger | Deep crimson | `#8e1b1b` |
| System UI glow | Cyan | `#4fd1e0` |
| Gold / rewards | Tarnished gold | `#c9a24a` |
| Text | Bone white | `#d8d4c8` |

## The grades
Gear, skills, crests and glows all use the grade's color (`Balance.GRADE_COLORS`), and gear its material. A grade is told by both.

| Grade | Color | Material | Rings and amulets |
|---|---|---|---|
| Rusted | Grey | Scrap iron, raw wood, worn leather | Crude: a bent copper band, a fang on a cord |
| Iron | Green | Plain grey metal; green only as a gem | Simple silver with a green gem |
| Steel | Blue | Bright steel, blue cloth and gems | Polished steel, a seal and a shield, blue gems |
| Moonsteel | Purple | Pale lavender metal, violet cloth | Dark metal with violet light |
| Ashen | Orange | Charred grey metal, embers, gold fittings | Gold suns with orange gems |
| Abyssal | Crimson | Black glass and bone, red cracks | Skulls and hearts, glowing red |
| Hallowed | Pale gold | White and gold | Halos and reliquaries |
| Eclipsed | Teal | Black steel, thin teal light | Black suns and moons rimmed in teal |
| Primordial | Magenta | Living crystal and shell, white-hot inside | Serpent and seed, blazing pink |
| Wyrmforged | Acid lime | Near-black green dragon scale, ivory bone and fangs, lime dragonfire | Claws round a lime gem, a dragon's eye |

## Technical specs (so the art drops straight into Godot)
| Asset | Size | Notes |
|---|---|---|
| Hero sprite | 64×64 px frame | Facing right, 41 px tall, feet on row 59. [His animations](KNIGHT.md#who-he-is-on-screen) are listed in `rig.json` |
| Regular enemies | 64×64 | About the hero's height (beasts are wider), facing left. Walk, attack and death, 9 frames each, the first being the standing pose ([Enemies](#enemies)) |
| Bosses | 128×128 | About twice the hero's height, drawn at the same pixel size as he is, with a special attack as well |
| Treasure chest | 64×72 | The chest ending each lap, about the knight's height, at a slight three-quarter angle with its front and lock turned toward the knight coming from the left: closed, then open in a burst of light that fades to a glow (4 frames) |
| Background layers | 360 px tall, tileable horizontally | 3–4 parallax layers: sky, far ruins, near ruins, ground |
| UI icons | 32×32 | Resources (Gold, Stars, Ingots, Scrolls, Hearts, Crystals) and the EXP orb |

- PNG with transparent background, **no anti-aliasing / no blur**, limited palette (≈16–32 colors for code-drawn
  art; up to 63 for a PixelLab character, the most the hero's palette texture holds).
- Sprite sheets laid out as a single horizontal row per animation.
- Godot is already set to "nearest" filtering, so pixels stay sharp when scaled up.

## How the art is made
Characters, the treasure chest, the Shop and most icons are drawn by [PixelLab](https://www.pixellab.ai) (AI pixel art) through
its API; everything else is drawn by code. All of it lives in `tools/art/` (requires Python 3 + Pillow). Change a script and run
`tools/art/build_all.sh` to regenerate everything; every frame updates together. That never calls PixelLab:
its raw frames are kept in `tools/art/pixellab/`.

### Which tool first
The forge is free and has no limit, PixelLab has a monthly one, so a new picture starts in [the forge](FORGE.md) wherever that can draw it:

| The picture | Where |
|---|---|
| Tools, vessels, jewels, furniture, camp pieces, wood, stone, metal, bone | The forge, to the end. PixelLab only if the user isn't satisfied |
| Something the game has, made better | The forge, [drawn over](FORGE.md#three-ways-to-draw) the old picture |
| An idea still open: which object, what pose, which colors | The forge first, several rough versions for the user to pick from. Then finish the pick here or in PixelLab |
| A forged piece that's right in shape and color but plain | [PixelLab finishes it](FORGE.md#from-the-forge-to-pixellab) |
| A land | The forge, [painted](FORGE.md#three-ways-to-draw) with its kit |
| Faces, people, foliage, big attacks and deaths, new creatures | PixelLab |
| Many small pictures that needn't match anything | PixelLab, [as a batch](../.claude/skills/art-batch/SKILL.md) |

Knight, Vesper, Alistair and weapons keep their own recipes, whatever this table says.

### With PixelLab
**Characters:** `characters.json` describes each one in words (looks, size, facing, and each animation's
action and frame count). `pixellab.py` draws the new ones and keeps their frames. It needs the PixelLab key,
saved as a network secret for `api.pixellab.ai`, and costs about 2 generations per character plus 1 per
animation. `characters.py` turns the frames into sheets. At about 40 px PixelLab leaves weapons out, so a
spec can name a sword: it is painted into the hand of the first frame and the animations start from it.

**Props:** `props.json` describes each state of a prop in words (the chest closed and open). `pixellab.py`
draws each state as a PixelLab map object, 1 generation each, the later states taking their colors from the
first so they match. Map objects at 64 px came out far better than smaller ones, which lost their outline.
PixelLab draws them looking slightly down, so a box's base is a V; asking for a level side view in words
doesn't change that, and an edit that shut the open chest's lid levelled the base but lost the lock and
detail. So the art script sinks each prop into the road instead (see `chest.py`).

**Single images:** `images.json` describes pictures drawn in one go (the shopkeeper, the shop's shelves,
the icons), 1 generation each, the animations made from one, and edits of one picture. PixelLab's *pixen* model
drew the clearest faces and emblems at these sizes; its Pro Flash model came out darker and muddier at five times the
price. Icons that name one object and say "no people" come out plainest.

### Trying seeds
The same words with another seed give another drawing, so try a few and pick by eye:
1. Write the image's words in `images.json`: what it is, its colors and material, and what must stay the same.
2. `python3 tools/art/pixellab.py --tries FOLDER IMAGE SEED SEED SEED` draws each (1 generation) into `candidates/FOLDER/` and
   puts them side by side in one picture. A seed that's already there is kept, not drawn again: after changing the words, use new numbers.
3. `python3 tools/art/pixellab.py --pick FOLDER IMAGE SEED` puts the best in place. Set its `seed` in `images.json`.
4. Leave the good spares in `candidates/`, delete the side-by-side picture and the bad ones.

**Many pictures, or many ideas for one?** Draw them as a batch: up to 64 different ones for 10 generations, or four for 1. When it fits and how: the [`art-batch` skill](../.claude/skills/art-batch/SKILL.md).

**Half right?** Don't start over: make the next try an edit of it (`"edit_of": "candidates/FOLDER/IMAGE_SEED"`), naming the one thing to change and everything to keep. That try stays in `candidates/`, since the words now start from it.

A seed gives nearly the same picture again, not exactly. So **the saved drawing is the record**, and it's committed; the words and seed are for
making the next one. PixelLab is best at shading or changing a picture that's already right, and worst at exact shapes, small sizes and the same thing twice.

### A new icon
All are 32×32 on their own words in `images.json`: one object, centered, bold, a thick dark outline, no text. Add it to its folder, try seeds, then
run its script:
- **Ring or amulet** (`gear`, `gear_icons.py`): the material and color of its [grade](#the-grades). Its look can't be told by outline
  alone at this size, so let the gem and color do it.
- **Skill** (`skills`, `skill_icons.py`): what the skill does as one object, not a scene and no people. The script cuts it out and frames it in the grade's color;
  a cooldown number must read on top.
- **Drill or Technique** (`training` and `techniques`, `technique_icons.py`): the thing itself, plain and a little realistic: a dumbbell, a flail, a cleaver in a chopping block. Nothing
  cartoony, no two objects passing through each other, and no effect that needs explaining. The row frames it in its path's color, so the picture has no frame.
- **Resource or stat** (`resources`, `icons.py`; `stats`, 24×24, `nav_icons.py`): one plain thing in bright clear colors.
- **Bottom tab or top bar menu** (`nav`, `nav_icons.py`): see [the menu icon look](#the-menu-icon-look).
- **Menu symbols** at 16×16 are drawn in code (`nav_icons.py`): PixelLab needs 32×32 to stay plain, and came out busier at 24.

### The menu icon look
The five bottom tabs, Past pages, Settings, Vesper's Favors, Last Light and the sack of time-away earnings are one settled set, and a new page's icon joins it:
- **A worn, solid thing from the knight's world**, not a flat symbol: leather, steel, wood, gold rivets and corners, with shading and small
  details, inside a thick dark outline that fills the frame. An idea is given a body: Skills is a bolt set in a rune circle, Self a knight with a flame in his chest.
- **One bright spot** on darker materials says what it's for: the green check, the flame, the white bolt, the gem on the clasp.
- **Colors** come from the [palette](#palette): crimson, tarnished gold, steel, brown leather and wood, with violet for magic.
- **32×32, shown at 2×** (64 px; the sack at 3× over the battle). At 24×24 PixelLab's came out busy, and at 16×16 only code-drawn symbols read.
- **It must read dimmed**, as a closed tab is, and beside the others. The script stands a tab on the frame's bottom edge so all five share a
  line; a menu icon is centered.
- **Draw six seeds and show the user the board to pick from.** When two are liked, an edit can join them: Self is `self_flame` given the
  helmet (`edit_of` in `images.json`).

### The app icon
Vesper's lantern, the same drawing that opens her Favors, on a night blue-black with a faint violet glow. `app_icon.py` makes every form of it:
- **Two layers**, the lantern and the glow, which Android cuts round or square. A layer is 54 art pixels wide, of which a round icon shows a circle of 36: the
  lantern just fits, so it can't grow and nothing fits beside it. Android promises only a circle of 33, so a phone with an odd shape may trim its ring or foot. Pixels are
  scaled by whole numbers.
- **One color** for tinted icons and the reminders in the status bar: a lantern drawn by hand in 24×24, as the real drawing turns muddy without its colors.
- **The start-up screen**: the lantern on the darkest of the same night, in the place and at about the size Android shows it just before.

`python3 tools/art/app_icon.py --preview OUT` shows them as a phone does, large and at real size. They come with an APK only, so a change to them, or to the
lantern in `nav_icons.py`, needs [a new base](DESIGN.md#updates).

### Before it goes in
1. `tools/art/build_all.sh`, then `python3 tools/art/check.py`: it rebuilds everything in a copy and lists any art that isn't what its script makes.
2. `godot --headless --import`, then the tests.
3. Look at it in the game: a screenshot, and a capture if it moves. Judge it at the size it has on the phone.
4. Commit the words, the PixelLab drawing, the script and the built art together.

### The scripts
| Script | Makes |
|---|---|
| `pixel.py` | Shared drawing tools: canvas, lines, polygons, dithering, auto-outline |
| `pixellab.py` | Draws and animates the characters in `characters.json`, the props in `props.json` and the images in `images.json`, with PixelLab (only those not drawn yet; `--tries` and `--pick` to choose a seed; `--sheet` for [many at once](../.claude/skills/art-batch/SKILL.md); `--redo-anims` redraws a character's animations) |
| `forge.py` and the other `forge_*.py` | [The forge](FORGE.md#files): art sculpted or drawn in code, into `tools/art/forged/` |
| `characters.py` | Sheets from PixelLab's frames: [the enemies](#enemies) and their measures, and the shared tool that indexes the knight's sheets |
| `weapons.py` | Draws the [weapons](WEAPONS.md#files) from the outlines in `weapon_shapes.py`, for `player.py` and `camp.py`, and the sketches their icons are shaded from (`--sketch`) |
| `check.py` | A check, not art: that all the art is what its scripts make |
| `mannequin.py`, `player.py` | [The knight](KNIGHT.md#who-he-is-on-screen): the first reads the color-coded frames, the second makes his sheets, the weapons in his hands and `rig.json` |
| `capes.py` | The scarf and cape each armor comes with, for `player.py` |
| `player_preview.py` | A check, not art: the knight's frames, pieces, mixes and weapons, and him beside the enemies |
| `forge_lands.py` | The fourteen [lands](#biomes), five parallax layers each (sky, far, mid, fog, ground), and the library's flying books, painted with [the forge](FORGE.md)'s kit. `--preview OUT.png` puts a fight in each |
| `cats.py` | The two roadside cats (32×24, facing left, 14 poses: sit, blink, meow, groom, sleep, startle, run, jump, stretch). Poses are drawn once as character maps; the tortoiseshell Maine Coon gets mottled patches, ear tufts and a plume tail, the tuxedo white paws, chest and chin and a stub tail |
| `icons.py` | Resource icons from PixelLab: coin (Gold), heart, ingots, scroll, crystal, star, and the violet EXP orb kills drop (32×32) |
| `gear_icons.py` | The gear icons from PixelLab (32×32): a weapon per rank, and an armor, ring and amulet per grade |
| `nav_icons.py` | Menu icons. From PixelLab (32×32, shown at 2×): the five bottom tabs (open book with a check, a helmeted knight with a flame in his chest, sword over shield, lightning bolt in a violet rune circle, a tent with a fire before it), the top bar menu's Past pages (a closed book, a gem on its clasp) and Settings (a steel cog with gold rivets), and Vesper's lantern, which opens her Favors over the battle (its iron recolored to match [hers](VESPER.md#how-she-looks)), Last Light's scroll with a flame on it, and the leather sack of coins with an EXP orb on top. Drawn in code (16×16, shown at 3×): the top bar's menu bars, the AUTO button's small cog (it turns at 2×, too small for the Settings one), the red alert dot, the expand/collapse chevrons and the ones for the month before and after, the daily chest, open and shining, and the symbols the body font lacks (quill for edit, red X for remove, check mark, crossed swords for power and bosses, fleur-de-lis for trials). From [the forge](FORGE.md), shown at 2×: the Ledger's marks, a flame for a streak and a push pin for a pinned task, the eleven holidays of Past pages (14×14), and the brass padlock on what isn't open yet (3× in a Form's slot). From PixelLab (24×24, shown at 2×): the Hero growth stats (sword, heart, green cross, bullseye, starburst, winged dagger; training adds a cyan up-arrow) and the knight's level attributes (war hammer for Might, blue kite shield for Fortitude, coin pouch for Fortune) |
| `bold_font.py` | The bold body font: DotGothic16 with its dots joined and strokes thickened (needs `fontTools`) |
| `gear_frames.py` | The border of every gear tile, drawn in code: one per grade and star (60×62 round a 40×42 tile, shown at 3×, 2× or 4×; [the rule](MENUS.md#collection-tiles)). `--preview OUT.png` shows them with the weapons in. The crests are drawn with [the forge's pencil](FORGE.md#three-ways-to-draw) in `gear_crests.py`, all but Rusted's |
| `day_borders.py` | The border of each holiday's days in [Past pages](MENUS.md#past-pages), drawn in code: eight frames of 42×32, shown at 2×. `--preview OUT.png` shows them all |
| `skill_icons.py` | 26 skill icons (32×32): PixelLab's drawing of each skill, cut out and set in a dark tile framed in the skill's grade color. Bold and simple, so the cooldown number reads on top |
| `technique_icons.py` | The pictures of Training's 6 drills, the 12 Techniques and the 12 Forms (32×32), from PixelLab |
| `boss_bars.py` | The frame round each Trial monster's health bar, drawn in code (168×30, shown at 3×): two rails in the monster's hide and an ornament at either end, such as the badger's claws, the griffon's wings, Winterback's tusk under spikes of ice or the World-Eater's horns round a black sun. The bar shows through a hole of 120×6 |
| `chest.py` | The treasure chest's sheet, from PixelLab's closed and open chest: sinks the closed chest into the road so its front corner rests on the knight's line and its nearer base on the cobbles, with a shadow under it, lines the open chest up with it by the base's lowest corner so the body doesn't move as the lid opens, and adds the light pouring out of it as it opens. Also draws, in code, the small chest at the end of the lap's progress bar (15×12, closed and open, shown at 2×) |
| `shop.py` | The Shop (below): [Vesper's](VESPER.md) sheet and one for each of her outfits, the shelves behind her, dimmed and tiling sideways, and the counter's edge |
| `app_icon.py` | [The app icon](#the-app-icon) in all its forms, the start-up screen's lantern and the reminders' small white one |
| `owl.py` | [Alistair](ALISTAIR.md) sitting and flying, and its perch, plain and under snow |
| `camp.py` | [The camp](CAMP.md) in layers, plain and under snow: woods, clearing, shop front with its board and doorway, Vesper passing in it, tent, fire, the knight's weapons standing in the ground, holiday pieces, skies, and the Hollow Cathedral and the Sunken Library from outside |
| `crests.py` | The 18 [rank crests](#rank-crests) (56×56), copied from what the forge drew, and the parts they come together from on [the promotion screen](MENUS.md#the-promotion-screen) |
| `fx.py` | In white, tinted in game: the burst ring of a level up and the aura that loops under the knight while a buff lasts (in the buff's grade color); a white star spark for blows that don't kill; and, in full color, the death burst (a flash, spark streaks, red bits that arc and fall) |
| `skill_fx.py` | One effect sheet per skill (48×48 frames, 64×64 for Rend, the rolling Ember Wave, Heartfire's burst, Void Rend, Abyssal Pact and the hanging Black Sun, 96×96 for Cleave, the two charges on their way, Cinder Step's burst and Black Sun's fall, 128×128 for Battle Cry, 136×136 for Whirlwind, 112×112 for the draw before Moonlit Flurry, 80×80 for a Frenzy swing and 24×24 for the dagger, Full Moon's moon and Heartfire's ember, 32×32 for Void Heart), wilder with each grade ([the slow build-up](DESIGN.md#1-the-vision-in-one-paragraph)), in full color on the skill's grade color: a plain steel arc two enemies long, a thrust, a ground smash with dust, a dagger turning in flight, green gusts and rising motes, steel arcs whirling round him, Vigil's ring with its two sentry lights, a blunt burst for the shoulder, sound waves, an armor-tearing X, a parry spark and counter, a bow of air pushed ahead of his shoulder with speed lines and dust, one long draw of moonlight and the slim crescent cuts that follow it, fury streaks and wide violet swings, a small moon waxing and the ring of light when it's full, a moon pouring into a pool, a low bank of flames rolling along the road, a blood sigil, a small flare of cinders, a streak of fire with a ragged tail and the low fan of flames it ends in, a hot line driven home with the ember it leaves and its burst, a line of light that parts into a narrow black tear and slams shut, a pact sigil with tendrils, a black sun in a thin crimson rim that swells as it falls, and one small beat of a dark heart; and the 8×8 status markers over enemies (blood drop, flame, star, cracked shield) |
| `ui.py` | The [menu kit](MENUS.md): iron and crimson buttons, riveted frames, tabs, bars, lever toggles, the shield slider grip |

### Enemies
They start plain and grow worse along the road: beasts, small monsters, men, the cursed, the dead, and what lies beyond.

| Land | Regular enemies | Boss: attack, special |
|---|---|---|
| The Kingswood | Wild boar, grey wolf | Old Tusker, a black boar with arrows in its back: a gore, a rearing stomp |
| The Goblin Warrens | Goblin with a rusty dagger, cave rat | The Goblin King, crowned and caped: a kick, an overhead smash of his mace |
| The Robbers' Road | Hooded bandit with a dagger, bald brute with an iron club | The Bandit Captain in a red coat and feathered hat: a cutlass slash, a leaping chop |
| The Blightwood | Spore-hag with mushrooms on her back, blight spider | The Rot-Stag, moss in its antlers, ribs bare: a toss of the antlers, a stomp |
| The Drowned Mire | Drowned knight in rusted plate, bog leech | The Bog Troll: a swing of his log, an overhead smash |
| Frostfang Pass | Frost wight with an ice blade, ice wolf | The Frost Giant: a chop of his ice axe, an overhead one that throws up ice |
| The Ashen Keep | Ghoul, wraith (it floats) | The Fallen Castellan, a crowned skull in burning plate: a greatsword sweep, an overhead smash |
| The Plague Quarter | Plague doctor, a heap of rats | The Gravekeeper, a coffin on his back: a thrust of his shovel, an overhead smash |
| The Bone Wastes | Skeleton raider, bone scorpion | The Bone Colossus: a punch, both fists down |
| Stormspire Peaks | Harpy (it flies), storm gargoyle | The Wyvern: a bite, a leap that lands in lightning |
| Emberhold | Cinder imp with a fork, forge husk with a glowing hammer | The Cinder Golem: a punch, both fists down |
| The Sunken Library | Ink horror, living grimoire (it flies) | The Archivist, a candle on his skull: a stab of his quill, a burst of pages |
| The Hollow Cathedral | Hollow priest with a censer, stained-glass sentinel | The Hollow Saint, cracked marble with a halo: a blow of her staff, a burst of violet light |
| The Abyssal Spire | Void stalker, eye-spawn (it floats) | The Spire's Maw, a mound of eyes and tentacles: a lash, a slam |

To add one:
1. Describe it in `images.json`, folder `enemies`: 48×48, or 96×96 for a boss. Try four or five seeds, and pick one with **no shadow or grass under it**, facing left, its weapon toward the knight.
2. Add a `_start` image that pads it to 64×64 (128×128), so a leap has room, and its animations from that, 8 frames each. Say what moves and in which direction ("to the left"), one motion each, and what must stay, such as a glow.
   PixelLab loses a weapon swung far out; a kick, a bite or a blow straight down stays whole. `python3 tools/art/pixellab.py enemies` draws them: about 10 generations with the seeds.
3. Name it in `characters.py` (`ENEMIES`) with the frame each blow lands on. The script makes the sheet and its measures (`enemies.json`); a `special` makes it a boss, a `lift` makes it fly that high, and it drops when it dies; `smoke`
   thins out smoke that the picture's top edge cut off.
4. Put it in its land in `biomes.gd`, and watch it with `/capture`: `stage=N even` makes a fair fight in any land, with `boss` for the boss.

An enemy that isn't a creature, like the living grimoire, needs its own `style` in `images.json` ("one single object, no person"), or PixelLab adds someone beside it.

`EnemySprite` starts a blow before it lands, so the strike frame shows as the damage does. Between blows a standing enemy breathes: its upper part sinks a pixel and rises again, each a little out of step with its neighbors (`enemy_sprite.gdshader`, on the standing frame, so no idle
frames are needed). The dead lie on the road, which carries them off as they fade.

### Trial monsters
Each [promotion Trial](SKILLS_AND_PROMOTIONS.md#3-promotions-self--promotion) has a monster of its own, suited to the land it opens in. They grow up the ranks, from 1.4 times
the knight's height to about 4 (he is 41 art pixels tall, a land's boss about 90). Every one has a special attack.

![The seventeen Trial monsters](screenshots/trial-monsters.png)

| Trial for | Monster | Called | Comes in | Attack, special |
|---|---|---|---|---|
| Squire | Dire Badger | Old Gnasher | walks | a bite, a roar and a drop onto all fours |
| Sellsword | Dire Bear | Mother Thornhide | stomps | a swipe, a rearing slam |
| Vanguard | Ogre, a chain on his wrist | Grubb the Toll-Keeper | stomps | a swing of his club, an overhead smash |
| Knight | Burrow Wyrm | Undermaw | rises out of the road | a bite, a slam of its whole head |
| Griffonheart | Griffon | Skarnwing | swoops in | its beak, both talons |
| Runeblade | Basilisk | Stonegaze | walks | a bite, venom |
| Oathsworn | Elder Treant | Grandfather Rot | stomps | a swipe, both fists down |
| Nightwarden | Hydra | The Quarrel | stomps | one head's bite, all of them |
| Dawnbringer | Frozen Mammoth, a skull for a face | Winterback | stomps | its tusks, a rearing slam that throws up ice |
| Champion | Chimera, lion and goat | Threefold | stomps | a swipe, fire |
| Dragonsbane | Bone Dragon, green fire in its ribs | Cairnwing | rises out of the road | a bite, ghost fire |
| Stormcrown | Storm Cyclops | Thunderlid | stomps | a swing of his hammer, an overhead one in lightning |
| Cinderborn | Ash Dragon | Cindermaw | swoops in | a bite, fire |
| Deathless | Leviathan in its pool | The Drowned King | rises | a bite, a burst of water |
| Doomseer | Fallen Seraph, black wings and a gold mask | Ashen Grace | swoops in | a thrust of its burning sword, an overhead blow |
| Voidbreaker | Void Titan, a star in its chest | Hollowheart | looms | a punch, both fists down in a burst of light |
| Legend | World-Eater, a black sun in its jaws | The End of Roads | looms | a claw, a flare of the sun |

The recipe is the enemies', with these differences:
- They're in the folder `trials` of `images.json`, and in `TRIALS` in `characters.py`.
- Draw one on a square a little bigger than its height (60 for the badger, 164 for the World-Eater), and pad it by about 40% for the `_start` image. PixelLab animates up to 256×256.
- **Its feet must stand on the road.** PixelLab draws big beasts a little from above, so the far feet are higher than the near ones and seem to float. Pick a try with its feet nearly level, and give
  `depth`, the rows between them: it then stands that much nearer, its far feet on the road's edge, with a shadow under it. A test checks that no frame leaves the road.
- Don't tell PixelLab what to leave out ("no blood" brought blood), and say only what the body does; "dirt flying" comes out as red blobs.
- Breath goes "down onto the ground close in front of its feet": sent forward, it's cut off at the picture's edge.
- One wrong detail (a second eye) is best fixed as an edit of the picture, `edit_of`, as the Storm Cyclops was.
- **Its name** is what frightened villagers would call it (Undermaw, Grandfather Rot). Its kind follows where the name alone doesn't say it (Skarnwing, the Griffon).
- Its bar's frame is in `boss_bars.py`: a palette from the monster, a grain for the rails and one ornament that is clearly its own.
- Give it its rank, name and entrance in `Promotion.MONSTERS`. The entrances are in `EnemySprite.enter` and `BattleView.ENTRANCES`: `walk`, `stomp` (the road shakes under its feet), `loom` (a black shape that gains its colors
  as it nears), `rise` (up out of the road) and `swoop` (down from the sky, with an `_enter` animation of it flying).
- Watch it with `/capture`, option `trial=N`, in its land (`stage=N`).

### Biomes
The knight crosses a new land every few chapters (`scripts/systems/biomes.gd`). In the year sim the lands
arrive around days 1, 1, 11, 23, 36, 61, 87, 116, 147,
162, 196, 267, 296 and 345: quick changes early, slower ones later. On arrival the
background cross-fades and a gold banner names it. Each land also has drifting particles (leaves, sparks, ash, fireflies,
will-o'-wisps, snow, blowing sand, rain, embers, dust in the light, void sparks) and a light that falls on the chest and cats by the road,
both set in `biomes.gd`. Each chapter of a land is a named area, and each stage a zone in it ("Rotwood
Hollow III"), also set there. The region map shows every land as a banner cut from its background.

The lands are painted by [the forge](FORGE.md), and `Biomes.layers` loads them for the battle, the region map and the camp. In the Sunken Library the books are on the wing (`FlyingBooks`).
The battle draws them through `even_pixels.gdshader`, so an art pixel is one width on any screen (plain drawing makes some columns 4 screen pixels wide and some 5 on a 1080-wide phone, and trunks seem to shift as he walks),
and their far and middle layers glide by less than an art pixel at a time. The road still moves by whole ones, as the fighters' feet do.

![The fourteen biomes](screenshots/biomes.png)

| Chapters | Biome | Look |
|---|---|---|
| 1–3 | The Kingswood | Broad old oaks at nightfall, a gold horizon, a foresters' timber lookout on tall braced legs, split-rail fences |
| 4–6 | The Goblin Warrens | Hills dug full of lit burrows, crooked chimneys, stick palisades, horned skulls on poles, a cookfire |
| 7–8 | The Robbers' Road | A pass between sandstone cliffs at dusk: a wrecked wagon, a gibbet, a hideout cut into the rock with ladders and a red flag, a broken rope bridge from it to the next rock |
| 9–10 | The Blightwood | Rotting forest, giant mossy trunks, fireflies, glowing mushrooms, a sickly green moon |
| 11–12 | The Drowned Mire | Boardwalk over black water, reeds, lanterns, a hut on stilts and a wooden windmill on one post, its sails in rags |
| 13–14 | Frostfang Pass | Snowcapped peaks under an aurora, snowy pines and ice spikes |
| 15–16 | The Ashen Keep | A great square castle with a fallen corner at dusk, a roofless hall and a gatehouse, red horizon |
| 17 | The Plague Quarter | A shut-up town under a sick yellow moon: crooked gables, a door with a red cross, a corpse cart, a church with a crooked spire, a green-burning brazier |
| 18 | The Bone Wastes | Dunes and mesas under a dying sun, a giant ribcage and skull, torn war banners |
| 19–20 | Stormspire Peaks | Needle peaks over a sea of cloud, a thunderhead with lightning, iron rods hung with chains, a paved road |
| 21–22 | Emberhold | A volcano with lava rivers, a giants' foundry (a domed furnace, a crucible on its crane, an anvil), columns of basalt, dead trees, glowing seams in the basalt |
| 23 | The Sunken Library | Inside: a drowned reading hall on two floors, moonlight through its arches, endless shelves, a toppled bookcase, books on the wing, glowing lamps |
| 24–25 | The Hollow Cathedral | Inside: a stained-glass rose window, light shafts, lancet windows, banners, candelabra, checkered marble |
| 26+ | The Abyssal Spire | A black sun with a cyan corona, rifts in the sky, floating islands, one with a crown of claws round a shard, crystal shards, rune-lit obsidian |

To add one:
1. Paint its five layers in `forge_lands.py`, as a function in `LANDS`, by [the forge's rules for a land](FORGE.md#the-rules-it-draws-by), and run it, then `--preview docs/screenshots/biomes.png`. Keep to the contrast rule below.
2. Give it a place in `Biomes.LIST`: its first chapter, a named area per chapter, two enemies and a boss, its light and its motes.
3. Write its lines: `land_<id>` and `at_<id>` for [Vesper](VESPER.md), `at_<id>` for [Alistair](ALISTAIR.md).
4. A land painted from the inside needs a view from outside for [the camp](CAMP.md): draw it in `camp.py` and name it in `Camp.INDOOR_LANDS`, with the land whose night sky it borrows.
5. Run `/sim-year` for the day each land comes, and adjust the first chapters so none lasts much longer than its neighbors.

The top row of a sky has no stars: its corner pixel fills the screen above it on a tall phone.

**Contrast rule:** dark characters vanish against dark backgrounds, so the far layers and the
sky near the horizon are kept lighter and warmer (dusk red) than the characters.

![Battle scene](screenshots/battle.png)

### The Shop
[Vesper](VESPER.md) keeps the shop. She stands behind the counter in front of dim shelves of potions, skulls and
books, bigger where the screen has the height. Her character, looks, lines and outfits are all in her own document.

The four banners are listed below her (beside her on a wide screen), each gear banner under the icon of the best item the player has unlocked from it
(rings and amulets share one), so the shop's wares grow with the knight. A pull's results take
the list's place as a grid of tiles, rare ones in a pulsing glow, with Done and Again under them.

### Rank crests
One per rank, 56×56 with its halo, shown at 2× in the top bar and down the Promotion page (ranks still to come are dimmed).
[The forge](FORGE.md) draws them (`forge_crests.py`, by [its rules](FORGE.md#the-rules-it-draws-by)), and `crests.py` puts them in the game under their rank's name. Trim grows with rank, and from
Griffonheart on a halo does too:
- **Plain, no halo:** Nameless (a rusted shield, its emblem scraped off), Squire (iron, one chevron), Sellsword (a buckler over two swords), Vanguard (three spears bound in red), Knight (a sword on a winged green shield).
- **A faint halo:** Griffonheart (a griffon's face, wings raised), Runeblade (a black sword with its runes lit, between two blue crescents), Oathsworn (a silver cross on a gold ring).
- **Brighter:** Nightwarden (a lantern in a crescent moon), Dawnbringer (a sun), Champion (a laurel round a violet stone), Dragonsbane (a dragon's skull with the sword still in it).
- **Full:** Stormcrown (a black helm crowned with lightning), Cinderborn (a phoenix), Deathless (a crowned skull in green light), Doomseer (an eye in a black diamond), Voidbreaker (a black ring in pieces round a rift),
  Legend (a crowned star borne up by white wings).

To change one: draw it with `/forge`, then run `forge.py crest_<rank>` and `crests.py`. `c.part()` starts a new part of it for the promotion screen, and `RISING` lists the frames of those that open.

## Sound and music
Like the art, every sound is **made by code** (`tools/audio/`, Python + numpy, ffmpeg for the music files),
so any sound can be retuned and regenerated. Same mood as the visuals: grim, a little ruined, not cute.
Filtered noise is used for steel and impacts, breathy horns and war drums for big moments, bells for
rewards, and a plucked lute for the real-life side (checking off a task should feel good). No square-wave
beeps: the effects should sound forged, not 8-bit.

**Every effect must be heard on a phone's own speaker,** which plays little below about 400 Hz. A deep sound keeps its bass for headphones and gets a
part above it: `smack` for a blow or a drum, a ring, a horn an octave up. More volume doesn't help. Run `check.py` after changing or adding an
effect: it lists what a phone takes from each and must say that none loses more than 10 dB.

| Script | Makes |
|---|---|
| `synth.py` | The tiny synthesizer: oscillators, envelopes, filters, echo, reverb, WAV/OGG output |
| `sfx.py` helpers | `string` (plucked lute, Karplus-Strong), `bell`, `ring` (metal), `knock` (wood/leather), `horn`, `drum`, `smack` (the middle of a blow) |
| `sfx.py` | 65 effects → `assets/audio/sfx/*.wav`: hits, crits, kills, one per skill (`skill_<id>`: swishes and chops, a thrust, a smash, a gust, a roar, tearing steel, a parry clang, a charge into a crash, moonlit chimes, a fire roar, a streak of fire and its burst, heartbeats, a void tear and its slam, a dark choir and a sinking drone), boss horn, a boss's growl as it winds up, its special breaking and the knight being thrown, a Trial monster's roar, Trial call, promotion fanfare, level up, task check, chest, summons, upgrades, unlock, a cat's mew and startled trill, the owl's hoot and wings, and the camp's fire (a loop)… |
| `check.py` | Nothing: it measures the effects as a phone plays them, at the volumes in `sound.gd` |
| `music.py` | Three seamless loops → `assets/audio/music/*.ogg`: **march** (everyday battle, D minor, 96 BPM, 80 s), **boss** (bosses and Trials, D Phrygian, 126 BPM, 30 s) and **camp** (a quiet lute, no drums, 60 BPM, 80 s) |

```
python3 tools/audio/sfx.py        # or: sfx.py hit crit  (just those)
python3 tools/audio/music.py      # or: music.py boss
python3 tools/audio/check.py      # or: check.py hit crit
```

In the game, `scripts/state/sound.gd` (the `Sound` autoload) balances loudness per effect, limits how often
battle sounds can repeat, adds a little pitch variety, and crossfades to the boss track during bosses and
Trials. Volumes are in Settings. Listen to most of the effects in one go: [sfx-demo.ogg](audio/sfx-demo.ogg).

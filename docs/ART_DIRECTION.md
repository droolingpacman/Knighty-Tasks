# Art Direction: Knightly Tasks

**One-line pitch:** gritty, dark-fantasy pixel art with an anime edge. A lone swordsman climbs a ruined world
floor by floor, framed by cold, glowing "system" menus, like being trapped inside a game that's trying to
kill you.

**Inspiration, not imitation:** the mood takes cues from Sword Art Online's "trapped in a VRMMO" feel, pushed
darker and dirtier. None of its characters, names, locations, logos or UI are used; all art and sound in
this project is original. Names are original too, and gritty (gear runs from Rusted to Primordial).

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

## Technical specs (so the art drops straight into Godot)
| Asset | Size | Notes |
|---|---|---|
| Hero sprite | 64×64 px frame | Facing right, about 38 px tall (chibi), feet on row 59. Animations: idle (4), run (8), attack (5: two wind-up frames, the slash, the follow-through held for two) |
| Regular enemies | 64×64 | About the hero's height. Walk (4), facing left; a ghoul's first frame doubles as its standing pose (wraiths keep floating), and a blow is a lunge drawn in code until attack animations exist |
| Bosses | 128×128 | Plus a special attack (planned, roadmap item 2; today a boss is a scaled, reddened regular enemy) |
| Treasure chest | 64×72 | The chest ending each run, about the knight's height, at a slight three-quarter angle with its front and lock turned toward the knight coming from the left: closed, then open in a burst of light that fades to a glow (4 frames) |
| Background layers | 360 px tall, tileable horizontally | 3–4 parallax layers: sky, far ruins, near ruins, ground |
| UI icons | 32×32 | Resources (Gold, Stars, Ingots, Scrolls, Hearts, Crystals) and the EXP orb |

- PNG with transparent background, **no anti-aliasing / no blur**, limited palette (≈16–32 colors for code-drawn
  art; up to 63 for a PixelLab character, the most the hero's palette texture holds).
- Sprite sheets laid out as a single horizontal row per animation.
- Godot is already set to "nearest" filtering, so pixels stay sharp when scaled up.

## How the art is made
Characters, the treasure chest, the Shop and the rank crests are drawn by [PixelLab](https://www.pixellab.ai) (AI pixel art) through
its API; everything else is drawn by code. All of it lives in `tools/art/` (requires Python 3 + Pillow). Change a script and run
`tools/art/build_all.sh` to regenerate everything; every frame updates together. That never calls PixelLab:
its raw frames are kept in `tools/art/pixellab/`.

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

**Single images:** `images.json` describes pictures drawn in one go (the shopkeeper, the shop's shelves, the
crests), 1 generation each, and the animations made from one. PixelLab's *pixen* model drew the clearest
faces and emblems at these sizes; its Pro Flash model came out darker and muddier at five times the price.
For the crests, pick the best of a few seeds and keep that `seed` in the file.

| Script | Makes |
|---|---|
| `pixel.py` | Shared drawing tools: canvas, lines, polygons, dithering, auto-outline |
| `pixellab.py` | Draws and animates the characters in `characters.json`, draws the props in `props.json` and the images in `images.json`, with PixelLab (only those not drawn yet; `--redo-anims` redraws a character's animations) |
| `characters.py` | Sheets from PixelLab's frames: the hero (`hero.png`, 9×3 frames) and the ghoul and wraith (4 frames each, facing left). The hero is *indexed*: the red channel stores a color slot, and each slot belongs to a material (hair, skin, eyes, coat, scarf, armor, blade) or keeps its color (`hero_palette.json`). The game recolors it through a palette texture. `--gif` makes the hero sample below |
| `hero.py` | The code-drawn layered hero, now used only for the weapon icons' blades and the outfit headgear (see the roadmap) |
| `world.py` | Parallax layers (sky, far, mid, fog, ground) for the first biome, the Ashen Keep: dusk sky + moon, far castle ruins, mid arches & dead trees, cobbled road. Also the shared helpers and `--preview` |
| `biomes.py` | The seven later biomes, same five layers each (table below) |
| `cats.py` | The two roadside cats (32×24, facing left, 14 poses: sit, blink, meow, groom, sleep, startle, run, jump, stretch). Poses are drawn once as character maps; the tortoiseshell Maine Coon gets mottled patches, ear tufts and a plume tail, the tuxedo white paws, chest and chin and a stub tail |
| `icons.py` | Resource icons: coin (Gold), heart, ingot, scroll, crystal, star, and the violet EXP orb kills drop (32×32) |
| `gear_icons.py` | 36 gear icons: weapon/armor/ring/amulet × 9 grades (32×32), colors match the hero's gear |
| `nav_icons.py` | Menu icons (16×16, shown at 3×): the five bottom tabs (task list, helm, sword and shield, rune, market stall), the top bar's menu bars and its Journal book and Settings cog, the Hero growth stats (sword, heart, green cross, bullseye, starburst, chevrons; training adds a cyan up-arrow), the hero level attributes (war hammer for Might, kite shield for Fortitude, coin pouch for Fortune), the red alert dot, the expand/collapse chevrons, the daily chest shut and shining, and the symbols the body font lacks (quill for edit, red X for remove, check mark, crossed swords for power and bosses, fleur-de-lis for trials) |
| `bold_font.py` | The bold body font: DotGothic16 with its dots joined and strokes thickened (needs `fontTools`) |
| `skill_icons.py` | 18 skill icons (32×32): a dark rune tile framed in the skill's grade color, with a symbol |
| `chest.py` | The treasure chest's sheet, from PixelLab's closed and open chest: sinks the closed chest into the road so its front corner rests on the knight's line and its nearer base on the cobbles, with a shadow under it, lines the open chest up with it by the base's lowest corner so the body doesn't move as the lid opens, and adds the light pouring out of it as it opens |
| `shop.py` | The Shop (below): Vesper's sheet (96×96 frames; idle and happy rows), the shelves behind her, dimmed and tiling sideways, and the counter's edge |
| `crests.py` | The 18 rank crests (32×32), centered and with hard edges |
| `fx.py` | In white, tinted in game: the burst ring of a level up and the aura that loops under the knight while a buff lasts (in the buff's grade color); a white star spark for blows that don't kill; and, in full color, the death burst (a flash, spark streaks, red bits that arc and fall) |
| `skill_fx.py` | One effect sheet per skill (48×48 frames, 64×64 for Battle Cry, Ember Wave, Void Rend and Abyssal Pact), in full color on the skill's grade color: a bloody sweep, a thrust, a ground smash with dust, green gusts, a spinning blade ring, Vigil's rising motes, sound waves, an armor-tearing X, a parry spark and counter, a crescent-moon cut, fury streaks, a moon pouring into a pool, a rolling wall of fire, a blood sigil, a cinder brand, a black rift, a pact sigil with tendrils, and a beating dark heart; and the 8×8 status markers over enemies (blood drop, flame, star, cracked shield) |
| `ui.py` | The menu kit (below): iron and crimson buttons, riveted frames, banner tabs, bars, lever toggles, the shield slider grip |

### Biomes
The knight crosses a new land every few chapters (`scripts/systems/biomes.gd`). In the year sim the lands
arrive around days 0, 3–10, 25–35, 50–70, 85–105, 165–200 and 300–350, and the Abyssal Spire after the
first year: quick changes early, slower ones later (roadmap item 3 adds lands to fill the late gaps). On arrival the
background cross-fades and a gold banner names it. Each land also has drifting particles (ash, fireflies,
will-o'-wisps, snow, blowing sand, embers, dust in the light, void sparks) and tints the enemies to match,
both set in `biomes.gd`. Each chapter of a land is a named area, and each stage a zone in it ("Rotwood
Hollow III"), also set there. The region map shows every land as a banner cut from its background.

![The eight biomes](screenshots/biomes.png)

| Chapters | Biome | Look |
|---|---|---|
| 1–5 | The Ashen Keep | Ruined castle at dusk, red horizon |
| 6–9 | The Blightwood | Rotting forest, giant mossy trunks, fireflies, glowing mushrooms, a sickly green moon |
| 10–12 | The Drowned Mire | Boardwalk over black water, reeds, lanterns, a hut on stilts and a broken windmill |
| 13–16 | Frostfang Pass | Snowcapped peaks under an aurora, snowy pines and ice spikes |
| 17–20 | The Bone Wastes | Dunes and mesas under a dying sun, a giant ribcage and skull, torn war banners |
| 21–23 | Emberhold | A volcano with lava rivers, burning towers, hanging chains, glowing seams in the basalt |
| 24–26 | The Hollow Cathedral | Inside: a stained-glass rose window, light shafts, lancet windows, banners, candelabra, checkered marble |
| 27+ | The Abyssal Spire | A black sun with a cyan corona, rifts in the sky, floating islands, crystal shards, rune-lit obsidian |

The **Trial rival** needs no new art: it's the hero, mirrored and recolored, with crimson eyes and a
blood-red coat, wearing better gear at higher ranks.

**Contrast rule:** dark characters vanish against dark backgrounds, so the far layers and the
sky near the horizon are kept lighter and warmer (dusk red) than the characters.

![Hero sample](screenshots/hero-sample.gif)

![Battle scene](screenshots/battle.png)

### The Shop
**Vesper** keeps the shop: an original character, a pale young woman with a black bob under a black lace veil
and silver circlet, in a high-necked black dress, holding a lantern. She's calm, sleepy and dry, a little
fond of her wares and of the knight. She stands behind the counter at 3× in front of dim shelves of potions,
skulls and books, breathing, blinking, her lantern flickering, and smiles with her eyes closed when a pull
is Ashen or better.
Her speech bubble reacts (`Shopkeeper.LINES`): a welcome, the free pull waiting, nothing to buy today, a pull, a
big pull, a rare one, and how many Stars or Scrolls are missing. Lines are short and never cute.

The four banners stand on the counter beside her as icons; the picked one's card is below. A pull's results take
the card's place as a grid of tiles, rare ones in a pulsing glow, with Done and Again on the counter.

### Rank crests
One per rank, shown in the top bar and down the Promotion page (ranks more than one step off are dimmed). Colors follow
the gear grades and trim grows with rank: a rusted blank shield (Recruit), iron with one mark, then two (Squire,
Man-at-Arms), green (Sergeant, Knight with a sword), blue (Knight-Errant winged, Banneret with a banner, Templar with a
cross), violet (Warden's tower, Paladin's sun, Champion's laurel), crimson (Warlord's axes, Lord Commander's
crown), then the dark ones: Ashen Knight's horned embers, Grave Knight's skull, Abyssal Knight's eye, Voidbound's void, and
Legend's white wings, crown and gem.

## Menus (UI kit)
Menus look forged, not flat: everything is drawn at 1 art pixel = 3 screen pixels and cut as nine-patches,
so pieces stretch to any size without blurring.

![UI kit](screenshots/ui-kit.png)

| Piece | Look | Used for |
|---|---|---|
| `button` | Dark iron plate, steel rivets in the corners, a light top edge | Every ordinary button |
| `accent` | Crimson plate with gold rivets and trim | The one main action on a screen: Open chest, + New task, Challenge (the boss), Begin Trial, Equip Best, the x30 summon, dialog OK. `UITheme.slim_accent` is the compact form (slim padding, 22 px text, 32 px icon) for Begin Trial; Challenge, in the stage bar, is slimmer still with a 16 px icon |
| `panel` | Slate frame with an iron border and gold-riveted corner brackets | Dialogs and framed cards |
| `inset` | A sunken slot | Text boxes and toggle rows |
| `tab`, `tab_selected` | Iron banner tabs; the picked one turns crimson with a gold edge | The bottom tab bar: five full-width tabs, a menu icon over the label |
| `bar_bg`, `bar_fill` | A dark groove and a light fill tinted in code | Progress bars (gold daily goal and errands, cyan summon levels, green skill copies, violet EXP) |
| `toggle_*`, `check_*`, `grabber` | A lever switch, a riveted check box, a gold heater shield | Settings |

`UITheme.box(bg, border, ...)` draws the same kind of frame (ink outline, bevelled border, notched corners) in
any colors at run time, for tiles colored by grade. Results are cached.

**Collection tiles** (`CollectionTile`, used by the Gear and Skills grids) all read the same way: a frame in
the grade color, the level in the top-right corner, a cyan **E** when equipped, a bar under the tile with the
copies toward the next level or merge (gold once only fusing is left), and the name below for skills. Tapping a
tile opens its details in a pop-up (`DetailDialog`): the framed icon and name, what it does, a copies bar,
and its actions (Equip, Level up or Enhance, Merge, Awaken, Fuse). The game behind it dims, and tapping
outside the pop-up closes it. The Gear grid has no names at all: one row of four large tiles per grade with
a line between grades, locked items as dark silhouettes.

**Red dots** mark where something can be done: a ready chest, affordable training, unspent level points or an
errand to claim, an open promotion trial, a gear merge or upgrade, a skill to level, fuse or slot, a Technique to buy, the Shop's free pull, or enough for an x30 summon. They
sit on the bottom tabs, the sub-tabs and the tiles themselves, and come from `Alerts` (`scripts/systems/alerts.gd`).

**Upgrade buttons repeat when held** (Growth rows, Techniques, Enhance, skill Level up), speeding up the longer
they're held (`UITheme.hold_repeat`).

**Font** (`assets/fonts`, SIL Open Font License): **DotGothic16** for all text, in a bold cut made by
`tools/art/bold_font.py` (the original's one-pixel dotted strokes look thin and grainy on a phone). Its
slightly Japanese pixel shapes suit the VRMMO mood. Headings are the same font, larger, in gold with an ink
outline; a blackletter display font was tried for them and was too hard to read on a phone.

**Readability on a phone.** The game is laid out on a 720 px wide canvas, which is about 1.75 px per dp on a
typical phone. So:
- Text is never smaller than 22 px (`UITheme.MIN_FONT`, about 12.5sp); body text is 24–26 px. Secondary text
  uses `DIM`, which still has 6:1 contrast on panels. Text over the battle or on tiles gets an ink outline.
- Lists scroll by dragging anywhere on them, buttons and tiles included; a drag never taps what it started
  on (`TouchScroll`).
- Anything tapped aims for 48dp (about 84 px) of touch area: buttons are at least 64 px tall, task rows 82 px,
  and the bottom tabs 96 px.
- Screens of any size get the same physical size of art and text (`ScreenFit`): the canvas is at least
  720 × 1280 and grows to about 280 canvas px per inch of glass when that adds at least 20% (`MIN_GAIN`),
  so a much bigger screen (a foldable opened up) gets more room instead of bigger pixels, while ordinary
  phones keep the plain stretch. Folding or unfolding re-fits at once. Settings › Cheats shows
  what the phone reports; screenshot option `device=` renders the screens in `ScreenFit.DEVICES`.
- The battle keeps the top part of the screen (`BATTLE_HEIGHT`, 502 of 1280 px). A taller screen gives it a third of the extra height
  (`main.gd` `BATTLE_SHARE`): the road stays at the bottom and more sky shows above, under the stage bar.
  A wider battle shows more road behind the knight; enemies still walk in at the right edge.
- On a wide screen the menus add columns rather than stretch (`ReflowGrid`): task rows, Growth rows and
  summon banners go two across, the Gear grades sit side by side and the skill collection widens. Pop-ups
  keep their phone width. The expand
  button (a small chevron in the battle's corner, with a full 48dp touch area) lets the menu take the battle's space too, leaving a one-line strip that
  brings the battle back.

## Sound and music
Like the art, every sound is **made by code** (`tools/audio/`, Python + numpy, ffmpeg for the music files),
so any sound can be retuned and regenerated. Same mood as the visuals: grim, a little ruined, not cute.
Filtered noise is used for steel and impacts, breathy horns and war drums for big moments, bells for
rewards, and a plucked lute for the real-life side (checking off a task should feel good). No square-wave
beeps: the effects should sound forged, not 8-bit.

| Script | Makes |
|---|---|
| `synth.py` | The tiny synthesizer: oscillators, envelopes, filters, echo, reverb, WAV/OGG output |
| `sfx.py` helpers | `string` (plucked lute, Karplus-Strong), `bell`, `ring` (metal), `knock` (wood/leather), `horn`, `drum` |
| `sfx.py` | 46 effects → `assets/audio/sfx/*.wav`: hits, crits, kills, one per skill (`skill_<id>`: swishes and chops, a thrust, a smash, a gust, a roar, tearing steel, a parry clang, moonlit chimes, a fire roar, heartbeats, a void tear and a dark choir), boss horn, Trial call, promotion fanfare, level up, task check, chest, summons, upgrades, unlock, and a cat's mew and startled trill… |
| `music.py` | Two seamless loops → `assets/audio/music/*.ogg`: **march** (everyday battle, D minor, 96 BPM, 80 s) and **boss** (bosses and Trials, D Phrygian, 126 BPM, 30 s) |

```
python3 tools/audio/sfx.py        # or: sfx.py hit crit  (just those)
python3 tools/audio/music.py      # or: music.py boss
```

In the game, `scripts/state/sound.gd` (the `Sound` autoload) balances loudness per effect, limits how often
battle sounds can repeat, adds a little pitch variety, and crossfades to the boss track during bosses and
Trials. Volumes are in Settings. Listen to all effects in one go: [sfx-demo.ogg](audio/sfx-demo.ogg).

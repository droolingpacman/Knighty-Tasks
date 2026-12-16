# Art Direction: Knightly Tasks

**One-line pitch:** gritty, dark-fantasy pixel art with an anime edge. A lone swordsman climbs a ruined world
floor by floor, framed by cold, glowing "system" menus, like being trapped inside a game that's trying to
kill you.

**Inspiration, not imitation:** the mood takes cues from Sword Art Online's "trapped in a VRMMO" feel, pushed
darker and dirtier. We do **not** use its characters, names, locations, logos or exact UI. Everything we ship
is our own.

---

## Mood keywords
Grim · weathered · lonely · determined · cold neon against rust and ash · anime silhouettes · bloodied steel

## Visual pillars
1. **Two worlds collide.** A muted, desaturated fantasy world (ash, rust, stone) overlaid with crisp, glowing
   cyan "system" UI: HP bars, damage numbers, level-up popups, the task checklist.
2. **Readable silhouettes.** Characters must read at small sizes: long coats, big swords, sharp hair shapes.
3. **Wear and tear.** Chipped armor, torn cloth, cracked stone. Nothing looks new.
4. **Light is precious.** Mostly dark scenes; light comes from the moon, torches, glowing blades and the UI.

## Palette (starting point)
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
| Hero sprite | 64×64 px frame | Facing right. Animations: idle (4), run (6–8), attack (4–6), hit (2), death (6) |
| Regular enemies | 48×48 or 64×64 | Same animation set, facing left |
| Bosses | 128×128 | Plus a special attack |
| Background layers | 360 px tall, tileable horizontally | 3–4 parallax layers: sky, far ruins, near ruins, ground |
| UI icons | 32×32 | Resources (Hearts, Gold, Scrolls, Crystals, Stars), task categories |

- PNG with transparent background, **no anti-aliasing / no blur**, limited palette (≈16–32 colors).
- Sprite sheets laid out as a single horizontal row per animation.
- Godot is already set to "nearest" filtering, so pixels stay sharp when scaled up.

## Working with AI-generated art
AI image tools are great for **concepts and single poses**, weaker at **consistent animation frames**.
Suggested workflow:
1. Generate **concept art** to lock the hero's look (outfit, colors, sword).
2. Generate **single-pose sprites** at the target size (or larger, then downscale with nearest-neighbor).
3. Use a pixel-art-focused generator for **animation frames**, or hand-tweak frames in a free pixel editor
   (**Pixelorama** or **LibreSprite**; Aseprite is paid but the standard).
4. Clean up: snap to the palette, remove stray pixels, make the background transparent.
5. Drop PNGs into `assets/` and tell me; I'll wire them into the game.

### Prompt templates
Keep a base style line and swap in the subject:

> **Style base:** `pixel art, 16-bit, dark fantasy, gritty, anime-inspired, limited palette, desaturated
> colors with cyan glow accents, crisp pixels, no anti-aliasing, transparent background`

- **Hero:** `side view sprite of a lone young swordsman in a long tattered black coat, single longsword
  with faint cyan glow, short messy dark hair, determined, facing right, 64x64` + style base
- **Enemy:** `side view sprite of a hunched armored ghoul with rusted blade, glowing red eyes, facing left,
  64x64` + style base
- **Boss:** `side view sprite of a giant horned knight boss wreathed in dark smoke, massive cleaver,
  128x128` + style base
- **Background:** `side scrolling parallax background layer, ruined stone towers under a blood-red night
  sky, moon, fog, tileable horizontally, 360 pixels tall` + style base
- **UI icon:** `pixel art icon, glowing cyan holographic frame, [heart / gold bar / scroll / crystal / star],
  32x32` + style base

## Current art
All current art is drawn by code in `tools/art/` (requires Python 3 + Pillow). Change a script and run
`tools/art/build_all.sh` to regenerate everything; every frame updates together.

| Script | Makes |
|---|---|
| `pixel.py` | Shared drawing tools: canvas, lines, polygons, dithering, auto-outline |
| `hero.py` | Layered hero (body, 4 hair styles, coat, scarf, 3 pauldrons (plate, spiked, crested aegis), 9 weapons, outfit headgear and a cape) with idle/run/attack. Layers are *indexed*: the red channel stores a color slot, and the game recolors through a palette texture (`palette.json` lists the slots) |
| `world.py` | Parallax layers (sky, far, mid, fog, ground) for the first biome, the Ashen Keep: dusk sky + moon, far castle ruins, mid arches & dead trees, cobbled road. Also the shared helpers and `--preview` |
| `biomes.py` | The seven later biomes, same five layers each (table below) |
| `enemies.py` | Ghoul (walk, 4 frames) and wraith (float, 4 frames), facing left |
| `icons.py` | Resource icons: coin (Gold), heart, ingot, scroll, crystal, star (32×32) |
| `gear_icons.py` | 36 gear icons: weapon/armor/ring/amulet × 9 grades (32×32), colors match the hero's gear |
| `skill_icons.py` | 12 skill icons (32×32): a dark rune tile framed in the skill's grade color, with a symbol |
| `fx.py` | Skill effects in white (slash arc, burst ring, buff aura), tinted in game to the skill's grade color |
| `ui.py` | The menu kit (below): iron and crimson buttons, riveted frames, banner tabs, bars, lever toggles, the shield slider grip |

### Biomes
The knight crosses a new land every few chapters (`scripts/systems/biomes.gd`). On the year-long pace that's
around day 0, 7, 25, 70, 105, 180, 240 and 330: quick changes early, slower ones later. On arrival the
background cross-fades and a gold banner names it. Each land also has drifting particles (ash, fireflies,
will-o'-wisps, snow, blowing sand, embers, dust in the light, void sparks) and tints the enemies to match,
both set in `biomes.gd`.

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

The **Trial rival** needs no new art: it's the hero's own layers, mirrored, with a hood, crimson eyes and a
blood-red coat, wearing better gear at higher ranks.

**Contrast rule we learned:** dark characters vanish against dark backgrounds, so the far layers and the
sky near the horizon are kept lighter and warmer (dusk red) than the characters.

![Hero sample](screenshots/hero-sample.gif)

![Battle scene](screenshots/milestone-0.png)

## Menus (UI kit)
Menus look forged, not flat: everything is drawn at 1 art pixel = 3 screen pixels and cut as nine-patches,
so pieces stretch to any size without blurring.

![UI kit](screenshots/ui-kit.png)

| Piece | Look | Used for |
|---|---|---|
| `button` | Dark iron plate, steel rivets in the corners, a light top edge | Every ordinary button |
| `accent` | Crimson plate with gold rivets and trim | The one main action on a screen: Open chest, Log it, Challenge Boss, Begin Trial, Equip Best, the x30 summon, dialog OK |
| `panel` | Slate frame with an iron border and gold-riveted corner brackets | Dialogs and framed cards |
| `inset` | A sunken slot | Text boxes and toggle rows |
| `tab`, `tab_selected` | Iron banner tabs; the picked one turns crimson with a gold edge | The bottom tab bar |
| `bar_bg`, `bar_fill` | A dark groove and a light fill tinted in code | Progress bars (gold daily goal, cyan summon levels, green skill copies) |
| `toggle_*`, `check_*`, `grabber` | A lever switch, a riveted check box, a gold heater shield | Settings |

`UITheme.box(bg, border, ...)` draws the same kind of frame (ink outline, bevelled border, notched corners) in
any colors at run time, for tiles colored by grade. Results are cached.

**Fonts** (`assets/fonts`, both SIL Open Font License):
- **Jacquard 12**, a pixel blackletter, for dialog headings and section titles. It's drawn on a 12 px grid,
  so it's used at 24 or 36 px to stay sharp. (It was on the bottom tabs too, but was hard to read there.)
- **DotGothic16** for everything else, the tabs included. It reads cleanly at small sizes, and its slightly Japanese pixel shapes
  suit the VRMMO mood. (Pixelify Sans was tried first, but its "B" reads as "G" and its "fi" breaks.)

## Sound and music
Like the art, every sound is **made by code** (`tools/audio/`, Python + numpy, ffmpeg for the music files),
so any sound can be retuned and regenerated. Same mood as the visuals: grim, a little ruined, not cute.
Filtered noise is used for steel and impacts, breathy horns and war drums for big moments, bells for
rewards, and a plucked lute for the real-life side (checking off a task should feel good). No square-wave
beeps: the effects should sound forged, not 8-bit (decided Dec 16).

| Script | Makes |
|---|---|
| `synth.py` | The tiny synthesizer: oscillators, envelopes, filters, echo, reverb, WAV/OGG output |
| `sfx.py` helpers | `string` (plucked lute, Karplus-Strong), `bell`, `ring` (metal), `knock` (wood/leather), `horn`, `drum` |
| `sfx.py` | 28 effects → `assets/audio/sfx/*.wav`: hits, crits, kills, skills, boss horn, Trial call, promotion fanfare, task check, chest, summons, upgrades, unlock… |
| `music.py` | Two seamless loops → `assets/audio/music/*.ogg`: **march** (everyday battle, D minor, 96 BPM, 80 s) and **boss** (bosses and Trials, D Phrygian, 126 BPM, 30 s) |

```
python3 tools/audio/sfx.py        # or: sfx.py hit crit  (just those)
python3 tools/audio/music.py      # or: music.py boss
```

In the game, `scripts/state/sound.gd` (the `Sound` autoload) balances loudness per effect, limits how often
battle sounds can repeat, adds a little pitch variety, and crossfades to the boss track during bosses and
Trials. Volumes are in Settings. Listen to all effects in one go: [sfx-demo.ogg](audio/sfx-demo.ogg).

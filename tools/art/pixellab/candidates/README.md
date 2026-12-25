# Spare PixelLab drawings

Tries that weren't picked, and samples for work still to come, kept so nobody pays to draw them again. Nothing here is
read by a script, but some pictures are edits of one (`edit_of` in `images.json`), so don't delete those. To use one: `python3 tools/art/pixellab.py --pick FOLDER IMAGE SEED`, or copy it over its image one folder
up when its name isn't `<image>_<seed>`. Then put its seed in `images.json`, and its description too if that differs.

| Folder | Names | What |
|---|---|---|
| `icons/` | `<slot>_<grade>_<seed>` | Gear icons, 2 to 4 tries each |
| `gear/` | `<slot>_<grade>_<seed>` | Newer gear icons, as `icons/` |
| `held/` | `<grade>_<seed>`; `r<seed>` is Rusted again | The knight holding each weapon, before they had outlines of their own |
| `weapons/` | `shaded_stars_<seed>` | Shadings of the 2 to 4 star weapons |
| `heads/`, `mantles/` | `<name>_<seed>` | Hair styles, headgear and mantles; the names in `images.json` |
| `skills/` | `<skill>_<seed>` | Skill icons. The same words with another seed often draw a creature instead |
| `worn/` | `<grade>_<seed>` | His 16 frames in each armor. The 201s have a stray sword but good plates |
| `resources/`, `menu/` | `<icon>_<seed>` | Resource icons, and 24 px menu and stat icons (too busy for the bottom tabs) |
| `nav/` | `<icon>_<seed>` | Bottom tab and top bar menu icons, 32 px. `self_941` to `945` are a helmet alone, from words no longer in `images.json` |
| `camp/` | `<piece>_<seed>` | The camp's shop front, tent, fire, log, trees and plants. Some have bits of ground or scenery to cut away. `sit_*`: ways for the knight to sit, edits of `sit/from`. `mockup_*`: the scene the user was shown, at its real size |
| `owl/` | `<owl>_<seed>` | Owls for the evening check-in, before the green cloak became [Alistair](../../../../docs/ALISTAIR.md), whose own drawings are in `tools/art/pixellab/owl/`. `eagle_3` is the one it grew from. `fly_4` and `perch_1` are other seeds of its flight and perch. Words are in `words.json`; those two use the words in `images.json` |
| `vesper/`, and `owl/` too | `<outfit>_<image>_<seed>` | Other seeds of their holiday outfits; `--pick` takes them as `<outfit>/<image>` |
| `sit/` | `<armor>_<seed>` | The knight sitting, in each armor |
| `sample/` | `<name>_<seed>` | The first icon sample: Cleave and Ember Wave as painted scenes, the coin, the Gear and Self tabs at 16 and 24 px |
| `player/` | `<look>_<seed>`, `sitting_<seed>` | The redrawn knight: the three looks he was chosen from, "coat", "wanderer" and "ember" (words in `words.json`), other tries of his body (`body_*`) and other ways to sit. `clothes/` and `heads/` hold other seeds of his wardrobe |
| `trials/` | `<monster>_<seed>` | Monsters of the promotion Trials |

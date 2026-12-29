# Spare PixelLab drawings

Tries that weren't picked, and samples for work still to come, kept so nobody pays to draw them again. Nothing here is
read by a script, but some pictures are edits of one (`edit_of` in `images.json`), so don't delete those. To use one: `python3 tools/art/pixellab.py --pick FOLDER IMAGE SEED`, or copy it over its image one folder
up when its name isn't `<image>_<seed>`. Then put its seed in `images.json`, and its description too if that differs.

The old knight's are with the rest of him, in [`tools/art/archive/old_knight/`](../../archive/old_knight/README.md).

| Folder | Names | What |
|---|---|---|
| `icons/` | `<slot>_<grade>_<seed>` | Gear icons, 2 to 4 tries each |
| `gear/` | `<slot>_<grade>_<seed>` | Newer gear icons, as `icons/` |
| `weapons/` | `shaded_stars_<seed>` | Shadings of the 2 to 4 star weapons |
| `skills/` | `<skill>_<seed>` | Skill icons. The same words with another seed often draw a creature instead |
| `training/`, `techniques/` | `<icon>_<seed>`, `<icon>_<idea>_<seed>` | Icons of the drills, Techniques and Forms, some of another idea for the same one (a grindstone, a ring of blades) |
| `icon_options/` | `<icon>_<1 to 6>` | Six ideas each for 13 icons of the drills, Techniques and Forms, with their words in `words.json`. The ones in use are copied from here |
| `resources/`, `menu/` | `<icon>_<seed>` | Resource icons, and 24 px menu and stat icons (too busy for the bottom tabs) |
| `nav/` | `<icon>_<seed>` | Bottom tab and top bar menu icons, 32 px. `self_941` to `945` are a helmet alone, from words no longer in `images.json` |
| `camp/` | `<piece>_<seed>` | The camp's shop front, tent, fire, log, trees and plants. Some have bits of ground or scenery to cut away. `mockup_*`: the scene the user was shown, at its real size |
| `owl/` | `<owl>_<seed>` | Owls for the evening check-in, before the green cloak became [Alistair](../../../../docs/ALISTAIR.md), whose own drawings are in `tools/art/pixellab/owl/`. `eagle_3` is the one it grew from. `fly_4` and `perch_1` are other seeds of its flight and perch. Words are in `words.json`; those two use the words in `images.json` |
| `vesper/`, and `owl/` too | `<outfit>_<image>_<seed>` | Other seeds of their holiday outfits; `--pick` takes them as `<outfit>/<image>` |
| `forged/` | `<piece>_<seed>` | Pieces of [the forge](../../../../docs/FORGE.md#from-the-forge-to-pixellab) finished by PixelLab. The user likes `sign_101`, the camp's signpost |
| `sample/` | `<name>_<seed>` | The first icon sample: Cleave and Ember Wave as painted scenes, the coin, the Gear and Self tabs at 16 and 24 px |
| `player/` | `<look>_<seed>`, `sitting_<seed>` | The knight: the three looks he was chosen from, "coat", "wanderer" and "ember" (words in `words.json`), other tries of his body (`body_*`) and other ways to sit. `clothes/` and `heads/` hold other seeds of his wardrobe |
| `enemies/` | `<enemy>_<seed>` | Regular enemies and bosses of the lands |
| `trials/` | `<monster>_<seed>` | Monsters of the promotion Trials |

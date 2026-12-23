# Spare PixelLab drawings

Tries that weren't picked, and samples for work still to come, kept so nobody pays to draw them again. Nothing here is
read by a script. To use one: `python3 tools/art/pixellab.py --pick FOLDER IMAGE SEED`, or copy it over its image one folder
up when its name isn't `<image>_<seed>`. Then put its seed in `images.json`, and its description too if that differs.

| Folder | Names | What |
|---|---|---|
| `icons/` | `<slot>_<grade>_<seed>` | Gear icons, 2 to 4 tries each |
| `held/` | `<grade>_<seed>`; `r<seed>` is Rusted again | The knight holding each weapon, before they had outlines of their own |
| `weapons/` | `shaded_stars_<seed>` | Shadings of the 2 to 4 star weapons |
| `heads/`, `mantles/` | `<name>_<seed>` | Hair styles, headgear and mantles; the names in `images.json` |
| `skills/` | `<skill>_<seed>` | Skill icons. The same words with another seed often draw a creature instead |
| `worn/` | `<grade>_<seed>` | His 16 frames in each armor. The 201s have a stray sword but good plates |
| `resources/`, `menu/` | `<icon>_<seed>` | Resource icons, and 24 px menu and stat icons (too busy for the bottom tabs) |
| `nav/` | `<icon>_<seed>` | Bottom tab and top bar menu icons, 32 px. `self_941` to `945` are a helmet alone, from words no longer in `images.json` |
| `camp/` | `<piece>_<seed>` | The camp's shop front, tent, fire, log, trees and plants. Some have bits of ground or scenery to cut away. `sit_*`: ways for the knight to sit, edits of `sit/from`. `mockup_*`: the scene the user was shown, at its real size |
| `owl/` | `<owl>_<seed>` | Owls for the evening check-in, one to be picked ([roadmap](../../../../docs/ROADMAP.md#14-the-camp-last-light-as-a-place-of-its-own), b): shown to the user as `barn_1`, `tawny_4`, `eagle_3`, `snowy_6` and `night_1`. Their words are in `words.json`. Some have a painted shadow to cut away |
| `sit/` | `<armor>_<seed>` | The knight sitting, in each armor |
| `sample/` | `<name>_<seed>` | The first icon sample: Cleave and Ember Wave as painted scenes, the coin, the Gear and Self tabs at 16 and 24 px |

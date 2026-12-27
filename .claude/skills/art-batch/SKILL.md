---
name: art-batch
description: Draw many small pictures at once with PixelLab, far cheaper than one at a time. Use when art needs four or more separate still pictures (a set of icons, props or loot), when the user should pick from several ideas, or when few generations are left.
---
A **batch** draws different pictures in one go. Each one is cheap, but none can be steered: it suits pictures that stand alone, and finding out *what* to draw.

The forge draws objects for free (`/forge`), so [look there first](../../../docs/ART_DIRECTION.md#which-tool-first): a batch is for ideas by the dozen, and for what the forge can't draw.

## Batch or one at a time

| The job | How | Generations |
|---|---|---|
| 4 to about 40 pictures, or ideas, at 32 px | `--sheet FOLDER --fours` | 1 for every four |
| About 40 to 64 at 32 px, or a set that must look like one family | `--sheet FOLDER` | 10 |
| Up to 16 at 64 px | `--sheet FOLDER` | 10 |
| One to three pictures, or another try of words that nearly work | [Trying seeds](../../../docs/ART_DIRECTION.md#trying-seeds) | 1 a try |
| Half right: change one thing and keep the rest | An edit (`edit_of`), same place | 1 |

These always go one at a time, by their own recipe, because they must match something that exists:
- the knight's clothes, hair and stances ([KNIGHT.md](../../../docs/KNIGHT.md)), and weapons, which are shaded over our own outlines ([WEAPONS.md](../../../docs/WEAPONS.md));
- Vesper and Alistair, whose faces come from locked pictures;
- anything animated, and states of one prop (closed, open).

A sheet costs the same however few it draws, so fill it: slots left over draw the same words again (`NAME_b`, `NAME_c`), which gives second tries for free.

## Steps
1. **Check what's left:** `python3 tools/art/pixellab.py --left`. The plan refills monthly. Keep about 3 for fixes after the user picks, and tell the user before a batch would use up the rest.
   *Done when* the row of the table above is chosen and its price fits.
2. **Write the words** in `tools/art/pixellab/candidates/FOLDER/words.json`, with a new FOLDER for each batch:
   `{"style": ..., "size": 32, "items": {"NAME": "words", ...}}`. Copy `style` from `candidates/icon_options/words.json`, which the user liked.
   Each item is one object with its material, color and angle ("diagonal", "side view"). Say what makes it read: a "bright shining edge" on dark steel, or it comes out black on black.
   For ideas to pick from, name them `<icon>_1` to `<icon>_6`, and make the six differ in kind (a tool, an animal, a symbol), not in detail.
   *Done when* every picture wanted has an item, and no two would be mistaken for each other.
3. **Draw:** `python3 tools/art/pixellab.py --sheet FOLDER [--fours]`. It takes 1 to 3 minutes. Run it again if it breaks off: it goes on with what's paid for, and draws only what's missing.
4. **Look at every picture** in `candidates/FOLDER/board.png`. About 1 in 10 comes out dark, cut off or as something else. Reword the bad ones, delete their files and draw them again together with `--fours`.
   *Done when* each picture shows its thing without its name beside it.
5. **Let the user pick.** Make a board with the ideas numbered, the reason beside each and your own pick framed, and say which ones came out weak.
6. **Put the picks in:** copy each over its picture in `tools/art/pixellab/<folder>/`, put its words in `images.json` without a `seed` (a batch has none), and run the folder's art script. Delete `board.png`; the rest stays in `candidates/`, with a row in its README.
   *Done when* `check.py` says all the art matches and you've seen the pictures at their size in a screenshot.

---
name: new-grade
description: Add gear in the game's settled style. Use when adding a gear grade (tier) with its weapons, armor, ring and amulet, or a single new armor or weapon.
---
A grade is **four weapons, one armor, one ring and one amulet**, one step grander than the last. A single new armor or weapon: do steps 1 and 3 for that piece alone.

The bar is `docs/screenshots/gear-lineup.png`. Look at it before anything else, and hold every new piece against it.

1. **Settle it with the user.** Read [the grades](../../../docs/ART_DIRECTION.md#the-grades), [the armors](../../../docs/KNIGHT.md#the-armors) and
   [the weapons](../../../docs/WEAPONS.md#the-grades). Then ask, in one round of multiple-choice questions with a recommended option: the grade's name with its material and mood; its
   color; the shape on the armor's shoulder. The color must be told from the nine in `Balance.GRADE_COLORS`, and no shoulder or weapon outline may repeat a neighbor's.
   Say how many PixelLab generations are left (`python3 tools/art/pixellab.py --left`) and that a grade takes about 30.
   *Done when* you can fill in the new row of all three tables.
2. **Add it to the game's lists**, as the last entry of each. The tests name most of what's missing.
   | Where | What |
   |---|---|
   | `balance.gd` | `GRADES`, `GRADE_COLORS`, `RANKS` + 4 |
   | `balance.gd`: a new summon level | One entry in `SUMMON_LEVEL_PULLS` and `PITY_GRADE` (the new grade), and a row in `GRADE_ODDS`; every older row gets a `0.0`. So nobody's odds or pity today change |
   | `gear_db.gd` | `NAMES`: four weapons, one armor, ring and amulet |
   | `hero_look.gd` | `BLADE_BY_GRADE` (the slash's glow), `ARMOR_BY_GRADE` |
   | `weapon_motes.gd` | `KINDS`: the four star weapon's particles |
   | `vesper_lines.gd` | `grade_<n>`: two lines in [her voice](../../../docs/VESPER.md) |

   Then put four rough shapes at the end of `weapon_shapes.py`, and stand-ins for the drawings, or the art scripts and previews stop at the first missing one. With `9` as the new grade:
   ```bash
   cd tools/art/pixellab
   for f in player/clothes/armor worn/armor sit/armor gear/armor gear/ring gear/amulet; do cp ${f}_8.png ${f}_9.png; done
   cd ../../.. && python3 tools/art/weapons.py --sketch
   cp tools/art/pixellab/weapons/sketch_grade_9.png tools/art/pixellab/weapons/shaded_grade_9.png
   tools/art/build_all.sh && godot --headless --import
   ```
   There is no stand-in for `armor_9_stride.png`: it would spoil the `_fit` picture.
   *Done when* the tests pass and the game runs with the new grade in borrowed clothes.

   Ranks are what saves hold, so a new grade goes at the end, never between two others. An older build keeps what it doesn't know, so no save step is needed.
3. **Draw it**, each by its own recipe, looking at every try yourself:
   1. The four weapons: [Making a weapon](../../../docs/WEAPONS.md#making-or-changing-a-weapon). Shapes are free: get all four right, and show them to the user, before paying for shading.
   2. The armor and its icon: [Drawing an armor](../../../docs/KNIGHT.md#drawing-an-armor).
   3. The ring and amulet: [A new icon](../../../docs/ART_DIRECTION.md#a-new-icon).
   4. While the usual knight is still the default (`HeroRig.DEFAULT` is `hero`): his [armor](../../../docs/KNIGHT.md#a-new-armor-or-a-new-look-for-one) and
      [him sitting](../../../docs/KNIGHT.md#sitting-by-the-fire).

   Then `tools/art/build_all.sh` and `godot --headless --import`.
   *Done when* no stand-in is left (no test notices one: compare each `_9.png` above with its `_8.png`, and `worn/` and `sit/` show only on the usual knight), `player_preview.py --gear` shows the new row at the level of the ones above it, each icon matches what he wears or holds, and `check.py` says all the art matches.
4. **See it in the game**, with `rig=player allgear weapon=<rank> armor=<rank>`: the Gear page for each slot (`2 slot=armor expanded bottom`), the shop's odds (`6 shop=weapon odds`), the camp (`4`),
   the Look page (`1 sub=3`), and a capture of a fight with the one star and the four star weapon. Do the fight once with `rig=hero` too while he's the default.
5. **Check the pace** with `/sim-year`. A year must read as it did before; run a seed past 365 days (`sim_year.gd -- 1 600`) to see when the new grade arrives.
6. **Write it down:** the new row in the three tables of step 1 and in [the gear doc](../../../docs/GEAR_AND_CUSTOMIZATION.md#grades-and-tiers) (its counts, odds, pity and awaken lines too), the particles in
   WEAPONS.md, the README's gear line, and the pictures: `player_preview.py --gear docs/screenshots/gear-lineup.png`, `knight_preview.py --weapons docs/screenshots/weapons.png`.
   Tell the user the generations left.

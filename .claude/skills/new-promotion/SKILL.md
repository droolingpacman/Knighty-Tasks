---
name: new-promotion
description: Give a rank its entrance on the promotion screen, or change one. Use when adding a rank, redrawing a rank's crest, or building another full-screen moment in the same style.
---
An entrance is **the crest's own pieces coming together, about what the rank's name means**. The user loved all seventeen, so they are the bar: play the ranks on either side of the new one before planning it.
How the screen works, and what every rank does: [The promotion screen](../../../docs/MENUS.md#the-promotion-screen).

1. **Write the story in one sentence**, as the table there does: what the name means, which piece comes first, and which blow finishes it. It must differ from its neighbors' in how the pieces move, and be grander than the rank below.
   *Done when* every piece in the sentence is a piece of the crest.
2. **Draw the crest in parts.** In its function in `forge_crests.py`, call `c.part()` where each moving piece starts, from back to front. What opens (wings, an eye) gets a parameter and its frames in `RISING`. Then:
   ```bash
   python3 tools/art/forge.py crest_<rank>
   python3 tools/art/crests.py
   godot --headless --import
   ```
   *Done when* `git status` shows only this rank's files changed (or, for a crest the game already had, only its sheet in `crests/parts/`).
3. **Write its entry** in `PromotionEntrances.ALL`; the top of that file says what each field does. Start from the entry nearest in kind, and use only sounds the game has.
   - Nothing of the new crest shows before 1.7 seconds, when the old one is gone. `peak` comes between 2.6 and 4.2, later for higher ranks.
   - Something lands, lights or opens about every 0.3 seconds until the peak. Each landing has its own sparks, shake and sound in `hits`, and the biggest is at the peak.
   - After the peak it stays alive: two to four kinds of `motes`, at least one of them falling, rising or drifting right across the screen.
   *Done when* `godot --headless --script res://tests/run_tests.gd -- promotion_screen` passes.
4. **Look at it moving**, and fix what's weak:
   ```bash
   FPS=6 FROM=1.5 LENGTH=4 tools/dev/promotions.sh <scratchpad>/check <rank> <rank below> <rank above>
   ```
   Read each `_sheet.png`. What went wrong before, and what cured it:
   | Seen | Cure |
   |---|---|
   | A light thing lost against fire or a bright shaft | `dark`: a black shape until it's in place |
   | Muddy rays | They must add their light to what's behind, as `promotion_light.gdshader` does |
   | Thin, grainy flames | Flames two art pixels wide |
   | A hole in a piece where another will land | Shade only what shows of the parts below (`shade` in `forge_crests.py`) |
   | A flat disc behind a low rank's crest | More, finer steps in the light |
   *Done when* each step of the sentence can be told from the sheet, and it holds its own beside both neighbors.
5. **Show the user** a GIF of each, made without the three settings, and say what happens in it. For a new style, show one rank and wait for their verdict before doing the rest.
6. **Keep the docs in step:** its row in the table in `MENUS.md`, and the crest in [Rank crests](../../../docs/ART_DIRECTION.md#rank-crests).
   *Done when* all tests pass and `python3 tools/art/check.py` says the art matches.

**Another full-screen moment** (a grade reached, a land opened): the same order holds, that is, the old thing goes, a beat of dark, the pieces arrive, the peak with its fanfare, the name, what it gives, a tap to go on.
Add it after `Guide` in `main.gd` and close it in `go_back` and `go_home`. Turn `set_process(false)` in `_ready`, not `_init`: Godot turns it back on as a node enters the tree, and the screen then covers the game at every launch.

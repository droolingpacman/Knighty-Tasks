---
name: screenshots
description: Take screenshots of the game to check UI or art changes, or refresh the README/docs screenshots.
---
Use `tools/dev/screenshots.sh`.

- All doc screenshots: `tools/dev/screenshots.sh docs`, then look at the changed images before committing.
- One shot: `tools/dev/screenshots.sh one <out.png> <frames> <tab> [options]`. Tabs: 5 Home (the pane with no tab open), 0 Ledger, 1 Self,
  2 Gear, 3 Skills, 4 Camp, 5 Home, 6 Shop (Past pages is a dialog: option `journal`). Options are listed at the top of `tools/dev/screenshot.gd`
  (rich, history, skilled, late, settings, expanded, skill=ID, item=N, allgear, weapon=N, cheats, cat=SCENE:CAT, stage=N, outfit=ID, sub=N, level=N, favor=N, menu, newlands, burst=N…). `device=fold8u_cover` / `fold8u_open` / `phone` renders another screen size
  (`ScreenFit.DEVICES`) at half its pixels; check layout changes on both Fold screens. `unfold=N` opens the
  Fold mid-game at frame N.
- Several at once: give each its own save with `HOME=<scratch folder N> tools/dev/screenshots.sh ...`, or they overwrite each other's. Up to four side by side.
- Shots you only check yourself go in the scratchpad. View them with the Read tool and describe what you see.

If $ARGUMENTS is given, take that shot.

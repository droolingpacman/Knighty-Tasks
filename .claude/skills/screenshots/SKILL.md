---
name: screenshots
description: Take screenshots of the game to check UI or art changes, or refresh the README/docs screenshots.
---
Use `tools/dev/screenshots.sh`.

- All doc screenshots: `tools/dev/screenshots.sh docs`, then look at the changed images before committing.
- One shot: `tools/dev/screenshots.sh one <out.png> <frames> <tab> [options]`. Tabs: 0 Today, 1 Journal,
  2 Hero, 3 Gear, 4 Skills, 5 Summon. Options are listed at the top of `tools/dev/screenshot.gd`
  (rich, history, skilled, late, settings, stage=N, outfit=ID, sub=N, burst=N…).
- Shots you only check yourself go in the scratchpad. View them with the Read tool and describe what you see.

If $ARGUMENTS is given, take that shot.

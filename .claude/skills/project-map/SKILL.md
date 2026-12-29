---
name: project-map
description: Update the project map, a web page in the game's look that shows the user how the game, its documents, folders, history and roadmap fit together. Use when asked for the project map, a picture or overview of the project, or a newer version of it.
---
The map is `page.html` (the look, and text that rarely changes) and `words.json` (words that follow the project) in `tools/project_map/`. `build.py` counts every figure and says what the words lack.

1. **Get the state of things.** `git fetch --unshallow origin` (skip it if the clone is whole), merge `origin/main` if it's ahead, and find the newest stable build:
   `gh api repos/droolingpacman/Knighty-Tasks/releases/tags/stable --jq .name`.
2. **Build.** `python3 tools/project_map/build.py --build NUMBER --out <scratchpad folder>`. When it stops with a list, bring `words.json` up to date and build again:
   - **days:** one line on what was built, from `git log --format='%ad %s' --date=short`. Past about 20 rows, join the oldest into a week: the key `2026-12-15..2026-12-21`.
   - **roadmap:** the key is the item's exact heading; the value is a short name, a line on what it is, and in Next up a status: `Ready to start`, `Needs you: ...` or `Waits for ...`.
   - **done:** the three newest things worth a tile, from the roadmap's "Recently done".
   - **documents, folders, shortcuts:** a line each.
3. **Read what the build can't check,** against the project as it is now: folders and shortcuts that are new, the statuses in Next up, "the busiest day", `who`, and in `page.html` the rewards, the steps of a session, the way to the phone, what protects the save, and what went wrong.
   Add what the user asked for this time.
   *Done when* every line on the page is still true.
4. **Look.** Read the `wide_` and `phone_` pictures for cut-off art, odd wraps and gaps.
5. **Publish** `index.html` as an artifact. The user keeps one map: find "Knightly Tasks project map" with `list_artifacts` and publish a new version of it, or make it new, with that title, if it's gone. If you can't create artifacts, send the file.
   Tell the user what changed on the map since the last one, and that it's private until they share it.
6. **Commit** `words.json` and whatever else changed. The built page stays out of git, and so does its link.

**The words:** plain and short, to the user as "you" and about Claude by name. The page is in a public repository: no names, private links or personal details. The font has only plain Latin letters.

# Knightly Tasks: notes for Claude

An idle pixel-art auto-battler for Android (Godot 4.8, GDScript) where real-life tasks power the knight.
Each fact lives in one document; this file holds only the always-on rules and points to the rest.

## Always
- Load the `ponytail` and `caveman` skills at the start of every session (helpers skip this), before the first reply, and keep to both until
  the user says "stop ponytail" or "stop caveman". Ponytail shapes the code: the smallest change that does the whole job. Caveman
  shapes chat only: docs, commits, code comments, the game's words and questions to the user stay in full sentences,
  and Ponytail's closing line on what was skipped or not checked is always kept. Where
  either differs from this file, this file wins: neither is a reason to skip a test, a screenshot or a doc.
- Tests pass before every push: `godot --headless --script res://tests/run_tests.gd` (run
  `godot --headless --import` first after asset changes). New tests: `tests/test_*.gd` extending `TestCase`.
  "ObjectDB instances leaked" at exit is harmless.
- Work and push on the session's `claude/...` branch. Never update `main` (stable) unless the user says so,
  and never before the `reviewer` has been over the changes: "push to main" means the steps of `/ship`.
- Start from the latest stable: at the start of a session and again before every push, `git fetch origin main` and,
  if `main` has commits the branch lacks, `git merge origin/main`, then test. Every push replaces the one
  shared test build, so a branch behind `main` makes shipped work look reverted.
- Never hand-edit generated files in `assets/`: change the script in `tools/` and regenerate. After an art change,
  `python3 tools/art/check.py` must say all the art matches its scripts.
- The looks in the art docs are settled. Before adding or changing art, read its document and follow the recipe there; when a
  look or a way of working changes, change the document in the same push.
- Look at every UI or art change in a screenshot (`/screenshots`), and motion in a capture (`/capture`). Check
  balance changes with `/sim-year`, and any change to what the game saves with `/save-change`.
- Every push updates a phone with a real save on it, so no update may cost progress or stop the next update:
  - `tests/saves/` holds saves from older builds and must keep loading whole. Never edit those files; add one when
    the save grows. Write save files only through `SaveFile`.
  - After changing what only an APK delivers (`boot.gd`, `project.godot`, `export_presets.cfg`, `native/`,
    `addons/`, `assets/app_icon/`), run `godot --headless --script res://tools/raise_base.gd`, once for every push that does.
  - Keep `Boot.healthy = ...` the last line of `main.gd`'s `_ready`: it's how a broken update is told from a good one.
  - How it all works: [Updates](docs/DESIGN.md#updates), [Data model](docs/DESIGN.md#6-data-model).
- If you change `native/`, check it compiles with `javac`; it's only built in CI.
- Small logical commits split by kind (art / code / docs), with a body explaining why. No pull requests unless asked.
- Never commit secrets or keystores.
- Docs are public: no dated notes, tutorials or personal notes. Keep them in step with features, one fact in
  one place. Explain git and tooling to the user in chat, never in the repo.

## Working with the user
- The user plays test builds on their phone and steers from there. Work autonomously; stop only for real
  choices (style, direction, scope), then ask about three short multiple-choice questions at once, with a
  recommended option.
- Before a session ends or work is left unfinished, update `docs/ROADMAP.md` (done, half-finished, new ideas
  and bugs). Nothing should live only in chat.
- Keep decisions and integration in the main session; hand research, reviews and noisy jobs to subagents.

## Where to look
- What's next: `docs/ROADMAP.md`
- Sessions, shortcuts, skills, helpers, channels, checking CI: `docs/WORKFLOW.md`
- Commands and project layout: `README.md` (Build from source, Project layout)
- How the systems work, updates and builds: `docs/DESIGN.md`; gear: `docs/GEAR_AND_CUSTOMIZATION.md`;
  skills, ranks and pacing: `docs/SKILLS_AND_PROMOTIONS.md`
- A new gear grade, armor or weapon: start with `/new-grade`
- A rank's crest or its promotion, or another full-screen moment like it: start with `/new-promotion`
- Vesper (character, lines, looks, drawing outfits): `docs/VESPER.md`
- Alistair, the owl of Last Light (character, lines, looks): `docs/ALISTAIR.md`
- The Shade, the second guide, not built yet (story, voice, look): `docs/SHADE.md`
- The camp (how it works, its look, adding pieces): `docs/CAMP.md`
- When each system turns up and who brings it, not built yet: `docs/ARRIVALS.md`
- New art starts in the forge (`/forge`), before PixelLab's generations are spent: `docs/ART_DIRECTION.md` (Which tool first);
  the forge's rules, and what the user liked and didn't: `docs/FORGE.md`
- Style, grades, how art is made, lands, shop, crests, sound: `docs/ART_DIRECTION.md`
- The knight's layers, armor, capes, hair, outfits: `docs/KNIGHT.md`; weapons, attacks, particles: `docs/WEAPONS.md`
- Menus, UI kit, fonts, phone sizes, the back button (anything new that opens must close with it): `docs/MENUS.md`

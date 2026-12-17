# Knightly Tasks: notes for Claude

An idle pixel-art auto-battler for Android (Godot 4.8, GDScript, portrait 720×1280) where real-life tasks
logged in the app power the knight. Read `docs/ROADMAP.md` for what's next and `docs/WORKFLOW.md` for how
sessions and releases work (keep it in step when adding skills or agents); `docs/DESIGN.md` and the other
docs explain the systems.

## Commands
Godot is `godot` on PATH (the cloud environment's setup script installs 4.8; locally set `GODOT`).
- Import (after adding or changing assets): `godot --headless --import`
- Tests (must pass before every push): `godot --headless --script res://tests/run_tests.gd`
  - New tests: `tests/test_*.gd` extending `TestCase`; they're found automatically. Any script error fails.
  - "ObjectDB instances leaked" / "resources still in use at exit" at the end are harmless.
- Year pacing sim (~30 s): `godot --headless --script res://tests/sim_year.gd -- <seed> <days>`
- Screenshots: `tools/dev/screenshots.sh docs` (all doc shots) or `tools/dev/screenshots.sh one OUT FRAMES TAB [options]`
  (options are listed in `tools/dev/screenshot.gd`). Look at every UI or art change in a screenshot.
- Art: `tools/art/build_all.sh` or one script (`python3 tools/art/hero.py`); most take `--preview out.png`.
- Sound: `python3 tools/audio/sfx.py [names]`, `python3 tools/audio/music.py`.

## Layout
- `scripts/systems/`: rules, mostly static and testable (balance, combat, gear, skills, journal, biomes, updates…).
  All tuning numbers live here, mainly `balance.gd`.
- `scripts/state/`: autoloads in load order: `Boot` (mounts update packs, must stay self-contained),
  `Game` (state, saving, signals), `Sound`.
- `scripts/ui/`: tabs and dialogs; `ui_theme.gd` builds the theme (`UITheme.button`, `accent`, `title`, `box`,
  `frame_dialog`). `scripts/battle/`: the battle view.
- `tools/art`, `tools/audio`: Python that generates every asset. Never hand-edit generated files in `assets/`;
  change the script and regenerate.
- `native/android-notify`: Java plugin (reminders, update installer). It's built only in CI. Check that it
  compiles with `javac` against android.jar/godot.jar if you change it.

## Branches, builds, releases
- Work on the session's `claude/...` branch. Every push runs CI and publishes to the **test** release, which
  the app's Settings › Updates can install. `main` publishes **stable**: update it (fast-forward from the
  work branch) only when the user says so.
- `build.json` "base": raise it when a change needs a new APK (Java plugin, autoload list, project settings,
  export presets, `boot.gd`). Otherwise updates ship as a game pack with no reinstall.
- CI: `.github/workflows/android.yml`. Check runs with `gh api "repos/droolingpacman/Knighty-Tasks/actions/runs?branch=<branch>&per_page=1"`.
  Artifacts can't be downloaded from the cloud sandbox; release assets can.

## Conventions
- Commits are small and logical, split by kind (art / code / docs), with a message body explaining why.
  No pull requests unless asked.
- Docs are public-facing: no dated decision notes, no tutorials or personal notes. Keep README and the docs
  in step with features (update screenshots when the UI changes).
- Style: gritty dark fantasy pixel art, mood inspired by "trapped in a VRMMO" anime, but no Sword Art Online
  (or any other) names, characters or UI. Original names only, and gritty ones (Rusted → Primordial).
  Characters stay darker than the background (contrast rule). Sound is forged and organic, not 8-bit beeps.
- Pacing: a ~1 year slow burn with something new always close (new grades, ranks, lands). Check balance
  changes with the year sim.
- Never commit secrets or keystores. Signing uses the `DEBUG_KEYSTORE_B64` repo secret.

## Working with the user
- The user plays test builds on their phone and steers from there. Work autonomously; stop only for real
  choices (style, direction, scope). Then ask about three short multiple-choice questions at once, with a
  recommended option.
- Explain git and tooling in chat when it helps, never in the repo.
- Before a session ends, or when work is left unfinished, update `docs/ROADMAP.md`: tick off what's done,
  note anything half-finished, and add new ideas or bugs the user mentioned. Nothing should live only in chat.
- Helpers in `.claude/agents/`: `reviewer` (read-only check before stable), `balance-tester` (year sim
  report). Use subagents for research, reviews, noisy jobs and independent parallel art; keep decisions and
  integration in the main session.

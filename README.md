# ⚔️ Knightly Tasks

An idle side-scrolling combat game for Android where **your real-life tasks power your knight**.
Log what you got done today (fed the dogs, went to work, worked out) and turn it into upgrades, while
building a day-by-day journal you can look back on.

**Status:** Milestone 0 ✅ · game prototype (Milestone 3) ✅ built early · next up: Milestone 1, the task logger

<img src="docs/screenshots/gear.png" width="240" alt="Gear tab: the knight fights ghouls above a grid of weapons sorted by grade"> <img src="docs/screenshots/hero.png" width="240" alt="Hero tab: growth stats bought with Gold"> <img src="docs/screenshots/look.png" width="240" alt="Look tab: hair, skin, eyes, coat and scarf pickers">

## Docs
- 📋 [Project plan](docs/PLAN.md): features, reward design, tech stack, roadmap
- ⚔️ [Gear & customization](docs/GEAR_AND_CUSTOMIZATION.md): currencies, gear grades, summon, merge, enhance, stages
- 🎨 [Art direction](docs/ART_DIRECTION.md): style, palette, sprite specs, the art scripts
- 🌿 [Git guide](docs/GIT_GUIDE.md): how we use git and GitHub on this project

## Try it on your phone
1. Open the **Actions** tab on GitHub and click the latest green ✅ run.
2. Scroll to **Artifacts** and download `KnightlyTasks-debug-apk` (a zip containing the `.apk`).
3. Move the `.apk` to your phone, open it, and allow "install unknown apps" when asked.

## Project layout
```
project.godot        Godot project settings
scenes/              Godot scenes (.tscn)
scripts/
  main.gd            App root: currency bar, battle view, bottom tabs
  battle/            Battle scene drawing: hero layers, enemies, effects
  systems/           Game rules: balance numbers, stats, gear, combat, looks
  state/             Player save data + the Game autoload (saving, signals)
  ui/                Menu tabs: Hero, Gear, Summon, Look, Tasks
  core/              Shared helpers (dates)
tools/art/           Python scripts that draw all the pixel art
tests/               Headless tests: godot --headless --script res://tests/run_tests.gd
docs/                Plan, art direction, git guide
.github/workflows/   Automated test + APK build
```

## Working on it locally (optional)
Install [Godot 4.8](https://godotengine.org/download) (free), click **Import**, and pick this folder's
`project.godot`. Press ▶ (F5) to run it in a phone-shaped window.

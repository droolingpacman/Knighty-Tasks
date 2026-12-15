# ⚔️ Knightly Tasks

An idle side-scrolling combat game for Android where **your real-life tasks power your knight**.
Log what you got done today (fed the dogs, went to work, worked out) and turn it into upgrades, while
building a day-by-day journal you can look back on.

**Status:** Milestone 0, project skeleton ✅ · next up: Milestone 1, the task logger

<img src="docs/screenshots/milestone-0.png" width="270" alt="Milestone 0: placeholder knight walking through ruins, with Today/Journal/Hero tabs">

## Docs
- 📋 [Project plan](docs/PLAN.md): features, reward design, tech stack, roadmap
- 🎨 [Art direction](docs/ART_DIRECTION.md): style, palette, sprite specs, AI prompt templates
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
  main.gd            App root: battle view + bottom tabs
  battle/            The idle combat side
  core/              Shared logic (dates, data, rewards)
tests/               Headless tests: godot --headless --script res://tests/run_tests.gd
docs/                Plan, art direction, git guide
.github/workflows/   Automated test + APK build
```

## Working on it locally (optional)
Install [Godot 4.8](https://godotengine.org/download) (free), click **Import**, and pick this folder's
`project.godot`. Press ▶ (F5) to run it in a phone-shaped window.

# ⚔️ Knightly Tasks

An idle side-scrolling combat game for Android where **your real-life tasks power your knight**.
Log what you got done today (fed the dogs, went to work, worked out) and turn it into upgrades, while
building a day-by-day journal you can look back on.

**Status:** Task logger ✅ · gear and customization ✅ · skills, techniques and promotions with a 1-year pace ✅ · late gear (9 grades, awakening) and skill fusion ✅ · daily reminders and streak outfits ✅ · sound and music ✅ · next up: more polish, companions

<img src="docs/screenshots/today.png" width="240" alt="Today tab: daily checklist with rewards and streaks"> <img src="docs/screenshots/journal.png" width="240" alt="Journal tab: month calendar shaded by tasks done"> <img src="docs/screenshots/gear.png" width="240" alt="Gear tab: the knight fights ghouls above a grid of weapons sorted by grade">
<img src="docs/screenshots/skills.png" width="240" alt="Skills tab: equipped skill slots, skill details and the collection"> <img src="docs/screenshots/promotion.png" width="240" alt="Promotion page: current rank, next rank requirements and the rank ladder"> <img src="docs/screenshots/trial.png" width="240" alt="A promotion trial: the knight duels a hooded rival knight">
<img src="docs/screenshots/outfits.png" width="240" alt="Look page: the knight in the Ashen Hood outfit, with progress toward the next outfit"> <img src="docs/screenshots/settings.png" width="240" alt="Settings popup: evening check-in reminder, reminder hour and the pack-is-full reminder">

## Docs
- 📋 [Project plan](docs/PLAN.md): features, reward design, tech stack, roadmap
- ⚔️ [Gear & customization](docs/GEAR_AND_CUSTOMIZATION.md): currencies, gear grades, summon, merge, enhance, awakening, outfits
- 🌀 [Skills & promotions](docs/SKILLS_AND_PROMOTIONS.md): skills, techniques, promotion ranks, the 1-year pace
- 🎨 [Art & sound direction](docs/ART_DIRECTION.md): style, palette, sprite specs, the art and audio scripts ([hear the effects](docs/audio/sfx-demo.ogg))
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
  systems/           Rules: journal (tasks/rewards/suggestions), balance, stats, gear, skills, combat,
                     looks, outfits, reminders
  state/             Player save data, the Game autoload (saving, signals), the Sound autoload
  ui/                Menu tabs: Today, Journal, Hero (Growth/Promotion/Look), Gear, Skills, Summon
  core/              Shared helpers (dates)
addons/              Godot editor plugin that packs the reminders plugin into the APK
native/android-notify/  Android plugin (Java) that posts reminder notifications
tools/art/           Python scripts that draw all the pixel art
tools/audio/         Python scripts that make all the sound effects and music
tests/               Headless tests: godot --headless --script res://tests/run_tests.gd
                     (sim_year.gd simulates a year of play for pacing)
docs/                Plan, art direction, git guide
.github/workflows/   Automated test + APK build
```

## Working on it locally (optional)
Install [Godot 4.8](https://godotengine.org/download) (free), click **Import**, and pick this folder's
`project.godot`. Press ▶ (F5) to run it in a phone-shaped window.

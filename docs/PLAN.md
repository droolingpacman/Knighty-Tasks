# Knightly Tasks: Project Plan

> An idle, auto-scrolling side-view combat game for Android where **real-life tasks power your hero**.
> You log what you did today (walked the dogs, went to work, showered...) and the game turns it into
> upgrades. Over time it becomes a full diary of your days, with a calendar to look back on.

---

## 1. The vision in one paragraph

A small knight runs right on their own, fighting waves of enemies and bosses stage by stage, earning gold
while you're away (classic idle loop). The twist: the biggest upgrades come from **real life**. Each day the
app shows you a checklist of the things you usually do. Checking them off earns resources that make your
knight stronger. Everything you log is saved by date, so the **Journal** (a calendar) shows exactly what you
got done on any day.

**Originality note:** we're making our *own* game in the idle auto-battler genre (same kind of mechanics as
games like Slayer Legend). We'll use our own name, characters, art and world, not copies of another game's.

---

## 2. Core features

### A. Task logging (the real-life half)
| Feature | Description |
|---|---|
| **Today list** | Each day opens to a checklist of suggested tasks. One tap checks one off. |
| **Quick add** | Type any task. If it matches an existing one, it autocompletes. |
| **Task library** | Every task you've ever entered, with its category, value tier and stats. |
| **Journal / calendar** | Month view, where each day shows a colored dot by how much you did. Tap a day to see its log. You can also add tasks you forgot to a past day. |
| **Smart suggestions** | The app learns what you usually do and puts those tasks on the Today list (see §4). |
| **Streaks** | "Fed the dogs 30 days in a row" earns bonus rewards and a little flame icon. |

### B. The game (the idle half)
| Feature | Description |
|---|---|
| **Auto-combat** | The knight walks right on their own and fights enemies automatically. |
| **Stages & bosses** | Stage 1-1 … 1-10 (boss) → 2-1 … You can't pass a boss until you're strong enough. |
| **Gold upgrades** | Gold from kills buys basic stats: Attack, HP, Attack Speed, Crit. |
| **Offline earnings** | When you come back, you collect the gold earned while you were away. |
| **Task-powered upgrades** | Resources from real tasks unlock the *big* stuff: skills, gear, companions. |
| **Daily chest** | Hit your daily goal (e.g. 5 tasks) to open a chest. |

---

## 3. How tasks turn into game power (built in Milestone 1)

Proposed model: **category decides *what* you earn; tier decides *how much*.**

| Category (examples) | Earns | Used for |
|---|---|---|
| 🐕 **Care** (pets, family, kids) | Hearts ❤️ | Vitality training (+5% HP per level) |
| 🧹 **Chores** (dishes, laundry, trash) | Ingots ⛓️ | Enhancing gear |
| 💼 **Work / Productivity** | Scrolls 📜 | Skills and skill upgrades |
| 💪 **Health** (workout, walk, shower, water) | Crystals 💎 | Power training (+5% ATK per level) |
| 🎯 **Personal** (reading, hobbies, learning) | Stars ⭐ | Gear summons |

**Tiers:** Small (1x), Medium (3x), Big (8x). "Took vitamins" = small, "Went to work" = big.
A Small task pays 2 Hearts / 6 Ingots / 2 Scrolls / 2 Crystals / 2 Stars (`Journal.BASE_REWARD`).

**Balance guards** (so it stays fun and honest):
- Each task counts for rewards **once per day**. Unchecking and re-checking doesn't pay twice.
- Logging **today or yesterday** pays ("forgot last night"). Older days can be filled in for the journal
  but don't pay.
- **Streak bonus:** +2% per consecutive day, capped at +50%.
- **Daily goal chest** at 5 tasks: 8 Stars, 15 Ingots and 20 minutes' worth of Gold.
- The journal is saved in its own file. Resetting the game never touches your history. **Copy backup**
  (Journal tab) puts the whole journal on the clipboard as text; **Restore from clipboard** brings it back.
- The game still progresses slowly without tasks (it's an idle game), but tasks are the fast lane.

---

## 4. "Learning" which tasks to suggest

No AI or cloud needed; simple statistics work well and run entirely on the phone:

1. For each task, look at the last ~4–8 weeks of history.
2. Compute **how often it's done on this weekday** (e.g. "Go to work": 95% of Mondays, 0% of Sundays).
3. Also compute **overall daily frequency** (e.g. "Feed dogs": 100% of days).
4. Score = weighted mix of the two, with more weight on recent weeks.
5. Tasks above a threshold go on the Today list, sorted by score; a "More suggestions" section shows the next tier.
6. You can **pin** tasks (always show) or **hide** them (never suggest).

Optional later: time of day ("Let dogs out" sorts to the top in the morning).

---

## 5. Tech stack (decided: Godot 4)

- **Godot 4.8**: a free, open-source game engine. Great 2D tools (animation, particles, tilemaps), and it
  exports to Android.
- **GDScript**: Godot's Python-like scripting language. All game and app logic is written in it.
- **Portrait layout**: battle on the top ~40% of the screen, menus (Today / Journal / Hero) below.
- **Storage**: JSON save files in the app's private storage (`user://`). A few thousand log entries a year is
  tiny, so we don't need a database. Easy to back up and export.
- **Tests**: a small headless test runner (`tests/`) that checks the logic (dates, rewards, suggestions).
- **Trade-off we accepted**: lists, the calendar and notifications take a bit more work in a game engine than
  in native Android. A home-screen widget would need a small native plugin later (optional).

### Building the APK without a local setup
**GitHub Actions** (free automated builds) runs the tests and builds an installable `.apk` on every push.
Download it from the run page and install it on your phone. No local setup needed to try builds. To edit
scenes visually, install the free Godot editor on a computer and open this folder.

### Reminders (phone notifications)
Godot can't post notifications by itself, so `native/android-notify` is a small Android plugin (Java) that
schedules them with the phone's alarm service and puts them back after a reboot. CI builds it, the
`addons/knightly_notify` export plugin packs it into the APK, and the APK is exported through Gradle so the
plugin can be included. The rules (what to say, when) are GDScript in `scripts/systems/reminders.gd`, with
tests. Everything stays on the phone: no server, no account.

- **Evening check-in** (default 8 PM, 5–11 PM in Settings): scheduled a week ahead so it keeps coming
  even if the app isn't opened. Tonight's says how far you are from the daily chest or names a streak at
  risk, and it's skipped once the chest is earned.
- **"Your pack is full"**: when offline earnings hit their cap (8–12 hours).
- Android 13+ asks for permission the first time a reminder is switched on (Settings › Allow notifications).

## 6. Data model (first draft)

```
Task            id, name, category, tier, pinned, hidden, createdAt
TaskLog         id, taskId, date (YYYY-MM-DD), timestamp, note?
DailySummary    date, tasksDone, goalMet, chestClaimed          (derived/cached)
PlayerState     gold, hearts, scrolls, crystals, stars, stage, lastSeenAt
Upgrades        statId, level
Gear / Skills   id, owned, level, equipped
```

Everything is stored **locally on the phone**. Add **Export/Import backup (JSON file)** early so years of
logs are never lost. Cloud sync (e.g. Google Drive) is a possible later feature.

---

## 7. Roadmap (milestones)

Each milestone ends with something you can install and use.

| # | Milestone | What you get |
|---|---|---|
| **0** | **Setup** | Repo, git workflow, Android project skeleton, GitHub Actions building an APK. "Hello Knight" on your phone. |
| **1** | **Task Logger MVP** ✅ *(Dec 16)* | Today checklist with quick add, Journal calendar with per-day history, task editor, rewards → game. *Usable daily from here on.* |
| **2** | **Smart Today list** 🟡 mostly done | ✅ suggestions by weekday, pins/hides, streaks, clipboard backup. Still to do: time-of-day sorting, a file export. |
| **3** | **Game prototype** ✅ *(built early, Dec 16)* | Knight auto-runs and fights, Gold buys growth stats, gear summon/merge/enhance, stages + bosses, look customization, offline earnings. See [GEAR_AND_CUSTOMIZATION.md](GEAR_AND_CUSTOMIZATION.md). |
| **4** | **The bridge** ✅ *(Dec 16)* | Categories/tiers → resources, Training upgrades, daily chest, Skills and Techniques paid with Scrolls. |
| **5** | **Depth** 🟡 started | ✅ skills (12, auto-cast), techniques, 17 promotion ranks with Trial duels, 1-year pacing ([details](SKILLS_AND_PROMOTIONS.md)). ✅ late gear: 9 grades + awakening, ✅ skill fusion. Still to do: companions. |
| **6** | **Polish** 🟡 started | ✅ daily reminders, ✅ outfits from task streaks, ✅ sound and music, Settings popup, ✅ medieval menu kit (forged buttons, riveted frames, pixel fonts), ✅ 8 battle biomes with drifting particles and tinted enemies. Next up: **own enemies and bosses per land**, **more lands** (8 is too few for a year), then the home-screen widget. |

**Why the logger comes first:** it's useful right away, and every day you use it builds up history. By the
time the game and suggestion engine are ready, there's real data to learn from and real rewards waiting.

---

## 8. Decisions log

| Date | Decision |
|---|---|
| 2026-12-15 | Engine: **Godot 4** (game feel over native app polish) |
| 2026-12-15 | Build order: **task logger first**, then the game |
| 2026-12-15 | Rewards: **category → resource, tier → amount** (§3) |
| 2026-12-15 | Art: **AI-generated pixel art**, gritty dark fantasy (see [ART_DIRECTION.md](ART_DIRECTION.md)) |
| 2026-12-15 | Name: **Knightly Tasks** (for now) |
| 2026-12-16 | Art: switched to **code-drawn pixel art** (`tools/art/`); Meshy skipped for now |
| 2026-12-16 | Built the game prototype (Milestone 3) early, with Slayer Legend-style gear progression and hero customization |
| 2026-12-16 | Grade names: **gritty** (Rusted → Abyssal). Pace: **slower** (task rewards push past the walls) |
| 2026-12-16 | Built the task logger (Milestone 1) |
| 2026-12-16 | Skills: get them **both ways** (summon with Scrolls + a Scroll-bought Techniques tree), **auto-cast** |
| 2026-12-16 | **Promotions** with Trial duels, unlocking skill slots and Techniques rows |
| 2026-12-16 | Pace: **~1 year slow burn** (replaces "slower"). Tuned with a simulated year: see [SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md) |
| 2026-12-16 | Late gear: **3 more grades** (Hallowed, Eclipsed, Primordial) **+ awakening** with spare copies; per-level summon odds and a rising pity grade. Promotions now cover less late (38%) so the year still lasts |
| 2026-12-16 | Spare skill copies: **fuse into higher grades** (5 spare copies of a maxed skill → 1 of the next grade) |
| 2026-12-16 | Next builds: **daily reminders** and **outfits unlocked by task streaks** |
| 2026-12-16 | Reminders: an **evening check-in** and **"pack is full"**, via our own small Android plugin; the APK now builds through Gradle |
| 2026-12-16 | Outfits: **8**, earned by best logging streak (3–365 days) or tasks logged (50–1,000) |
| 2026-12-16 | Sound: **code-made** effects and music (`tools/audio/`), a grim march plus a boss/Trial track; volumes in Settings |
| 2026-12-16 | Effects reworked: **no retro beeps** (plucked strings, bells, struck metal); music: **keep the grim march** |
| 2026-12-16 | Menus: **custom medieval UI kit** (iron and crimson buttons, riveted frames, banner tabs) with Jacquard 12 + DotGothic16 pixel fonts |
| 2026-12-16 | Backgrounds: **8 biomes**, a new land every few chapters (Ashen Keep → Abyssal Spire) |
| 2026-12-16 | Tabs: blackletter was hard to read, so **tabs use the body font**; biomes get **more life** (particles), and next come **enemies per land** and **more lands** |

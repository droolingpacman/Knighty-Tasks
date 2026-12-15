# Knighty Tasks: Project Plan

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

## 3. How tasks turn into game power (draft, needs your input)

Proposed model: **category decides *what* you earn; tier decides *how much*.**

| Category (examples) | Earns | Used for |
|---|---|---|
| 🐕 **Care** (pets, family, kids) | Hearts ❤️ | HP / defense upgrades, healing companion |
| 🧹 **Chores** (dishes, laundry, trash) | Gold bars 🪙 | Big gold boosts, gear upgrades |
| 💼 **Work / Productivity** | Scrolls 📜 | Skills and skill upgrades |
| 💪 **Health** (workout, walk, shower, water) | Strength crystals 💎 | Attack / crit upgrades |
| 🎯 **Personal** (reading, hobbies, learning) | Stars ⭐ | Rare gear / cosmetic summons |

**Tiers:** Small (1x), Medium (3x), Big (8x). "Took vitamins" = small, "Went to work" = big.

**Balance guards** (so it stays fun and honest):
- Each task counts for rewards **once per day** (log it more often if you like, but it pays out once).
- **Streak bonus:** +2% per consecutive day, capped (e.g. +50%).
- **Daily goal chest** for hitting N tasks, which rewards consistency over volume.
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

## 5. Tech stack (recommendation + options)

### Recommended: Kotlin + Jetpack Compose (native Android)
- **Kotlin**: Google's official Android language.
- **Jetpack Compose**: modern Android UI, great for the checklist, calendar and menus.
- **Compose Canvas + a simple game loop**: draws the 2D side-scrolling battle. Our combat is "sprites walk,
  numbers pop, health bars drop", which doesn't need a full game engine.
- **Room (SQLite)**: on-device database for tasks, logs and game save.
- **WorkManager / notifications**: "Don't forget to log today!" reminders. Later, a **home-screen widget**
  for one-tap check-offs without opening the app.

**Why:** half of this app is a *productivity tool* (lists, calendar, reminders, widgets), and native Android
does that part best. The game half is simple enough for Canvas.

### Alternative: Godot 4 (free game engine)
- Much better for game feel: animation tools, particles, tilemaps, visual editor.
- Weaker for the calendar, forms, notifications and widgets, which would be clunkier.
- Choose this if the **game** matters more to you than the **logger**.

### Building the APK without a local setup
We'll set up **GitHub Actions** (free automated builds). Every time code is pushed, GitHub builds an
installable `.apk` you can download and install on your phone. You can start testing before you install
Android Studio. (Later you'll want Android Studio for faster iteration; it's free.)

---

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
| **1** | **Task Logger MVP** | Add tasks, check off today, Journal calendar, history per day. *Usable daily from here on.* |
| **2** | **Smart Today list** | Suggestions from your history, pins/hides, streaks, backup export. |
| **3** | **Game prototype** | Knight (placeholder shapes) auto-walks, fights, earns gold, buys stat upgrades, offline earnings. |
| **4** | **The bridge** | Task categories/tiers → resources → task-powered upgrades, daily chest. |
| **5** | **Depth** | Stages + bosses, skills, gear, companions, balance pass. |
| **6** | **Polish** | Real art + animation, sound, reminders, home-screen widget. |

**Why the logger comes first:** it's useful right away, and every day you use it builds up history. By the
time the game and suggestion engine are ready, there's real data to learn from and real rewards waiting.

---

## 8. Open decisions (see the questions in chat)

1. Tech stack: Kotlin/Compose (recommended) vs Godot
2. Build order: logger first (recommended) vs game first
3. Reward model: category→resource (proposed) vs simple single currency vs fully custom per-task values
4. Art direction: free pixel-art packs / AI-generated / commission / draw your own
5. Theme and name: knight fantasy ("Knighty Tasks") or something else?

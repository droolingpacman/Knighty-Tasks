# Knightly Tasks: Design Overview

How the two halves of the game fit together: a real-life task journal and an idle side-scrolling
auto-battler. Deeper dives: [Gear & customization](GEAR_AND_CUSTOMIZATION.md),
[Skills & promotions](SKILLS_AND_PROMOTIONS.md), [Art & sound](ART_DIRECTION.md), [The knight](KNIGHT.md),
[Weapons](WEAPONS.md), [Vesper](VESPER.md), [Alistair](ALISTAIR.md), [The Shade](SHADE.md), [The camp](CAMP.md), [Arrivals](ARRIVALS.md), [Menus](MENUS.md), [The forge](FORGE.md).

---

## 1. The vision in one paragraph

A small knight runs right on their own, fighting waves of enemies and bosses stage by stage, earning gold
while you're away (classic idle loop). The twist: the biggest upgrades come from **real life**. Each day the
app shows you a checklist of the things you usually do. Checking them off earns resources that make your
knight stronger. Everything you log is saved by date, so **Past pages** (a calendar) shows exactly what you
got done on any day.

Knightly Tasks belongs to the idle auto-battler genre (games like Slayer Legend), with its own name,
characters, art, sound and world.

**A slow build-up.** The game starts plain and grows wilder over the year, so that there is always something
bigger ahead. A Rusted skill is a man with a bad sword: small effects, one clear motion, hardly any screen shake.
Each grade, rank and new system adds a little speed, reach and light. Screens full of effects and very fast
attacks belong to the very late game, if anywhere. New skills, effects, enemies and stats are judged against
where in the year the player meets them.

---

## 2. Core features

### A. Task logging (the real-life half)
| Feature | Description |
|---|---|
| **The Ledger** | The first tab. Each day opens to a checklist of suggested tasks. One tap anywhere on a row checks it off; only the check box unchecks it. A new game has no tasks: the page invites the player to add the first one. Adding a task doesn't check it off. |
| **Task library** | Every task you've entered (Ledger › All tasks), with its category and tier; edit it, choose when the Ledger shows it (when likely, every day or never) or archive it from its row. A new task's category is guessed from its name until one is picked. Typing the name of a task there is already offers to edit that one instead. |
| **Past pages** | The journal, in the top bar's menu once [Alistair has brought it](ALISTAIR.md#the-book). Month view, where each day has [a notch for every task](MENUS.md#past-pages) toward its chest and the days around a holiday have its border. Tap a day to see its log. You can also add tasks you forgot to a past day, and read the day's Last Light from the scroll beside its title. |
| **Smart suggestions** | The app learns what you usually do, and when, and puts those tasks in the Ledger with what's due now first (see §4). |
| **Last Light** | A short look back at the day, once each evening ([below](#last-light)). |
| **Streaks** | "Fed the dogs 30 days in a row" earns bonus rewards and a little flame icon. |

### B. The game (the idle half)
| Feature | Description |
|---|---|
| **Auto-combat** | The knight runs right and fights on their own. Enemies stand along the road in waves, breathing a little, and wait: only the knight moves, at one speed all year (`Combat.RUN_SPEED`, half a phone's screen a second), which only [skills](SKILLS_AND_PROMOTIONS.md#1-skills) and the Long Stride [Form](SKILLS_AND_PROMOTIONS.md#forms) raise. A wave is a line he runs into and cuts through, then the road is empty for a moment. One he can kill in a single blow is cut down without breaking stride (as long as the next swing is ready), and only tougher ones make him stop. How many stand in a line [belongs to the stage](GEAR_AND_CUSTOMIZATION.md#4-battle-loop). Bosses and the Trial monsters stride in slowly, and the knight charges to meet them, stopping only once they're in reach. Each swing winds up for about 0.1 s and the damage lands on the slash frame (`Combat`). Damage numbers show only for blows that don't kill; a kill bursts the enemy into red bits, and its coin flies to a "+gold" tally at the top left. An enemy strikes 0.5 s after the knight reaches it and then every 1.3 s (a boss or Trial monster every 1 s on average, with [a special](GEAR_AND_CUSTOMIZATION.md#boss-fights) every third blow), so one that takes two blows gets a hit in: it stands still between blows and lunges at the knight on each one, and the knight flashes red and rocks back. Enemies the knight runs through die before they can strike. |
| **Level** | Kills, offline time, logged tasks and the daily chest give EXP; each level gives a point for Might, Fortitude or Fortune (Self › Stats). Kills drop a violet EXP orb beside their coin, which flies to a "+EXP" line under "+gold". The level shows on the hero's portrait in the top bar (§5). See [Skills & promotions](SKILLS_AND_PROMOTIONS.md#4-level-and-vespers-favors). |
| **Vesper's Favors** | The tutorial: a one-time chain of 34 small goals that introduces each system as it opens and ends at Runeblade, paying Stars and Scrolls. Vesper asks for each one ([below](#the-tutorial)). Her lantern at the bottom left of the battle opens the current one, and glows with a red dot when it can be claimed. |
| **Stages & bosses** | Stage 1-1 … 1-10 (boss) → 2-1 … Each stage is played in laps of ten waves that end with a large treasure chest and a short fade to a fresh lap at full HP (skill cooldowns carry over). The stage plate shows the lap's progress. Challenge cuts the lap short and the boss comes at once; boss fights have no chest. Its health comes in layers, and its [special attack](GEAR_AND_CUSTOMIZATION.md#boss-fights) can be broken while it winds up. You can't pass a boss until you're strong enough. Details in [Gear & customization](GEAR_AND_CUSTOMIZATION.md#4-battle-loop). |
| **Gold upgrades** | Gold from kills buys the growth stats: ATK, HP, HP Regen, Crit Rate, Crit DMG and Attack Speed ([Gear & customization](GEAR_AND_CUSTOMIZATION.md#3-growth-stats-gold)). |
| **Offline earnings** | When you come back, a sack over the battle holds the Gold and EXP earned while you were away. Alistair brings it, and a tap collects it. |
| **Task-powered upgrades** | Resources from real tasks pay for the *big* stuff: gear, skills, Techniques and training. |
| **Daily chest** | Hit your daily goal (e.g. 5 tasks) to open a chest. |
| **Cats by the road** | An Easter egg, one a day at most, shared with [the camp](CAMP.md): by chance at a new stage (1 in 25) or while farming, a tortoiseshell Maine Coon or a tuxedo cat sits beside the road and reacts as the knight passes: sleeping, grooming and mewing, bolting, a slow blink, trotting alongside, or a stretch and a yawn (`CatCameo`). |

---

## 3. How tasks turn into game power

**Category decides *what* you earn; tier decides *how much*.**

| Category (examples) | Earns | Used for |
|---|---|---|
| 🐕 **Care** (pets, family, kids) | Hearts ❤️ | [Training](GEAR_AND_CUSTOMIZATION.md#training-self--training): HP, healing, boss damage |
| 🧹 **Chores** (dishes, laundry, trash) | Ingots ⛓️ | Enhancing gear |
| 💼 **Work / Productivity** | Scrolls 📜 | Skill summons and Techniques |
| 💪 **Health** (workout, walk, shower, water) | Crystals 💎 | [Training](GEAR_AND_CUSTOMIZATION.md#training-self--training): ATK, crit damage, Gold and EXP |
| 🎯 **Personal** (reading, hobbies, learning) | Stars ⭐ | Gear summons |

**Tiers:** Small (1x), Medium (3x), Big (8x). "Took vitamins" = small, "Went to work" = big.
A Small task pays 2 Hearts / 6 Ingots / 2 Scrolls / 2 Crystals / 2 Stars (`Journal.BASE_REWARD`).

Every paid task also gives **EXP** toward the knight's level, whatever its category: Small, Medium and Big are
worth 6,000, 18,000 and 48,000 kills' EXP at the deepest stage reached (`Balance.TASK_EXP_KILLS`), so tasks
keep their weight all year and give, with the daily chest, about 60% of a typical day's EXP.

**Balance guards** (so it stays fun and honest):
- Each task counts for rewards **once per day**. Unchecking and re-checking doesn't pay twice.
- Logging **today or yesterday** pays ("forgot last night"). Older days can be filled in for the journal
  but don't pay.
- **Streak bonus:** +2% per consecutive day, capped at +50%.
- **Daily goal chest** at 5 tasks: 8 Stars, 15 Ingots, 20 minutes' worth of Gold and 12,000 kills' worth of
  EXP.
- The journal is saved in its own file, apart from the game save (the developer cheat *Reset to a fresh
  install* deletes both). Both are in [a backup](#backups).
- The game still progresses slowly without tasks (it's an idle game), but tasks are the fast lane.

---

## 4. "Learning" which tasks to suggest

No AI or cloud needed; simple statistics work well and run entirely on the phone:

1. For each task, look at the last ~4–8 weeks of history.
2. Compute **how often it's done on this weekday** (e.g. "Go to work": 95% of Mondays, 0% of Sundays).
3. Also compute **overall daily frequency** (e.g. "Feed dogs": 100% of days).
4. Score = weighted mix of the two, with more weight on recent weeks.
5. Tasks above a threshold go in the Ledger, along with pinned tasks and those added in
   the last week; **All tasks** lists the rest.
6. The player can overrule it for a task: **Every day** pins it to the top, **Never** leaves it under All tasks.

**What's due now comes first.** Checking a task off for today also notes the time (filling in yesterday doesn't). After 3
checks a task has a **usual time**: the middle one of its last 14, unless they're scattered over the day
(`Journal.usual_minute`). Pinned tasks stay on top; then come tasks within 90 minutes of their usual time, those missed earlier
today (latest first), tasks without a usual time, and those for later (soonest first). Ties go to the most likely.
The order is worked out when the page opens, a task changes or the player comes back to the app, never while
the list is just being read, so a row can't move from under a finger.

### The camp
The Camp tab opens a clearing by Vesper's shop where the knight sits by his fire. The Shop is entered from it and Last Light is held in it. How it works, how it looks and
how to add to it: [The camp](CAMP.md).

### Last Light
From 5 PM until midnight [Alistair](ALISTAIR.md), an owl, flies along with the knight in battle until the first visit to the camp. A tap on it leads to the camp, where it asks about the day once the
knight has sat down (at the camp, a tap on it or the Last Light button does): six questions with one tap each (mood, energy,
sleep, stress, getting things done, time with others) and an optional note. "Later", or leaving the camp, keeps what's been filled in
until the game closes. One begun before midnight and put off can still be finished until 5 AM (`Fireside.MORNING`), as that evening's. Finishing it, once a day:
- pays half a Small task's worth of every task currency (`Fireside.reward`);
- leaves the knight **rested**: +10% Gold and EXP for 2 hours, on top of everything else. A scroll at the top right of the battle (`FiresideButton`) shows the time left, and
  opens the answers. Time away counts only for the part the rest still covered (`Offline.gather`).

The answers are read again from Past pages. They're part of the journal, so they stay on the phone and are in its backups.
The code and the saves call it `Fireside`, its first name. Questions and answers are in `Fireside.QUESTIONS`: answers are saved by position, so add questions but never reorder.

---

## 5. Tech stack

- **Godot 4.8**: a free, open-source game engine. Great 2D tools (animation, particles, tilemaps), and it
  exports to Android.
- **GDScript**: Godot's Python-like scripting language. All game and app logic is written in it.
- **Portrait layout**: as in the genre (Slayer Legend, for one), the battle fills the top of the
  screen and the menus with a slim tab bar the bottom (Ledger / Self / Gear / Skills / [Camp](CAMP.md)). With
  no tab open the bottom is the **home pane**, a little under half the screen: the six slots of
  the [set of skills](SKILLS_AND_PROMOTIONS.md#1-skills) that fights now, to tap and cast (tasks live in the Ledger tab). The AUTO switch (off: skills cast only
  when tapped) sits in the battle's bottom right corner, over any menu. Opening a tab slides the menu up a little past
  half; tapping its button again closes it back to the home pane, where the game starts. The top bar, as in
  most idle games, has the hero's portrait with their level at the left (tap it for Self › Stats), the rank's
  crest (tap it for Self › Promotion), Gold, Stars, Ingots and Scrolls in two rows with a thin EXP bar under them, and a menu button at the
  right holding Past pages and Settings. The other two currencies, Hearts and Crystals, show
  on the Training page that spends them (`CurrencyChip`). Combat
  Power heads Self › Growth. Android's [back button](MENUS.md#the-back-button) goes back one step from anywhere, and every new screen takes part in it.
- **Storage**: JSON save files in the app's private storage (`user://`). A few thousand log entries a year is
  tiny, so no database is needed, and it's easy to back up and export.
- **Tests**: a small headless test runner (`tests/`) that checks the logic (dates, rewards, suggestions).
- **Trade-off**: lists, the calendar and notifications take a bit more work in a game engine than in native
  Android; notifications use a small native plugin (below).

### The tutorial
`Guide` (`scripts/ui/guide.gd`) lies over the whole screen and never blocks a tap or changes the page:
- **Vesper asks** for each favor once, in a bubble over the battle (`VesperSays`; in the Shop, from behind her counter). She waits
  while a boss fight, a Trial or a pop-up is on, and while Alistair brings loot. Tapping the bubble sends it away.
- **Her light** ([Lamplight](MENUS.md#pages)) falls on what to tap next: the tab, then the sub-page, then the button, scrolled into view once. It goes
  when the goal moves forward and, after the first three favors, after 20 seconds.
- **Her menu** (`FavorsDialog`, behind the `FavorButton` at the bottom left of the battle) shows the current
  favor, her story about it, its progress and pay, a hint on where to go, and Claim, with her thanks, once it's done. Closing it brings the light back. Claimed
  rewards fly to the Stars and Scrolls counters and the portrait.

A step's words are in `VesperFavors.STEPS` and `VesperTales`, and where it's done in `VesperFavors.way`. A page takes part through a `guide_target` function that
returns the thing to tap. A new step needs only those, and the tests walk the whole way to each one.

### Builds
**GitHub Actions** (`.github/workflows/android.yml`) runs the tests on every push, builds the Android plugin
(`native/android-notify`, Gradle), exports the APK through Godot's Gradle build plus a game pack, stamps the
build number into `build.json`, and publishes both to the rolling `stable` or `test` release. Every APK is
signed with the same key (the `DEBUG_KEYSTORE_B64` secret) so updates install over each other.

### Reminders (phone notifications)
Godot can't post notifications by itself, so `native/android-notify` is a small Android plugin (Java) that
schedules them with the phone's alarm service and puts them back after a reboot. CI builds it, the
`addons/knightly_notify` export plugin packs it into the APK, and the APK is exported through Gradle so the
plugin can be included. The rules (what to say, when) are GDScript in `scripts/systems/reminders.gd`, with
tests. Everything stays on the phone: no server, no account.

- **Evening reminder** (default 8 PM, 5–11 PM in Settings): scheduled a week ahead so it keeps coming
  even if the app isn't opened. Tonight's says how far you are from the daily chest or names a streak at
  risk, and mentions Last Light while it's still to do; it's skipped once the chest is earned.
- **"Your pack is full"**: when offline earnings hit their cap (8–12 hours, less what already waits in the sack).
- Android 13+ asks for permission the first time a reminder is switched on (Settings › Allow notifications).

### Updates
**Settings › Updates** (in the top bar's menu) keeps the phone current without reinstalling.

- **Channels.** CI publishes every push to a rolling GitHub Release (which branch feeds which channel is in
  [Workflow](WORKFLOW.md#channels-and-updates)). Each holds `version.json` (build number, channel, commit, notes, sizes), the game pack and the APK.
- **Game packs.** Most updates are a `.pck` of the game's code and art. The `Boot` autoload
  (`scripts/state/boot.gd`, loaded before everything else) mounts it from `user://update/` at startup, on top of
  what the APK shipped. Saves are untouched. Boot must stay self-contained (no other game scripts), since it
  runs before any pack is mounted.
- **Downloads.** A download is checked against the size and checksum in `version.json`, then waits as `next.pck`. The
  next start swaps it in, so the running game never has its files replaced under it. The pack it replaces is kept as `prev.pck`.
  Settings recognizes a finished download, pack or APK, and goes straight to "Restart now" or "Install".
  An APK's checksum is read once and noted in `apk_checked.json`, since reading the whole file holds the game up.
  The download belongs to `Game.updater`, not to the dialog, so it goes on when Settings is closed, and a toast says how it ended.
  It gives up only after 30 seconds without a byte.
- **APK updates.** `build.json` has a `base` number. It goes up when a change needs a new APK: the Android
  plugin, the autoload list, project settings, export settings, the app icon or `boot.gd` itself. `tools/raise_base.gd` raises it and records
  a fingerprint of those files in `tests/apk_side.json`; a test fails when they change without it. It takes a new number even for a
  second change on one branch, since phones may already have the first one's APK. A build with a new base downloads the APK
  and opens Android's installer (through the plugin). These only install over each other when CI signs every
  APK with the same key (the `DEBUG_KEYSTORE_B64` secret), and Android refuses one with a lower build number.
- **Safety.** Boot counts the starts with a pack that aren't confirmed yet. The count clears once the main screen is up
  (`Boot.healthy`) and the game has run for 10 seconds, or is left or closed, since a quick look on a phone often
  ends sooner. A pack that fails two starts in a row is thrown away at the next start and the last good pack runs, or the
  APK's version if there's none; one start killed by the phone doesn't count against it. Settings still offers that
  build, as "Try it again", but the startup check doesn't announce it. Every pack is dropped when a
  different APK gets installed.
- **Checks.** Optionally at startup (a toast says an update is ready), or with the button in Settings.
  Builds made in the editor (build 0) never check on their own.

## 6. Data model

Two save files, both JSON:

```
journal     tasks   id -> name, category, tier, pinned, hidden, archived, created
            logs    day -> task ids done that day, in the order logged
            paid    day -> task ids that already paid that day
            chests  day -> true once that day's chest was claimed
            times   day -> task id -> minutes since midnight when it was checked off that day
            firesides  day -> question id -> answer 1 to 5, and the note
game save   gold, currencies, growth, training, items, equipped, summons, free_pull_day, skills,
            skill_slots (the Farming set), boss_slots (the Bosses set), techniques, forms and boss_forms (the Form each set has picked in each row), rank, hero_level, exp, attributes, errand, stage, best_stage,
            waves (cleared in the lap under way), lap_done (its chest opened since the last boss), appearance, settings, outfits_seen, last_seen, spoils (earned while away and not collected yet: gold, exp, seconds), rested_until, cat_day (the last cat met), hidden (what hasn't turned up yet, only ever filled by a new game), began (a new game's first day), vesper (what the shopkeeper said and has told),
            alistair (the same for the owl, the last morning it brought the night's loot, and the last evening it flew down to the camp)
```

Each file carries a `version`. A build keeps what a save holds that it doesn't know (keys, ids, extra skill
slots) and values above its own limits (favors, awakening, rank, equipped gear, looks, a task's tier or category) aside, and writes them back unchanged along with
the newer `version`. So a rollback to an older build (see [Updates](#updates)) doesn't undo what a newer
build saved: it waits until the newer build returns. A key never changes shape; a new meaning gets a new key.

Both files are written by `SaveFile`: to a temp file that replaces the real one only once it's whole. A start that
loads a file well keeps it as `.bak`, which the next start falls back to if the file is missing or unreadable.
A value of the wrong type is taken from `.bak`, or loads as its default if that hasn't got it, and the rest is kept. Any damaged file is copied to `.unreadable`,
and a toast tells the player.

Everything is stored **locally on the phone**; optional cloud sync may come later.

### Backups
**Settings › Backup** (`BackupBox`) saves the whole game, `{"save", "journal"}` as JSON, to a file wherever the phone's file picker can reach,
or copies it as text. **Restore** brings it back from either, after saying what the backup holds.
- Both halves come from one moment, so nothing pays twice: what was paid since goes with the days it was paid for. The time since the backup counts as time away.
- The update channel and developer mode stay as they are on the phone (`Cheats.KEPT_SETTINGS`).
- A backup of the Ledger alone, as older builds made, still restores. The knight stays as he is, and what was already paid today and
  yesterday stays paid (`Journal.keep_paid`).

---

## 7. Roadmap

What's built and what's next is tracked in [ROADMAP.md](ROADMAP.md).

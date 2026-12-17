# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### 1. Enemies and bosses per land
Today every land uses the same two enemies (ghoul, wraith; `tools/art/enemies.py`), tinted to fit
(`Biomes.LIST[i].tint`), and bosses are a scaled, reddened regular enemy.
- Draw 2 regular enemies and 1 boss for each of the 8 lands, in the same style (64×64 frames, 4-frame walk
  or float, facing left; bosses larger). Examples: Blightwood rot-stag and spore-hag; Mire drowned knight;
  Frostfang frost wight; Bone Wastes ash ghoul and bone colossus; Emberhold cinder golem; Cathedral hollow
  priest; Abyss void stalker.
- `Biomes.LIST` names each land's enemy kinds and boss; combat and the battle view use them.
- The lands' art is independent, so it can be drawn by parallel subagents, one land each.
- **Done when** a screenshot of each land (`screenshots.sh one … stage=N`) shows its own enemies and boss,
  tests cover the new enemy data, and ART_DIRECTION lists them.

### 2. More lands (8 → about 14)
The year sim reaches chapter ~28, so with 8 lands each one lasts a month or more late in the year. Aim for a
new land every 2–3 weeks.
- Add about 6 biomes in `tools/art/biomes.py` (same five layers; keep the contrast rule) with motes and tint,
  then re-spread the `from` chapters in `scripts/systems/biomes.gd` using the year sim.
- Candidate lands: Plague Quarter, Sunken Library, Crystal Hollows, Stormspire Peaks, Iron Foundry,
  the Sky Bastion.
- **Done when** each new land has a preview and an in-game screenshot, the year sim shows a new land about
  every 2–3 weeks, and the ART_DIRECTION biome table is updated.

### 3. Companions
The last "depth" feature: a pet or squire that fights beside the knight and grows from logged tasks.
- Needs design choices from the user first (what kind, what it does, how it levels, which resource).
- **Done when** the design is in a doc, the companion shows in battle, and the year sim still paces to ~1 year.

### 4. Smart Today list: the rest
- Time-of-day sorting ("Let the dogs out" first in the morning), learned from when tasks get checked.
- Export the journal to a file (today it's clipboard copy/restore).
- **Done when** both are in, with tests.

### 5. Home-screen widget
Check off tasks without opening the app. Needs native Android work in `native/android-notify`, so it ships
as a new APK (raise `base` in `build.json`).

### 6. Hero XP and levels
There's no XP or hero level yet; the daily check-in (7) boosts XP income, so this comes first.
- Needs design choices from the user first: what earns XP (kills, stages, logged tasks), what a level gives
  (stats, unlocks, a currency), the level curve, and where the level shows (top bar, Hero page).
- **Done when** the design is in SKILLS_AND_PROMOTIONS, XP and level are saved and shown, tests cover the
  curve, and the year sim still paces to ~1 year.

### 7. Evening check-in
A short end-of-day reflection, once per day, from 5 PM until midnight.
- **Questions.** Five multiple-choice questions, one tap each. Mood today (e.g. great / good / okay / low /
  rough), plus four alike, for example: energy, sleep last night, stress, how productive the day felt.
  Then a short free-text note on what went well or badly.
- **Where.** A small floating scroll icon on the right side of the battle pane while the check-in is open
  (after 5 PM and not yet done today); tapping it opens the check-in. Draw the icon in `tools/art/`.
- **Rewards.** Some of each journal currency (start near one Medium task's worth, `Journal.BASE_REWARD` ×
  `TIER_MULT`, and tune with `/sim-year`), plus +10% gold and +10% XP income for 2 hours. The boost shows
  while active (timer in the top bar or over the battle) and counts toward offline earnings only for the
  time it was running.
- **Journal.** Answers are saved per day with the journal (not the game save). Selecting a day in the
  journal shows the same scroll icon when that day has a check-in; tapping it shows the answers and note.
- Maybe: the 8 PM evening reminder mentions the check-in when it's still open.
- **Done when** the check-in can be done once a day after 5 PM, rewards and the boost apply (with tests for
  the time window, once-per-day rule and boost expiry), past answers open from the journal, the scroll icon
  and dialog are checked in screenshots, and DESIGN describes it. Needs item 6 for the XP part.

## Later
- More animation: hero hit and death frames, enemy attack frames, boss special attacks.
- A release build signed with a private key, and a store listing.

## Ideas
(Unsorted. Add freely; they get sorted into the list above from time to time.)
- A red dot on the Journal button when a task from the journal hasn't been logged in a while.
- Artifact weapons: a "final" item per slot above the top tier, with further upgrades than the tiers below
  and its own levelling system (not copies and merges). Shown as a single gold-framed tile under the grade
  rows. Needs design choices first: how it's unlocked, what it levels with, and what it adds.
- More cheats as testing needs them (currencies, skip to a stage or rank, max a skill).
- A look of its own for each of the 4 tiers in a grade (today the tiers share their grade's weapon and icon).
- Collection tile for the summon results (show what was pulled as a grid of tiles, newest first).
- Update rollback on the second failed start instead of the first, so one start killed by the phone can't
  roll a good build back. Lives in `boot.gd`, so it needs a new APK (raise `base`); worth doing alongside
  the next change that needs one anyway.

## Bugs
(None known.)

## Recently done
- Fixed good updates being rolled back: a start only counted as working after 10 seconds of play, so a quick
  look followed by a later restart threw the build away, and Settings then refused it. Leaving the app now
  confirms the build, and a rolled-back build can be downloaded again ("Try it again").
- Readability pass: a bold cut of the body font, 22 px minimum text, brighter secondary text, taller
  buttons and task rows, a full-width bottom tab bar with pixel icons (Today, Hero, Gear, Skills, Summon),
  and the Journal and Settings as icon buttons in the top bar. Pages scroll when they don't fit.
- Hero growth rows with stat icons and a before → after preview of the real stat, and the stats as a
  two-column list.
- Gear and skill collection tiles (level corner, copy bar, names), red-dot alerts on tabs, sub-tabs and tiles,
  hold to repeat on upgrade buttons, an expand button that gives the menu the battle's space, and pixel
  icons for the symbols the body font lacked.
- Skill and gear details open in a pop-up when a tile is tapped, leaving the pages to the collection.
- A simpler Gear page: large tiles, four to a grade row, no names (they're in the pop-up).
- Developer mode in Settings with a Cheats menu (Unlock all gear) for testing.
- Easter egg: two cats (a tortoiseshell Maine Coon and a tuxedo) turn up by the road now and then, with six
  little scenes, and a cheat to see one every stage.
- Lists scroll by dragging anywhere on them (before, only the gaps between buttons and tiles worked).
- Development workflow: a short CLAUDE.md, WORKFLOW.md, chat shortcuts, review and balance helpers,
  screenshot tooling in `tools/dev`.
- In-app updates with Stable/Test channels; game-pack updates without reinstalling, with rollback.
- Medieval menu kit, readable fonts, 8 lands with ambient particles and tinted enemies.
- Sound and music; daily reminders; streak outfits.
- Late gear grades with awakening; skill fusion; skills, Techniques and promotions with a 1-year pace.

# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### 1. Character art: finish the move to PixelLab
The hero, ghoul and wraith now come from PixelLab ([How the art is made](ART_DIRECTION.md#how-the-art-is-made)).
It beat rendering free 3D models (KayKit, through Blender), which looked like small 3D and had no ghoul or
wraith. The account is on the free trial: the last 12 of 40 generations are kept for fixes, so new
characters wait for a paid plan.
- **Hair styles and outfits show nothing yet.** The hero stays the base drawing for now; the Look tab keeps
  its 4 hair styles and the 8 earned outfits (headgear and the Crimson Mantle cape) as placeholders, and
  outfits still unlock. Ways to bring them back later:
  draw each as a PixelLab variant of the hero with its own animations (about 4 generations each, so 11
  variants need a paid plan); turn outfits into color schemes and drop hair styles; or draw headgear on top
  in code, placed on the head in each frame. `hero.py` still draws the old outfit layers, and
  `test_outfits.gd` still checks them.
- The weapon icons still use `hero.py`'s nine blade shapes, while the hero holds one sword shape whose glow
  follows the grade. A sword per grade would need a start frame and animations per grade.
- Hit and death animations aren't drawn (the hero flashes instead), and the enemies have no attack.
- **Done when** hair styles and outfits show again, or are replaced, and `hero.py` is gone.

### 2. Battle flow: quick kills and a steady run
A clip of Slayer Legend, at a stage the player outlevels (one hit per enemy), stepped through at 10 frames a
second:
- **The hero never stops for weak enemies.** He runs in place about 40% across the pane while the road
  scrolls, and only leaves the run pose to swing.
- **One enemy every ~2.5 s.** It appears at the right edge, reaches the hero in about 0.5 s and dies; then
  about 2 s of open road.
- **The swing takes ~0.3 s:** one wind-up frame (sword raised), then the slash with a large arc and a hit
  spark, with a short lunge toward the enemy. The damage lands on the slash frame. He is back in the run
  pose about 0.2 s later.
- **Deaths are instant and loud:** the enemy bursts into red pixel bits and spark streaks (about 0.3 s) and
  drops a coin and an EXP orb that pop out and fly back. A loot panel at the top left adds up "+gold" and
  "+EXP" for about 1.5 s, then fades. One-hit kills show no damage numbers.
- **The stage bar steps up with each kill** (about 12 per stage). When it fills, a treasure chest walks in
  as the stage's last target. A stage of weak enemies takes about 30 s.

Ours today: enemies spawn at x 185 and close at 33 art px/s, so the first takes about 4.6 s to arrive. The
hero stops while any enemy is in reach. His attack (6 frames at 14 fps) starts on the hit event, so the arc
shows about 0.3 s after the damage, and a kill switches him straight to run, cutting it off (see Bugs).
Killed enemies fade out under floating "+gold" text.

Plan:
- **Swing, then hit.** Combat emits a swing event and applies the damage a fixed wind-up later (about
  0.1 s, shorter with attack speed), so the slash frame and the damage line up. The attack row becomes
  wind-up, slash and follow-through (about 4 frames from the PixelLab attack, no new generations), plus a
  short lunge in code. A started swing always finishes; after a kill it blends into the run.
- **Run through weak enemies.** The road keeps scrolling during a swing that kills. The hero stops only for
  enemies that take several hits, bosses and the Trial.
- **Faster approach, steady gaps.** Tune `RUN_SPEED`, `ENEMY_WALK`, `SPAWN_X` and `SPACING` in
  `combat.gd` so that an enemy crosses from the edge in about 0.5 s and single enemies come about 2.5 s
  apart. Wave sizes (item 9) build on this; the first stages stay at single enemies, as in the clip.
- **Death burst and loot.** A pixel-burst death effect in `fx.py`; a coin and an EXP orb that fly to the
  top bar; a stacked loot panel at the top left of the battle pane in place of floating "+gold". Keep
  damage numbers only for hits that don't kill.
- **Stage bar per kill**, and consider a chest as the last target of each stage (its reward belongs to
  item 10).
- **Pace:** faster kills raise gold per hour, so lower gold per kill to keep income per hour, update
  `Combat.seconds_per_kill` (offline gold uses it) and check with `/sim-year`.
- **Done when** a screen recording of an early stage shows a kill every ~2.5 s with the slash landing on
  the damage and never cut off, tests cover the swing timing and the new spacing, and the year sim keeps
  the ranks on their days.

### 3. Enemies and bosses per land
Today every land uses the same two enemies (ghoul, wraith; `tools/art/characters.json`), tinted to fit
(`Biomes.LIST[i].tint`), and bosses are a scaled, reddened regular enemy.
- Draw 2 regular enemies and 1 boss for each of the 8 lands with PixelLab: add them to `characters.json`
  (about 3 generations each, so this needs a paid plan) and list their sheets in `characters.py`. Examples: Blightwood rot-stag and spore-hag; Mire drowned knight;
  Frostfang frost wight; Bone Wastes ash ghoul and bone colossus; Emberhold cinder golem; Cathedral hollow
  priest; Abyss void stalker.
- `Biomes.LIST` names each land's enemy kinds and boss; combat and the battle view use them.
- **Done when** a screenshot of each land (`screenshots.sh one … stage=N`) shows its own enemies and boss,
  tests cover the new enemy data, and ART_DIRECTION lists them.

### 4. More lands (8 → about 14)
The year sim reaches chapter ~28, so with 8 lands each one lasts a month or more late in the year. Aim for a
new land every 2–3 weeks.
- Add about 6 biomes in `tools/art/biomes.py` (same five layers; keep the contrast rule) with motes and tint,
  then re-spread the `from` chapters in `scripts/systems/biomes.gd` using the year sim. Each land needs one
  area name per chapter (a test checks it); the region map picks up new lands by itself.
- Candidate lands: Plague Quarter, Sunken Library, Crystal Hollows, Stormspire Peaks, Iron Foundry,
  the Sky Bastion.
- **Done when** each new land has a preview and an in-game screenshot, the year sim shows a new land about
  every 2–3 weeks, and the ART_DIRECTION biome table is updated.

### 5. Companions
The last "depth" feature: a pet or squire that fights beside the knight and grows from logged tasks.
- Needs design choices from the user first (what kind, what it does, how it levels, which resource).
- **Done when** the design is in a doc, the companion shows in battle, and the year sim still paces to ~1 year.

### Progression path
Items 4–10 are the first batch of a progression pass modelled on the genre: a hero level track beside stage
and rank, a new system opening at most ranks, multipliers over small increments, and dailies that add up
(here, real tasks are the dailies). The later systems of the pass are under **Later**. Every item keeps the
ranks on the days in the year sim: new multipliers mean re-tuning the enemy curve, not a faster year.

### 6. Hero level and Squire's Orders
The genre has three progression tracks (level, stage, rank); the game has the last two.
- Hero level from EXP: kills (more per stage) plus a chunk for each task logged, by tier. Each level gives a
  point to spend on a small attribute panel (e.g. Might ATK %, Fortitude HP %, Fortune Gold/EXP %). Levels
  gate Adventure (item 7).
- Squire's Orders: a one-time chain of about 30 steps (buy ATK, summon a weapon, equip a skill, log tasks,
  win the Squire trial …) that introduces each system as it opens, pays Stars and Scrolls, and ends around
  Banneret.
- Design choices for the user first: the level curve, what a level's point buys, and where the level shows
  (top bar, Hero page). The evening check-in (item 15) boosts XP income.
- **Done when** both are saved and shown on the Hero tab, tests cover EXP, points and the chain, the year sim
  still paces the ranks, and DESIGN describes both.

### 7. Adventure (daily dungeons)
- An Adventure page opening around Sergeant, with dungeons gated by hero level: Ingot Mine (Ingots) first,
  then a Scroll Archive (Scrolls) and a Boss Rush (Stars). Each has floors that get harder; the deepest
  floor cleared sets the payout.
- One free key per dungeon a day; the daily goal chest gives extra keys, so tasks stay the fast lane.
- Short timed runs in the battle view.
- **Done when** each dungeon is playable with a screenshot, keys and floors are saved and tested, and the
  year sim runs dungeons daily and still paces to ~1 year.

### 8. Rally and deepest-stage rewards
- Logging a Big task starts a **Rally**: an hour of double gold and EXP (in place of the genre's ad boosts).
  Another Big task extends it rather than stacking.
- Offline earnings come from the deepest stage cleared, not the current one, and a stage gold multiplier
  steps up every 10 stages, so pushing deeper pays even when you farm lower.
- **Done when** both are in with tests and the year sim still paces to ~1 year.

### 9. Stage road: waves, boss ramp and a breather
- **Wave sizes per stage**: from 1 enemy on the first stage up to 18 (first reached around the end of the
  first month), holding for a few stages then changing, and varying rather than only growing late on. Big
  waves come in packs that fit the battle pane. Area skills (Cleave, Ember Wave) pay off on big waves,
  single-target skills (Rend, Void Rend) on small ones.
- **Boss HP multiple that ramps**: about 6× early, rising through the mid game to something like 50–100× by
  late chapters, so late bosses test burst damage rather than staying power.
- **A breather in the curve**: a flatter stretch of enemy growth in the middle of the year, so progress there
  feels earned rather than gated. Place it with the year sim.
- **Done when** the battle view spawns waves, tests cover wave size and boss multiples, and the year sim
  keeps the ranks on their days.

### 10. Stage rewards: per-wave gold, per-kill materials, gear drops
- Gold (and EXP, item 6) is a fixed budget per wave, split among its enemies, so clear speed is what matters.
- Materials (Ingots now; more as systems arrive) roll per kill, so bigger waves pay more of them.
- **Low-grade gear drops** from kills: a small chance, a fixed grade per stage that rises up to a ceiling
  (about Steel), weapons on most stages and accessories on every 5th. A trickle that never replaces Star
  summons, so tasks stay the fast lane.
- The deepest-stage idle income and Stage Gold ladder are item 8.
- **Done when** rewards follow the split, drops land in the bag with a toast, tests cover both, and the year
  sim still paces.

### 11. Skill loadouts and the "what's holding you back" hint
- Two saved skill loadouts, Farming and Bosses. Boss fights and promotion trials switch to Bosses on their
  own.
- The Promotion page names what's holding you back, in this order: a trial waiting, then the loadout, then
  the upgrade furthest behind (gear, training, Techniques), then farming.
- **Done when** both are in with tests and a screenshot of the hint.

### 12. Orders (the class ladder)
The genre's first big goal: a second permanent ATK/HP multiplier on top of promotions.
- Opens at Templar (days 33–42), starting the mid game. An Orders banner paid with **Stars** (shared with
  gear summons, so the player chooses), with summon levels and pity like the other banners.
- About 12–15 Order ranks with original names. Merge 5 → 1 of the next rank, enhance with Ingots. The
  equipped Order multiplies ATK and HP; owned ones add a little, like gear.
- A crest for each Order on the Hero tab; maybe a tabard color on the knight.
- **Done when** the design is in SKILLS_AND_PROMOTIONS, banner, merge and enhance work with tests, and the
  re-tuned year sim shows the ranks on the same days and Orders climbing all year.

### 13. Smart Today list: the rest
- Time-of-day sorting ("Let the dogs out" first in the morning), learned from when tasks get checked.
- Export the journal to a file (today it's clipboard copy/restore).
- **Done when** both are in, with tests.

### 14. Home-screen widget
Check off tasks without opening the app. Needs native Android work in `native/android-notify`, so it ships
as a new APK (raise `base` in `build.json`).

### 15. Evening check-in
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
- Progression pass, after items 6–12, roughly in the order they open:
  - **Land relics** (from Templar–Warden): each land's boss drops blueprints for that land's relic, a passive
    stat crafted and levelled without failure odds. Pairs with item 4.
  - **Skill mastery** (from Warden): levels past Lv 30 for skills you use, fed by spare copies.
  - **Stat rows** (from Champion): pages of rolled stats, rerolled with a scarce currency; from Abyssal Knight
    they awaken, with a safe upgrade or a gamble.
  - **Order awakenings** (from Ashen Knight): spend spare top Orders to awaken and raise the enhance cap.
  - **War Table** (from Grave Knight): essence every few stages unlocks timed nodes that raise resource
    gains; breakthroughs boost the promotion multipliers. One of these late systems also raises the crit and
    attack speed caps.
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
- **The hero's attack is cut short when a hit kills the last enemy in reach.** The attack skips or only
  half plays: `BattleView._process` switches the hero to `run` as soon as combat moves on. Fixed by item 2's
  "swing, then hit".

## Recently done
- Characters drawn by PixelLab: a chibi hero (idle, run, a slash attack with a big arc), ghoul and wraith,
  made by `tools/art/pixellab.py` from text and turned into sheets by `characters.py`. The hero still
  recolors with the Look options and gear grades (by material). Chosen over rendering free 3D models in
  Blender after a side-by-side test.
- Stage bar, Challenge Boss button (auto-boss now off by default), region map with a banner per land and
  free travel between reached stages, named areas and zones.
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

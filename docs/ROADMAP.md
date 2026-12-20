# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### Screen sizes: finish the Fold8 Ultra and check other phones
In: `ScreenFit` keeps art and text the same size on any screen (the Fold8 Ultra's cover lays out in
720 × 1680, the opened inner screen in about 1500 × 1670), the battle takes a third of a taller screen's
extra height, and the menus add columns on a wide screen (`ReflowGrid`). The user chose "battle on top,
wider menus" for the opened Fold.
- **Confirm on the phone:** Settings › Cheats shows the screen size and density folded and opened. If the
  density isn't about 420, fix `ScreenFit.DEVICES`; check that unfolding mid-game re-lays out without a
  restart (it does in `unfold=`).
- **Left to tidy when opened:** the knight stands about two thirds across a wide battle (enemies must
  still enter at the edge; maybe let them fade in nearer instead), the stage bar runs the full width, the
  Look tab's pickers and the Summon results box stretch, and banners shown before a resize keep their
  old place. Check the cover's camera hole against the top bar, and the crease against the battle.
- **Other phones:** add a few common sizes to `ScreenFit.DEVICES` (a 20:9 phone, a small one, a tablet)
  and check every tab on them.
- **Done when** the user has checked both Fold screens on the phone, the tidy-ups above are in, and every
  tab is checked on the added devices.

### Home pane and half-screen menus (proposed, waiting on the user's choices)
The layout moves toward the genre's (Slayer Legend's): the battle takes the top half, a slimmer tab bar, and
with no tab open the bottom half is a **home pane** where the equipped skills are tapped to cast.
- **Layout.** Menus plus the tab bar take half the canvas (640 of 1280; today 720). `NavBar.HEIGHT`
  112 → about 80 (32 px icons over 22 px labels, the smallest text allowed). `main.battle_height` becomes
  half the canvas less the top bar, so taller screens still split their extra height; check the Fold
  shapes (`device=`) and the wide opened Fold (`ReflowGrid`).
- **Home pane.** A new page in `Tabs` shown when no tab is picked (NavBar's `current = -1`): six large
  skill slots (about 104 px, cooldown sweep, ready glow, buff bar, PASSIVE tag, locked slots name their
  rank), reusing `SkillBar`'s drawing and `Combat.request_cast`. Choice A (recommended): today's chest
  progress, the top three tasks and "+ New task" under the skills. Choice B: skills only, bigger tiles.
  Maybe an AUTO toggle that stops skills casting on their own (a new saved setting: `/save-change`).
- **Tabs toggle.** Tapping the open tab's button again closes it and shows the home pane; the app opens on
  the home pane. While a menu is open the small in-battle `SkillBar` stays so skills can still be tapped;
  on the home pane it hides. The expand button stays.
- Open questions for the user: A or B; whether Today stays a tab if A puts tasks on the home pane; AUTO.
- **Done when** the chosen layout is in with tests for the toggle and the home pane, checked in screenshots
  on every device and in a capture of casting from the home pane, and DESIGN / ART_DIRECTION describe it.

### Skills pass 2: tailored skills, their UI and PixelLab art
The first overhaul gave every skill the same reach (anything on screen) and drew all icons and effects in
code. This pass tunes each skill on its own, reworks the skill screens and redraws the art in PixelLab.
Start by going through the skills with the user: decisions first, then the work.

- **Each skill on its own (ask the user first).** Go through the 18 skills one at a time with short
  multiple-choice questions: what it should feel like, its reach, when it casts, its second effect and its
  look. Known so far: some skills should be melee only, Cleave first (it sweeps the enemies in sword reach,
  not the whole screen). Today every skill reaches `Combat.SKILL_RANGE`; give each skill its own reach in
  `SkillDB.SKILLS` (melee, a few enemies ahead, or the screen) and let `Combat._try_cast` and the casting
  rules use it. Then re-check the budget (`/skill-table`; a melee area skill hits fewer enemies, so its
  `AOE_SHARE` scoring may need a reach factor), the year sim (`/sim-year`) and the tests in
  `test_skill_casting.gd`, and update the skill table in SKILLS_AND_PROMOTIONS.
- **Skill UI (ask the user what to change).** The Skills page (`SkillsPanel`: slot cards, the collection
  grid, the details pop-up) and the battle's skill row (`SkillBar`: icon size and place, the cooldown
  sweep, the ready glow, the buff bar, taps). Known: with six slots the row reaches the enemies' feet on
  the road. Check each change in screenshots and captures (`skills=`, `cast=`, `tap=ID@N`).
- **PixelLab icons and effects.** Redraw the 18 skill icons (32×32, now `tools/art/skill_icons.py`) and the
  effect sheets (now `tools/art/skill_fx.py`) with PixelLab, the way characters and the chest are made:
  descriptions in a JSON file, `tools/art/pixellab.py` keeps the raw output under `tools/art/pixellab/`,
  and a script turns it into the game's files (keep the grade-colored frame on icons, square frames on
  sheets so `BattleView` still reads them). `pixellab.py` only makes characters and props so far: add
  single images for icons and animations for effects, and log the generations used (paid plan). Compare
  one icon and one effect side by side with the current ones before doing all 18, and let the user pick.
- Also left from the first pass: a looping aura per buff instead of the one shared loop tinted by grade,
  a look for Frenzy's cleave-through hit and for a stunned enemy, a setting to turn the screen shake
  down, and a listen to the skill sounds on the phone against the music.
- **Done when** each skill's reach and role are settled with the user and in with tests, the budget and
  the year sim hold, the reworked skill UI is checked in screenshots and captures, and the icons and
  effects the user picked are made by PixelLab from scripts in `tools/art`.

### The Shop (the Summon tab becomes a shop with a shopkeeper)
Rename the Summon tab and system to the **Shop**, and rebuild the page around a shopkeeper, laid out like
the shops in idle RPGs of the genre (Slayer Legend's, for example): the keeper at the top, the wares below.
- **Rename.** The tab label and nav icon (`tools/art/nav_icons.py`), `SummonPanel` (`scripts/ui/summon_panel.gd`)
  → a shop panel, the alert key, screenshot options and every doc (DESIGN, GEAR_AND_CUSTOMIZATION,
  SKILLS_AND_PROMOTIONS, ART_DIRECTION, README). Keep the `summons` save key, or migrate it with a test, so
  old saves keep their banner levels and pity.
- **The shopkeeper.** An original mascot: a cute medieval goth girl (dark dress and lace, pale skin, black hair
  with a ribbon or veil, a candle or lantern; her name is the user's choice). A bust portrait at the top of
  the page with a small idle animation (blink, sway, candle flicker), drawn in PixelLab (paid plan) or in
  `tools/art`, in the game's pixel style. A speech bubble with short lines that react: a welcome, a big pull,
  a rare pull, not enough Stars, nothing new today.
- **The wares.** Sections as sub-tabs or cards: gear banners (Stars), the skill banner (Scrolls), later the
  Orders banner (item 11). Each banner card shows its art, summon level and progress, pity, and the x1 / x10 /
  x30 buttons with their costs. Pull results reveal as a grid of tiles, newest first, with a glow for rare
  grades.
- Choices for the user first: her name and look; whether the shop also sells things beyond summons (a free
  daily pull, deals paid with task currencies); whether "summon" stays as the word for a pull inside the shop.
- **Done when** the tab reads Shop everywhere, old saves keep their summon progress (tested), the keeper shows
  with her lines in screenshots of each section and a pull result, and ART_DIRECTION describes her.

### Rank crests
A crest for each of the 18 ranks (Recruit to Legend), as the genre shows beside the portrait (Slayer Legend's dark emblem next
to the level).
- Draw the crests in `tools/art` (or PixelLab), growing grander up the ranks: plain iron for Recruit, then
  colors and trim that follow the gear grades, up to an ornate one for Legend.
- Show the current crest in the top bar beside the portrait (tap for Hero › Promotion), and on the
  Promotion page next to each rank. It needs room in the top bar, so it pairs with **Leaner screen**
  (moving counters off the bar).
- **Done when** every rank has a crest, it shows in the top bar and on the Promotion page (checked in
  screenshots), and ART_DIRECTION lists the crests.

### Leaner screen: a taller battle and fewer top-bar counters
Give the battle more of the screen and trim what sits around it.
- **Counters where they're spent.** The top bar shows six counters. Keep Gold and Stars (or whichever few
  are used everywhere) and show the others on the pages that spend them, as the genre does: Scrolls on the
  skill banner, Ingots on Gear (enhancing), Hearts and Crystals beside Power and Vitality training. The
  Today rows already show what each task pays.
- **A taller battle.** Try raising `BATTLE_HEIGHT` (`scripts/main.gd`, 460 today) by slimming what's below:
  the sub-tab row, the Today header, row heights and the tab bar, without going under 48dp touch targets or
  `UITheme.MIN_FONT`. Compare a few heights in screenshots before choosing.
- **A smaller expand button.** The corner brackets (`expand`/`collapse` in `tools/art/nav_icons.py`, 68 px in
  the battle's corner) take a lot of the battle. Try a smaller or subtler button (a thin tab on the
  battle's bottom edge, or a small chevron) that still has a 48dp touch area.
- **An icon on the daily chest button.** Today's "Chest 0/5" / "Open chest!" button gets a chest icon
  (closed while filling, glowing when ready), drawn in `tools/art`.
- Fewer counters also fixes their crowding: today all six drop to 22 px and nearly touch once each reaches
  five characters ("38.8K").
- **Done when** each change is checked in screenshots on the main pages, the counters moved off the top bar
  show where they're spent, and the docs describe the new layout.

### Tasks rework
Item 12 (smart Today list) covers sorting and export; this is about the list itself.
- **A fresh save starts empty.** No sample tasks: the Today page shows a short message inviting the player
  to add their first task, with the "+ New task" button beside it. Check the first-run flow, Squire's
  Errands' "Log your first task" step and the tests that expect the sample tasks.
- **A lighter edit control.** The quill button on each row (`TodayPanel`, 68 px) is large and crowds the
  row. Options to try: a small pencil in the row's corner, a long press on the row, or a swipe that shows
  edit and delete. Keep editing as easy to find.
- Other rough edges in the task list as they come up while reworking it.
- **Done when** a fresh save shows the empty-list message, the new edit control is checked in screenshots,
  tests cover the empty start, and DESIGN describes the Today page.

### Tutorial: Squire's Errands becomes a fuller guide
- **A new name.** Squire's Errands works but isn't loved; pick a new one with the user (it can't be
  "Orders", which is item 11).
- **Better looks.** The battle card and the Hero › Level card are plain text in a box. Give the tracker a
  parchment look, a clear "ready" state and a small reward preview, and a claim effect (reward icons flying
  to the top bar).
- **A real tutorial.** Steps that point at what they ask for: highlight the button or tab to tap (a pulsing
  outline or a pointing hand), a line of explanation the first time each system opens, and steps for
  logging tasks and the journal. Later chains for systems opening after Banneret (Orders, Adventure,
  relics) reuse the same goal kinds.
- **Done when** the guide has its new name everywhere (keep the `errand` save key or migrate it with a
  test), highlights work for each step's target, it's checked in screenshots, and DESIGN and
  SKILLS_AND_PROMOTIONS describe it.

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
- Hit and death animations aren't drawn (the hero flashes instead), and the enemies have no attack
  animation: a blow is a lunge drawn in code (`BattleView._enemy_lunge`) until each enemy gets one.
- **Done when** hair styles and outfits show again, or are replaced, and `hero.py` is gone.

### 2. Enemies and bosses per land
Today every land uses the same two enemies (ghoul, wraith; `tools/art/characters.json`), tinted to fit
(`Biomes.LIST[i].tint`), and bosses are a scaled, reddened regular enemy.
- Draw 2 regular enemies and 1 boss for each of the 8 lands with PixelLab: add them to `characters.json`
  (about 3 generations each, so this needs a paid plan) and list their sheets in `characters.py`. Examples: Blightwood rot-stag and spore-hag; Mire drowned knight;
  Frostfang frost wight; Bone Wastes ash ghoul and bone colossus; Emberhold cinder golem; Cathedral hollow
  priest; Abyss void stalker.
- `Biomes.LIST` names each land's enemy kinds and boss; combat and the battle view use them.
- **A monster for each promotion trial.** Today the trial rival is the hero sprite, recolored
  (`BattleView`, `rival_look()`). Replace it with a monster for each of the 17 trials (Squire to Legend,
  `Promotion.RANKS`), growing in size and menace up the ranks: early ones a little bigger than a regular
  enemy, mid ones twice the knight's height, the last few looming over the battle pane (drawn larger in
  PixelLab, within its size limit, and scaled to fit). Each has a name, an idle, an attack animation and an
  entrance that suits it; the late ones maybe a special attack too. A possible ladder: giant rat king, bog
  troll, dire wolf, ogre, wyvern, stone golem, basilisk, elder treant, chimera, hydra, frost giant, lich,
  ash dragon, bone dragon, abyssal horror, void titan, world-eater. Also a paid-plan PixelLab job (about
  3 generations each, more for the big ones). Names show on the Promotion page and in the trial banner.
- **Done when** a screenshot of each land (`screenshots.sh one … stage=N`) shows its own enemies and boss,
  a screenshot of a few trials shows their monsters at their sizes, tests cover the new enemy and trial data, and
  ART_DIRECTION lists them.

### 3. More lands (8 → about 14)
The year sim reaches chapter 25–26, so with 8 lands each one lasts a month or more late in the year. Aim for a
new land every 2–3 weeks.
- Add about 6 biomes in `tools/art/biomes.py` (same five layers; keep the contrast rule) with motes and tint,
  then re-spread the `from` chapters in `scripts/systems/biomes.gd` using the year sim. Each land needs one
  area name per chapter (a test checks it); the region map picks up new lands by itself.
- Candidate lands: Plague Quarter, Sunken Library, Crystal Hollows, Stormspire Peaks, Iron Foundry,
  the Sky Bastion.
- **Done when** each new land has a preview and an in-game screenshot, the year sim shows a new land about
  every 2–3 weeks, and the ART_DIRECTION biome table is updated.

### 4. Companions
The last "depth" feature: a pet or squire that fights beside the knight and grows from logged tasks.
- Needs design choices from the user first (what kind, what it does, how it levels, which resource).
- **Done when** the design is in a doc, the companion shows in battle, and the year sim still paces to ~1 year.

### Progression path
Items 6–11 are the first batch of a progression pass modelled on the genre (the hero level, done, came
first): a level track beside stage and rank, a new system opening at most ranks, multipliers over small
increments, and dailies that add up (here, real tasks are the dailies). The later systems of the pass are under **Later**. Every item keeps the
ranks on the days in the year sim: new multipliers mean re-tuning the enemy curve, not a faster year.

### 6. Adventure (daily dungeons)
- An Adventure page opening around Sergeant, with dungeons gated by hero level (`Promotion.RECOMMENDED_LEVEL`
  shows what level a player has at each rank): Ingot Mine (Ingots) first,
  then a Scroll Archive (Scrolls) and a Boss Rush (Stars). Each has floors that get harder; the deepest
  floor cleared sets the payout.
- One free key per dungeon a day; the daily goal chest gives extra keys, so tasks stay the fast lane.
- Short timed runs in the battle view.
- **Done when** each dungeon is playable with a screenshot, keys and floors are saved and tested, and the
  year sim runs dungeons daily and still paces to ~1 year.

### 7. Rally and deepest-stage rewards
- Logging a Big task starts a **Rally**: an hour of double gold and EXP (in place of the genre's ad boosts;
  the EXP side multiplies the `exp_find` stat in `Stats.compute`).
  Another Big task extends it rather than stacking.
- Offline earnings come from the deepest stage cleared, not the current one, and a stage gold multiplier
  steps up every 10 stages, so pushing deeper pays even when you farm lower.
- **Done when** both are in with tests and the year sim still paces to ~1 year.

### 8. Stage road: waves, boss ramp and a breather
- **Wave sizes per stage**: from 1 enemy on the first stage up to 18 (first reached around the end of the
  first month), holding for a few stages then changing, and varying rather than only growing late on. Big
  waves come in packs that fit the battle pane. Area skills (Cleave, Ember Wave) pay off on big waves,
  single-target skills (Rend, Void Rend) on small ones.
- **Boss HP multiple that ramps**: about 6× early, rising through the mid game to something like 50–100× by
  late chapters, so late bosses test burst damage rather than staying power.
- **A breather in the curve**: a flatter stretch of enemy growth in the middle of the year, so progress there
  feels earned rather than gated. Place it with the year sim. The dry spells to fix are listed in
  [SKILLS_AND_PROMOTIONS](SKILLS_AND_PROMOTIONS.md#simulated-year).
- **Waves and spawn timing**: `Combat` already sends packs of 2–3 (`PACK`), timed at `SPAWN_GAP` (2.5 s)
  per enemy, which `seconds_per_kill` assumes; bigger waves should keep that budget so gold per hour holds.
- **Done when** the battle view spawns waves, tests cover wave size and boss multiples, and the year sim
  keeps the ranks on their days.

### 9. Stage rewards: per-wave gold, per-kill materials, gear drops
- Gold (and EXP, `Balance.kill_exp`) is a fixed budget per wave, split among its enemies, so clear speed is what matters.
- Materials (Ingots now; more as systems arrive) roll per kill, so bigger waves pay more of them.
- **Low-grade gear drops** from kills: a small chance, a fixed grade per stage that rises up to a ceiling
  (about Steel), weapons on most stages and accessories on every 5th. A trickle that never replaces Star
  summons, so tasks stay the fast lane.
- The treasure chest ending each run (`Combat._open_chest`) can hold the stage's materials too.
- The deepest-stage idle income and Stage Gold ladder are item 7.
- **Done when** rewards follow the split, drops land in the bag with a toast, tests cover both, and the year
  sim still paces.

### 10. Skill loadouts and the "what's holding you back" hint
- Two saved skill loadouts, Farming and Bosses. Boss fights and promotion trials switch to Bosses on their
  own.
- The Promotion page names what's holding you back, in this order: a trial waiting, then the loadout, then
  the upgrade furthest behind (gear, training, Techniques), then farming.
- **Done when** both are in with tests and a screenshot of the hint.

### 11. Orders (the class ladder)
The genre's first big goal: a second permanent ATK/HP multiplier on top of promotions.
- Opens at Templar (days 34–43), starting the mid game. An Orders banner paid with **Stars** (shared with
  gear summons, so the player chooses), with summon levels and pity like the other banners.
- About 12–15 Order ranks with original names. Merge 5 → 1 of the next rank, enhance with Ingots. The
  equipped Order multiplies ATK and HP; owned ones add a little, like gear.
- A crest for each Order on the Hero tab; maybe a tabard color on the knight.
- **Done when** the design is in SKILLS_AND_PROMOTIONS, banner, merge and enhance work with tests, and the
  re-tuned year sim shows the ranks on the same days and Orders climbing all year.

### 12. Smart Today list: the rest
- Time-of-day sorting ("Let the dogs out" first in the morning), learned from when tasks get checked.
- Export the journal to a file (today it's clipboard copy/restore).
- **Done when** both are in, with tests.

### 13. Home-screen widget
Check off tasks without opening the app. Needs native Android work in `native/android-notify`, so it ships
as a new APK (raise `base` in `build.json`).

### 14. Evening check-in
A short end-of-day reflection, once per day, from 5 PM until midnight. The 8 PM reminder is also called the
"evening check-in" today, so one of the two needs a new name (the user's choice).
- **Questions.** Five multiple-choice questions, one tap each. Mood today (e.g. great / good / okay / low /
  rough), plus four alike, for example: energy, sleep last night, stress, how productive the day felt.
  Then a short free-text note on what went well or badly.
- **Where.** A small floating scroll icon on the right side of the battle pane while the check-in is open
  (after 5 PM and not yet done today); tapping it opens the check-in. Draw the icon in `tools/art/`.
- **Rewards.** Some of each journal currency (start near one Medium task's worth, `Journal.BASE_REWARD` ×
  `TIER_MULT`, and tune with `/sim-year`), plus +10% gold and +10% EXP income for 2 hours (EXP through `exp_find` in `Stats.compute`). The boost shows
  while active (timer in the top bar or over the battle) and counts toward offline earnings only for the
  time it was running.
- **Journal.** Answers are saved per day with the journal (not the game save). Selecting a day in the
  journal shows the same scroll icon when that day has a check-in; tapping it shows the answers and note.
- Maybe: the 8 PM evening reminder mentions the check-in when it's still open.
- **Done when** the check-in can be done once a day after 5 PM, rewards and the boost apply (with tests for
  the time window, once-per-day rule and boost expiry), past answers open from the journal, the scroll icon
  and dialog are checked in screenshots, and DESIGN describes it.

## Later
- Progression pass, after items 6–11, roughly in the order they open:
  - **Land relics** (from Templar–Warden): each land's boss drops blueprints for that land's relic, a passive
    stat crafted and levelled without failure odds. Pairs with item 3.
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
- Project skills still worth writing: `/new-character` (the PixelLab pipeline, logging generations used)
  and `/playtest-notes` (notes from the phone
  into Bugs and Ideas).
- Fortune's Gold % adds to the amulet's, which runs into the thousands late in the year, so for Gold it fades
  to almost nothing; its EXP half keeps its value. Maybe a separate Gold multiplier, if players notice.
- Level points are a small power source late in the year (about +250% next to gear in the thousands); a
  later system could raise them once the early ranks are safe. A steeper early enemy curve won't make room
  for that, because each promotion's multiplier grows with it.
- `docs/audio/sfx-demo.ogg` has no generator and lacks the newer effects (level up and others); a small
  script in `tools/audio/` could rebuild it from every effect.
- A red dot on the top bar's menu and its Journal entry when a task from the journal hasn't been logged in a while.
- Artifact weapons: a "final" item per slot above the top tier, with further upgrades than the tiers below
  and its own levelling system (not copies and merges). Shown as a single gold-framed tile under the grade
  rows. Needs design choices first: how it's unlocked, what it levels with, and what it adds.
- More cheats as testing needs them (currencies, skip to a rank, max a skill).
- Combat Power shows only on the Hero tab's Growth page; a header above the Growth / Level / Promotion /
  Look tabs would keep it in view on all four.
- A drag that starts on a Today row's check box doesn't scroll the list (the box keeps its touch so it
  can uncheck). If it gets in the way, let the box pass touches on and find its tap in the row's handler.
- The slim Begin Trial button is 56 px tall (about 32 dp), under the 48 dp touch target; check on the phone
  whether it's easy enough to hit.
- A look of its own for each of the 4 tiers in a grade (today the tiers share their grade's weapon and icon).
- Live fights kill slower than `Combat.seconds_per_kill` estimates in the first two months (the year sim's
  `live:` lines: 8–17 kills a minute against an estimate of 15–24), so offline time and the sim's own
  farming pay more than playing does then. The estimate could count the stops for tough enemies. From
  about day 90 live runs go up to 12% faster than `Combat.seconds_per_run`, whose `run_break` is a rough
  guess at the chest and fade's time; measuring it from live runs would tighten both ends.
- With Challenge open at any time, the year sim's player beats early bosses as soon as its power allows and
  reaches stages whose regular enemies it can't yet clear well: the knight falls a few times in weeks 1–2
  (lowest HP 2%), which it didn't when each boss waited for a full run. Watch whether players hit this.
- Tapping Challenge while a run's chest is out waits for the knight to open it and the fade (about 3 s);
  if that feels slow, the chest could be skipped (or opened at once) when a fight is asked for.

- The boss button in the stage bar is 42 px tall (about 24 dp), well under the 48 dp touch target; check
  on the phone whether it's easy enough to hit.
- Traveling on the region map jumps to the new stage at once; it could use the runs' fade.

## Bugs

## Recently done
- Skills overhaul (stable build 134): skills reach any enemy on screen and cast when they pay off, each
  cast skill has a second effect, each grade has a third skill (passives, a support and an innate one),
  and every damage skill fits a budget per grade (`/skill-table`), with the enemy curve re-tuned so the
  year sim keeps its pace. Each skill has its own effect and sound, with a cast flash, screen shake and
  hit-stop on big hits, status markers on enemies and dot tick numbers. The Skills page shows slot cards
  with names and cooldowns and a pop-up with each skill's numbers, second effect and when it casts; a
  row of skill icons over the battle casts a skill on a tap.
- Errand tracker over the battle: the goal and its count shared one clipped label, so the count ("3/10")
  was cut off at the card's right edge. The count has its own label now, long goals wrap to two lines,
  and a test checks every step fits.
- Offline earnings on coming back to the game: the Welcome back screen used to show only after the phone
  had closed the game, since away time was only paid at a cold start. A game Android froze in the
  background now pays the gap between frames too (`Offline.gap`), once, and a second payout before tapping
  Collect adds to the open window. Screenshot option `away=N` fakes the freezes.
- Stage runs: each stage is played in runs of 10 enemies that end with a large treasure chest (2 kills'
  worth of Gold and EXP, `Balance.CHEST_KILLS`), then a fade to black and a fresh run at full HP, with
  skill cooldowns and buffs carried over. Challenge (and the Trial) cut the run short with a quick fade and
  the fight starts at once; boss fights have no chest and fade into the next stage or back into the same
  one. Offline earnings and the year sim count the chests and the time they take (`Combat.farm_rate`). Art
  in `tools/art/chest.py`; the `runend` screenshot option shows the end of a run.
- Three bugs: a build keeps the save keys and ids it doesn't know and writes them back, so an update rolling
  back to an older build no longer resets the hero level or pays errands twice (`PlayerState.unknown`, also
  the journal; `base` 2 makes phones install an APK that has it, since a rollback lands on the APK's own
  build, and the same APK rolls a pack back only after two failed starts in a row, not one); tapping the top bar's menu button while the menu is open closes it instead of flickering;
  enemies stand still between blows and lunge at the knight on each one, who rocks back, and strike
  0.5 s after reaching him instead of 1.3 s, so one that takes two blows gets a hit in. The year sim's new
  `live:` lines run real fights on each report day to check how hard regular enemies hit.
- Session tooling: `/capture` records play as a GIF with a sheet of its frames (`tools/dev/screenshots.sh
  capture`, `tools/dev/gif.py`); `/save-change` is a checklist for changes to the saves; ten skills from other
  projects are kept in `.claude/skills/` (game feel, phone UI layout, saves, GDScript, debugging, TDD,
  verification, retros), listed in WORKFLOW.
- Top bar in the genre's layout: the hero's portrait (their current look) with the level hanging under it,
  opening Hero › Level; a thin EXP bar with the percentage under the currencies; the Journal and Settings in
  a menu behind a button at the right. The level badge over the battle is gone.
- Hero level (item 5): EXP from kills, offline time, tasks (about 63% of a day's EXP) and the daily chest;
  a point per level for Might, Fortitude or Fortune with a free reset (Hero › Level); the level and an EXP bar
  on screen; EXP orbs flying to a "+EXP" line in the loot tally; a recommended level per rank on the
  Promotion page. **Squire's Errands** (renamed from Squire's Orders, since item 11 is Orders): 34 one-time
  goals up to Banneret, paying a Star and a Scroll each (trials more), shown at the right of the battle. The year sim
  earns EXP and claims errands, and the ranks keep their days.
- Quick fixes: a done task unchecks only from its check box (a stray tap or scroll can't undo it); "+ New
  task" is the one way to add a task (the type-it bar is gone); all six currencies sit on the top bar with
  icons and Combat Power moved to the Hero tab; both trial buttons use a slim accent style like Challenge;
  a "Reset to a fresh install" cheat (keeps the update channel, developer mode and the update pack).
- Battle flow: enemies walk in from the edge in packs of 2–3 (one every 2.5 s on average). The knight runs
  straight through those one blow kills and stops only for tougher ones; bosses and the Trial rival stride in
  while the knight charges to meet them, instead of standing still through their walk-in. Each swing winds up and
  its damage lands on the slash frame, and a started swing always plays out (this fixed the cut-short
  attack). Kills burst into red bits and drop a coin that flies to a "+gold" tally; damage numbers only show
  for blows that don't kill. Enemy gold went up to keep gold per hour, so the year sim keeps its pace.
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
  and the Journal and Settings as icon buttons in the top bar (since moved into its menu). Pages scroll when
  they don't fit.
- Hero growth rows with stat icons and a before → after preview of the real stat, and the stats as a
  two-column list.
- Gear and skill collection tiles (level corner, copy bar, names), red-dot alerts on tabs, sub-tabs and tiles,
  hold to repeat on upgrade buttons, an expand button that gives the menu the battle's space, and pixel
  icons for the symbols the body font lacked.
- Skill and gear details open in a pop-up when a tile is tapped, leaving the pages to the collection.
- A simpler Gear page: large tiles, four to a grade row, no names (they're in the pop-up).
- Developer mode in Settings with a Cheats menu (Unlock all gear, Unlock all regions and stages, Reset to a
  fresh install) for testing.
- Easter egg: two cats (a tortoiseshell Maine Coon and a tuxedo) turn up by the road now and then, with six
  little scenes, and a cheat to see one every stage.
- Lists scroll by dragging anywhere on them (before, only the gaps between buttons and tiles worked).
- Development workflow: a short CLAUDE.md, WORKFLOW.md, chat shortcuts, review and balance helpers,
  screenshot tooling in `tools/dev`.
- In-app updates with Stable/Test channels; game-pack updates without reinstalling, with rollback.
- Medieval menu kit, readable fonts, 8 lands with ambient particles and tinted enemies.
- Sound and music; daily reminders; streak outfits.
- Late gear grades with awakening; skill fusion; skills, Techniques and promotions with a 1-year pace.

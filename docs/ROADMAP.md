# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### Screen sizes: finish the Fold8 Ultra and check other phones
In: `ScreenFit` keeps art and text the same size on any screen (the Fold8 Ultra's cover lays out in
720 × 1680, the opened inner screen in about 1500 × 1670), the battle takes the top on any screen, and the menus add columns on a wide screen (`ReflowGrid`). The user chose "battle on top,
wider menus" for the opened Fold.
- **Confirm on the phone:** Settings › Cheats shows the screen size and density folded and opened. If the
  density isn't about 420, fix `ScreenFit.DEVICES`; check that unfolding mid-game re-lays out without a
  restart (it does in `unfold=`).
- **Left to tidy when opened:** the knight stands about two thirds across a wide battle (enemies must
  still enter at the edge; maybe let them fade in nearer instead), the
  Look tab's pickers and the Shop's results stretch, and banners shown before a resize keep their
  old place. Check the cover's camera hole against the top bar, and the crease against the battle.
- **Other phones:** add a few common sizes to `ScreenFit.DEVICES` (a 20:9 phone, a small one, a tablet)
  and check every tab on them.
- **Done when** the user has checked both Fold screens on the phone, the tidy-ups above are in, and every
  tab is checked on the added devices.

### Wearable gear: flicker, cape and distinct weapons
The knight holds the equipped weapon and wears the equipped armor, or any armor he owns, picked on the Look tab. Played
on the phone, these are left, in this order:
- **Flicker in Ashen, Eclipsed and Primordial.** PixelLab drew parts of these differently from frame to frame.
  `tools/art/knight_preview.py --strip` shows it: Ashen's shoulder plate changes size, its belt moves and one idle boot is
  brown; Eclipsed's plate changes shape, its teal lines jump and bits of his own coat show in runs 3 and 7;
  Primordial's shoulder changes shape and navy coat shows through its waist. Ways to fix it: redraw with more seeds
  and shorter, plainer descriptions; join the best frames of several tries (spares in
  `tools/art/pixellab/candidates/worn`); or in `armor.py` recolor leftover coat pixels and paste one frame's shoulder
  plate onto the others. Steel, Rusted and Iron came out steady and show what works.
- **The scarf is really a cape.** Rename the option "Cape" (keep the saved key `scarf`). "None" must take it
  off: today it only gives it the coat's color, so the cape pixels have to be left out and what is
  behind them drawn.
- **One rule for cape color.** The picked color works on six armors, but Moonsteel, Abyssal and Primordial force
  their own (`OWN_CAPE` and `DYED_CAPE` in `armor.py`). Make every armor follow the pick, perhaps with an "Armor's own"
  choice for those three; ask the user which.
- **Hair does nothing.** The Hair picker's four styles have no art since the hero moved to PixelLab. Draw them, or
  hide the picker until they are. `armor.py` always uses his own head, so a style could be a head drawn once
  over his 16 frames and shared by every armor.
- **Unlockable outfits.** The 8 earned outfits must show too, and need a rule for how they combine with armor, cape
  and hair. Suggestion: hoods, helms, masks and crowns replace the hair, mantles replace the cape, and the
  armor stays. Settle this with the user before drawing hair, since both go on the head.
- **The weapons look too alike.** Most are the same straight sword in other colors. Look at Slayer Legend's weapons
  first, for how it tells tiers apart (outline, size, glow, ornament), as inspiration and never to copy. Then
  give each grade its own outline that reads at the knight's size: for example a broken shortsword, a katana, a
  jagged glass blade, a huge greatsword, a hooked reaver. The names in `GearDB.NAMES` already suggest these. Show the user the
  shapes before the final art, and redraw icon and held version together. The held prompts ask for the "same
  length", which is part of why they match; drop that.
- **Done when** no armor flickers in a capture, the Look options all do what they say on every armor, outfits
  show, the nine weapons can be told apart by outline alone, and the user has checked it on the phone.

### Icon pass with PixelLab: what's left
The gear icons are done. Next, in order: the 18 skill icons (Skills pass 2;
a sample of Cleave and Ember Wave (`tools/art/pixellab/candidates/sample`) as small painted scenes in the grade frame looked good, but keep them
simple so the cooldown number reads), the 7 resource icons (the first Gold looked like bronze at 32 px: brighter,
with a simpler face), then the 23 menu and stat icons (try 24×24 at 2×, one plain object each, and keep any
old icon the new one doesn't beat). The check, X, red dot, menu bars and chevrons stay code-drawn.
- **Done when** each group is redrawn or kept on purpose, checked in screenshots.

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
- **Skill UI (ask the user what to change).** The Skills page (`SkillsPanel`: the slot row, the
  collection grid, the details pop-up) and the skill slots (`SkillBar`: icon size and place, the cooldown
  sweep, the ready glow, the buff bar, taps). Check each change in screenshots and captures (`skills=`, `cast=`, `tap=ID@N`).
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

### The Shop and crests: check on the phone
- **Check on the phone:** whether the section icons on the Shop's counter are clear without labels, and
  whether the expand button in a page's header is easy to hit.
- **Vesper's lines:** whether she reacts often enough when tapped (`Vesper.EVENT_SHARE`), whether any line sounds
  wrong for her, and whether a long save's first few greetings catch up on old news too eagerly.
- **Maybe:** seasonal outfits for [Vesper](VESPER.md#a-new-outfit): the drawing recipe works, and showing them by date isn't built.
- **Maybe:** daily deals between task currencies, and a sound of her own for Vesper. The Orders banner (item 11) becomes a fifth section.
- **Done when** the user has checked these on the phone.

### Leaner screen: what's left
- **Fewer red dots.** With a rich save nearly every tab has one, so none stands out; maybe only the bottom
  tabs, or only for things that can't wait.
- **The Techniques page** still wraps its effect text in three narrow columns; try rows as on Growth.
- **Done when** each change is checked in screenshots and the docs describe it.

### Tasks rework
Item 12 (smart Ledger list) covers sorting and export; this is about the list itself.
- **A fresh save starts empty.** No sample tasks: the Ledger page shows a short message inviting the player
  to add their first task, with the "+ New task" button beside it. Check the first-run flow, Squire's
  Errands' "Log your first task" step and the tests that expect the sample tasks.
- **A lighter edit control.** The quill button on each row (`LedgerPanel`, 68 px) is large and crowds the
  row. Options to try: a small pencil in the row's corner, a long press on the row, or a swipe that shows
  edit and delete. Keep editing as easy to find.
- Other rough edges in the task list as they come up while reworking it.
- **Done when** a fresh save shows the empty-list message, the new edit control is checked in screenshots,
  tests cover the empty start, and DESIGN describes the Ledger page.

### Tutorial: Squire's Errands becomes a fuller guide
- **A new name.** Squire's Errands works but isn't loved; pick a new one with the user (it can't be
  "Orders", which is item 11).
- **Better looks.** The battle card and the Self › Level card are plain text in a box. Give the tracker a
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
wraith. New characters can go ahead.
- **Hair styles and outfits show nothing yet**: see Wearable gear. `hero.py` still draws the old outfit layers, and
  `test_outfits.gd` still checks them.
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
- Opens at Templar (days 35–50), starting the mid game. An Orders banner paid with **Stars** (shared with
  gear summons, so the player chooses), with summon levels and pity like the other banners.
- About 12–15 Order ranks with original names. Merge 5 → 1 of the next rank, enhance with Ingots. The
  equipped Order multiplies ATK and HP; owned ones add a little, like gear.
- A crest for each Order on the Self tab; maybe a tabard color on the knight.
- **Done when** the design is in SKILLS_AND_PROMOTIONS, banner, merge and enhance work with tests, and the
  re-tuned year sim shows the ranks on the same days and Orders climbing all year.

### 12. Smart Ledger list: the rest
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
- A red dot on the top bar's menu and its Past pages entry when a task from the journal hasn't been logged in a while.
- Artifact weapons: a "final" item per slot above the top tier, with further upgrades than the tiers below
  and its own levelling system (not copies and merges). Shown as a single gold-framed tile under the grade
  rows. Needs design choices first: how it's unlocked, what it levels with, and what it adds.
- More cheats as testing needs them (currencies, skip to a rank, max a skill).
- Combat Power shows only on the Self tab's Growth page; a header above the Growth / Level / Promotion /
  Look tabs would keep it in view on all four.
- A drag that starts on a Ledger row's check box doesn't scroll the list (the box keeps its touch so it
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

- The boss button in the stage plate is 42 px tall (about 24 dp), well under the 48 dp touch target; check
  on the phone whether it's easy enough to hit.
- Traveling on the region map jumps to the new stage at once; it could use the runs' fade.

## Bugs
- Ashen, Eclipsed and Primordial armor flicker as the knight moves (Wearable gear).
- Look tab: the Hair picker changes nothing, Scarf "None" leaves the cape on, and three armors ignore the scarf
  color (Wearable gear).

## Recently done
- PixelLab gear: all 36 gear icons, a weapon per grade in the knight's hand and an armor per grade on him,
  with an "Armor shown" picker on the Look tab.
- [Vesper](VESPER.md) has her own document, and the art tools draw outfits for her as edits of one locked portrait, so
  her face stays the same.
- The Hero tab is now Self: looking after yourself is what makes the knight stronger. Its icon is a figure
  with a flame in its chest. The hero level keeps its name.
- The Today tab is now the Ledger, the book Vesper keeps talking about, with an open-book icon. The calendar
  of past days, once the Journal, is now Past pages (the data and code still say journal).
- Vesper has over 500 lines and reacts to the player: tasks (sometimes by name, never Health ones), streaks,
  ranks, lands, stubborn bosses, pulls, the hour, holidays and time away. Milestones are told once, and
  what she said lately is saved so it doesn't come back soon.
- The Shop and rank crests: the Summon tab is now the Shop, kept by Vesper, with one free pull a day, an odds
  table and results on her counter. Each of the 18 ranks has a crest, in the top bar and on the Promotion
  page. The top bar keeps Gold and Stars; the other currencies show where they're spent, and "Open chest" has
  a chest icon.
- A roomier interface: pages use space and faint rows instead of framed boxes, with wider margins,
  small page tabs, centered footer buttons and an expand button in the page's header. The home pane is a
  little under half the screen and an open tab slides to a little over it. AUTO moved to the battle's
  corner, the Skills page shows the live slots, and the
  stage and errand sit on small see-through plates. The home pane is only the skill slots, with
  their names; tasks live in the Ledger tab. The forged look is in the materials: a stone wall behind the
  pages, riveted iron bands, gold-trimmed page tabs and studded skill sockets. Pop-ups match: the same
  wall in a studded frame, the title in an iron band, and the game dimmed behind.
- Home pane and slimmer tab bar, after Slayer Legend's layout: with no tab open the bottom shows the six
  skill slots to tap, with an AUTO switch (off: skills cast only on a tap). Tapping the open tab again
  closes it; the game opens on the home pane.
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
  opening Self › Level; a thin EXP bar with the percentage under the currencies; the Journal and Settings in
  a menu behind a button at the right. The level badge over the battle is gone.
- Hero level (item 5): EXP from kills, offline time, tasks (about 63% of a day's EXP) and the daily chest;
  a point per level for Might, Fortitude or Fortune with a free reset (Self › Level); the level and an EXP bar
  on screen; EXP orbs flying to a "+EXP" line in the loot tally; a recommended level per rank on the
  Promotion page. **Squire's Errands** (renamed from Squire's Orders, since item 11 is Orders): 34 one-time
  goals up to Banneret, paying a Star and a Scroll each (trials more), shown at the right of the battle. The year sim
  earns EXP and claims errands, and the ranks keep their days.
- Quick fixes: a done task unchecks only from its check box (a stray tap or scroll can't undo it); "+ New
  task" is the one way to add a task (the type-it bar is gone); all six currencies sit on the top bar with
  icons and Combat Power moved to the Self tab; both trial buttons use a slim accent style like Challenge;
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

# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### Android's back button
Today it leaves the app from anywhere. It should go back one step: from any page (Ledger, Self, Gear, Skills, Camp) to the battle with no tab open.
- **One step at a time,** closing whatever is on top first: a pop-up or the top bar's menu; the talk with Alistair (its own Back, and from the first question the same as "Later", so no
  answer is lost); the Shop, to the camp; a page or the expanded menu, to the battle. Only from the battle does it leave the app, as now.
- **Pop-ups:** settings and cheats, a skill's or an item's details, the task editor, Past pages, Last Light's answers, Vesper's Favors, the region map. In the task editor
  it does the same as Cancel. The welcome back and confirm pop-ups close as if declined, and what they pay is still paid.
- **How:** turn off `quit_on_go_back` on the `SceneTree` in code rather than in `project.godot`, so an update pack can deliver it, and answer `NOTIFICATION_WM_GO_BACK_REQUEST` in one
  place. Check that a pop-up's own window doesn't take the button first, and that it still only hides the on-screen keyboard when that's open.
- **Done when** a test goes back from every page and pop-up, and the user has tried it on the phone, with the button and with the edge swipe.

### A new app icon
`icon.svg` is still the placeholder, a grey helmet of plain blocks.
- **Choose with the user:** ideas first (his helmet, his face, a sword by a campfire, a flame in a shield), then about six PixelLab drawings side by side
  ([trying seeds](ART_DIRECTION.md#trying-seeds)), shown at a home screen's real size. One bold thing in the game's own style, clear when tiny.
- **What Android needs:** a foreground and a background as separate layers, since phones cut the icon round or square, so keep it inside the middle two thirds; a one-color version for
  themed icons; and a plain one for older phones. Scale the pixels by whole numbers so they stay sharp. They're made by a script in `tools/art/` and set in `export_presets.cfg` and `project.godot`.
- **Along with it:** the start-up screen shows the icon too, and the reminder's small white one (`ic_stat_knight` in `native/`) should match.
- It needs a new APK, so raise the base (`tools/raise_base.gd`).
- **Done when** the user has picked it, and it looks right on the phone's home screen, in the app list, at start-up and in a reminder.

### Screen sizes: finish the Fold8 Ultra and check other phones
In: `ScreenFit` keeps art and text the same size on any screen (the Fold8 Ultra's cover lays out in
720 × 1680, the opened inner screen in about 1500 × 1670), the battle takes the top on any screen, and the menus add columns on a wide screen (`ReflowGrid`). The user chose "battle on top,
wider menus" for the opened Fold.
- **Confirm on the phone:** Settings › Cheats shows the screen size and density folded and opened. If the
  density isn't about 420, fix `ScreenFit.DEVICES`; check that unfolding mid-game re-lays out without a
  restart (it does in `unfold=`).
- **Left to tidy when opened:** the knight stands about two thirds across a wide battle (enemies must
  still enter at the edge; maybe let them fade in nearer instead), the
  Look tab's pickers stretch, and banners shown before a resize keep their
  old place. Check the cover's camera hole against the top bar, and the crease against the battle.
- **Other phones:** add a few common sizes to `ScreenFit.DEVICES` (a 20:9 phone, a small one, a tablet)
  and check every tab on them.
- **Done when** the user has checked both Fold screens on the phone, the tidy-ups above are in, and every
  tab is checked on the added devices.

### The knight's new look: check on the phone
The weapons, thrust and particles are settled ([Weapons](WEAPONS.md)). Left to judge by eye on the phone:
- Does any armor, cape or outfit still flicker or leave a stray pixel?
- Are the new skill, resource, stat, bottom tab and top bar menu icons clear at their size?
- **Done when** the user has checked these, and fixes are in.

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
- **PixelLab effects.** The icons are done. Redraw the effect sheets (now `tools/art/skill_fx.py`) with PixelLab:
  animations of single images in `images.json`, which `pixellab.py` can already make, turned into the same square
  frames so `BattleView` still reads them. Compare one effect side by side with the current one before doing all 18, and
  let the user pick.
- Also left from the first pass: a looping aura per buff instead of the one shared loop tinted by grade,
  a look for Frenzy's cleave-through hit and for a stunned enemy, a setting to turn the screen shake
  down, and a listen to the skill sounds on the phone against the music.
- **Done when** each skill's reach and role are settled with the user and in with tests, the budget and
  the year sim hold, the reworked skill UI is checked in screenshots and captures, and the icons and
  effects the user picked are made by PixelLab from scripts in `tools/art`.

### The Shop and crests: check on the phone
- **Check on the phone:** the full-screen Shop on both Fold screens, whether its fade from the camp feels right, and whether the expand button
  in the other pages' headers is easy to hit.
- **Vesper's lines:** whether she reacts often enough when tapped (`Vesper.EVENT_SHARE`), whether any line sounds
  wrong for her, and whether a long save's first few greetings catch up on old news too eagerly.
- **Maybe:** seasonal outfits for [Vesper](VESPER.md#a-new-outfit): the drawing recipe works, and showing them by date isn't built.
- **Maybe:** daily deals between task currencies, and a sound of her own for Vesper. The Orders banner (item 11) becomes a fifth section: it needs about 190 px, which
  a 16:9 phone doesn't have.
- **Done when** the user has checked these on the phone.

### Leaner screen: what's left
- **Fewer red dots.** With a rich save nearly every tab has one, so none stands out; maybe only the bottom
  tabs, or only for things that can't wait.
- **The Techniques page** still wraps its effect text in three narrow columns; try rows as on Growth.
- **Done when** each change is checked in screenshots and the docs describe it.

### Floating icons over the battle
The user wants the controls over the battle to be plain icons that float there, without the plates and borders they have now.
- **Buffs as small floating icons,** probably near the top right of the battle, under the stage bar. The first is Last Light's rest, with the time it has left; it takes
  the place of the scroll above the lantern (`FiresideButton`). A tap still opens the evening's answers. Make it a row that further buffs can join.
- **Vesper's lantern** (`FavorButton`) moves somewhere else and loses its border.
- **AUTO** (`AutoButton`) loses its border. On and off must still be easy to tell apart.
- **To choose with the user, from pictures:** where the lantern goes, and whether short skill buffs (Battle Cry, Frenzy: `Combat.buffs`) get icons too or only lasting ones.
- Without a plate, the icons need an ink outline to read over every land, and the same room for a thumb. Vesper's light (`Lamplight`) shines on a plate's trim, so a
  claimable favor and the tutorial's hint need another way to light the lantern.
- Keep clear of the stage bar, the loot tally, banners, a boss's HP bar, Alistair flying along, and Vesper's bubble.
- **Done when** it's checked on both Fold screens and a short phone, by day and night, and [Menus](MENUS.md) describes it in place of the see-through plates.

### Tasks rework
- **A lighter edit control.** The quill button on each row (`LedgerPanel`, 68 px) is large and crowds the
  row. Options to try: a small pencil in the row's corner, a long press on the row, or a swipe that shows
  edit and delete. Keep editing as easy to find.
- Other rough edges in the task list as they come up while reworking it.
- **Done when** the new edit control is checked in screenshots and DESIGN describes it.

### Vesper's Favors: check on the phone
The tutorial is in ([how it works](DESIGN.md#the-tutorial)). Left to judge while playing:
- Whether her lantern at the bottom right is easy to hit and out of the way (above AUTO on the home pane, in the corner under a menu).
- Whether her bubble is up too long, and whether 20 seconds of her light is right for the later favors, and easy to notice.
- Any line that sounds wrong for her, now that each favor has a story and thanks in the menu.
- **Maybe:** a favor for visiting Past pages (today she only mentions it), and her light on Enhance inside the gear pop-up: it stops at
  the item's tile. New favors go at the end of the chain, so these would come late.
- Later chains for systems opening after Banneret (Orders, Adventure, relics) reuse the same goal kinds.
- **Done when** the user has played through the first favors on the phone, and fixes are in.

### Smart Ledger and Last Light: check on the phone
Both are in ([time of day](DESIGN.md#4-learning-which-tasks-to-suggest), [Last Light](DESIGN.md#last-light)). Left to judge while playing:
- **Files:** Past pages › Back up › Save to a file, then Restore from it. It uses Android's file picker, which can't be tried on a computer.
- After about a week of checks: whether the Ledger's order feels right, and whether 90 minutes counts as "now" (`Journal.DUE_WINDOW`).
- Whether Last Light's pay feels worth it. It's small so the ranks keep their days: twice as much brought them about a tenth sooner in the year sim.
- **Maybe:** a look back over the answers (mood by week, what goes with a good day), and an evening reminder for Last Light alone once the chest is earned.
- **Done when** the user has checked these, and fixes are in.

### 1. Character art: finish the move to PixelLab
The hero, ghoul and wraith now come from PixelLab ([How the art is made](ART_DIRECTION.md#how-the-art-is-made)).
It beat rendering free 3D models (KayKit, through Blender), which looked like small 3D and had no ghoul or
wraith. New characters can go ahead.
- Hit and death animations aren't drawn (the hero flashes instead), and the enemies have no attack
  animation: a blow is a lunge drawn in code (`BattleView._enemy_lunge`) until each enemy gets one.
- **Done when** the hero and both enemies have a hit and a death animation, and the enemies an attack.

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

### 13. Home-screen widget
Check off tasks without opening the app. Needs native Android work in `native/android-notify`, so it ships
as a new APK (run `tools/raise_base.gd`).

### Cats less often
Both cats are Easter eggs, but turn up far too often to feel like one, by the road and at the camp.
- **By the road** (`CatCameo`): a 1 in 10 chance at each new stage (`CHANCE`) and again every 75 seconds spent on one (`FARM_ROLL`), so a knight who stays put meets
  one about every 12 minutes.
- **At the camp** (`CAT_CHANCE` in `CampScene`): on 4 visits in 10, rolled anew each time the camp opens, so going in and out brings one soon.
- Decide how rare each should be. A least time between two cats, shared by the road and the camp, would hold however fast stages go by or the camp is opened.
- The developer cheat still brings one every time. Alistair's lines about a cat need one at the camp, so they'll be heard less too.
- **Done when** meeting a cat feels like luck on the phone, and [Design](DESIGN.md) and [The camp](CAMP.md) say how often.

### 14. The camp: Last Light as a place of its own
The check-in is a talk at [the camp](CAMP.md), which is to become the player's own.

**a. The scene** is in and its look is settled. Check on the phone:
- Whether Vesper passes behind her counter too often or too seldom (`VESPER_AGAIN` in `CampScene`).
- The camp's music and fire on real speakers, and how loud they are beside the battle's.

**b. The one who asks** is in: [Alistair](ALISTAIR.md), an owl, holds Last Light as a talk. Check on the phone:
- Whether its lines read well over a week or two, and which don't sound like it. Do the replies suit the answers given?
- Whether the panel leaves enough of the camp in sight. On a short phone it covers the knight and the fire.
- The pace: six questions with a tap between each. If it drags, a reply could go on by itself.
- Whether the owl over the battle is easy to tap and nice to have there, or in the way.
- The hoot and the wings on real speakers.
- Whether the note stays clear of the on-screen keyboard.

**c. Making it yours.** Cosmetics for the camp (tent, fire, banner, seat, lights, things lying about), unlocked and picked like the knight's outfits.
- Only for looks at first. Upgrades that help the knight may come later, so leave room for them.
- Unlocked by the total of evenings checked in, and a few by reaching new lands; never by streaks, so a missed night costs nothing.
- What's owned and picked is new save data (`/save-change`).

- **Done when** the check-in happens in the camp with its new character, the camp follows the current land and has its cats, cosmetics can be unlocked
  and placed, all of it is checked in screenshots and captures on both Fold screens, and the docs describe it.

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
- Project skills still worth writing: `/new-character` (enemies and bosses through PixelLab, logging generations used)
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
- A look of its own for each star of a grade for armor, rings and amulets too, as weapons have. Armor is the big job: 27 more
  edits of his 16 poses ([recipe](KNIGHT.md#a-new-armor-or-a-new-look-for-one)), each checked for flicker.
- More outfits: seasonal ones and new milestones ([recipe](KNIGHT.md#a-new-outfit)).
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
All rare, found in review:
- **A rollback cut short** between throwing the bad pack away and putting `prev.pck` back runs the APK's version instead. Finish the
  move in `Boot._mount` when only `prev.pck` is there, and limit its loop to two passes. Both need a new base, so do them with the next one.
- **A partly damaged save** takes the default for the damaged value, though the backup may hold the real one. Fill it from the backup.
- **A restored backup can pay again:** one from earlier today lacks what was paid since, so its tasks, chest and Last Light pay a second time. On
  restore, carry over today's and yesterday's `paid`, `chests` and `firesides`.
- **Before adding a task tier or category:** after a rollback `Journal.from_dict` lowers a tier it doesn't know, and `reward_for` and the
  Ledger fail on an unknown category. Keep both the way `over_limit` does.
- **Last Light put off after midnight is lost:** begun before midnight and left with "Later" or by another tab after it, the answers so far can't be reached again, since
  the next evening is a new day's. Finishing it after midnight works. Let the camp go on with yesterday's until morning.

## Recently done
In short, newest first. How each works is in the other docs, and the whole story in git.
- **The camp's finishing touches:** a new board over the shop's door, a counter with a skull and a lantern inside it, Vesper passing by, and the knight's own weapon stuck in the ground behind him.
- **Alistair:** an owl who flies down to the camp each evening and asks the Last Light questions as a talk, with some 450 lines; it flies along in battle until then.
- **The camp:** a clearing by Vesper's shop in place of the Shop tab, with the knight by the fire, the land on the horizon, the hour's light, snow and holidays.
  The Shop is a full screen of its own, entered by its door.
- **Last Light:** six one-tap questions and a note each evening, with a little pay and two hours' rest; read again in Past pages.
- **A smarter Ledger:** learns when each task is usually done and puts what's due now first; the journal can be saved to a file.
- **Vesper's Favors:** the tutorial, once Squire's Errands: Vesper asks for each goal and tells a story about it in a menu behind her lantern, her light shows what to tap, rewards fly.
- **An empty Ledger to start:** a new game has no sample tasks; the page invites the player to add their first. Adding a task no longer checks it off.
- **The Shop in rows:** all four banners at once on a phone, icons that follow the best gear unlocked, Stars only in the top bar.
- **Art docs and tools:** the knight, weapons and menus have documents of their own with recipes for adding more; tools to try seeds, see every
  weapon at once and check that the art matches its scripts.
- **Weapons:** 36, a different kind for each star of a grade, held in his gloves; a thrust for the pointed ones; particles on the four star ones.
- **The knight in layers:** steady armors, a cape option, hair styles and the eight earned outfits, all combining. Any armor owned can be worn for looks.
- **PixelLab icons** for gear, skills, resources, stats, the bottom tabs and the top bar menu.
- **Vesper:** her own document, over 500 lines that react to the player, outfits drawn from one locked portrait.
- **New names:** the Hero tab is Self, Today is the Ledger, the Journal is Past pages (code still says hero and journal).
- **The Shop and rank crests:** Vesper's counter, one free pull a day, an odds table, 18 crests.
- **A roomier interface:** home pane with six skill slots, AUTO switch, slim tab bar, stone and iron pages, dimmed pop-ups.
- **Skills overhaul:** 18 skills with reach, second effects, a damage budget per grade, their own effects and sounds.
- **Stage runs:** 10 enemies, a treasure chest and a fade; Challenge any time; region map with free travel.
- **Offline earnings** also after Android froze the game in the background.
- **Saves survive a rollback:** unknown keys and ids are kept and written back; two failed starts roll a pack back.
- **Updates that can't break the game:** checked downloads swapped in at the next start, and a broken one goes back to the last good pack.
- **Saves survive damage:** whole-file writes, a backup from each good start, and one bad value costs only itself.
- **Hero level** and a chain of small goals; the portrait and EXP bar in the top bar.
- **Battle flow:** packs walk in, weak enemies are cut down on the run, damage lands on the slash frame.
- **Characters by PixelLab,** chosen over rendering 3D models in Blender after a side-by-side test.
- **Readability pass,** collection tiles, red dots, hold to repeat, pop-up details, drag to scroll anywhere.
- **Developer mode** with cheats; two cats by the road; in-app updates with two channels; sound and music; reminders.

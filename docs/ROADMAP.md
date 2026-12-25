# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### Android's back button: check on the phone
In: it goes back [one step at a time](MENUS.md#the-back-button) and leaves the app only from the battle.
- **Check on the phone,** with the button and with the edge swipe: every page and pop-up closes one at a time, and with the on-screen
  keyboard up (the task editor, Last Light's note) the first press only hides the keyboard.
- **Done when** the user has tried it on the phone.

### The app icon: check on the phone
In: [Vesper's lantern](ART_DIRECTION.md#the-app-icon) on a night sky's glow, picked by the user. It comes with a new APK.
- **Check on the phone:** the home screen and the app list, tinted (themed icons on), the start-up screen, where the lantern shouldn't jump or change size and the
  background should be dark from the first moment (Android's own part of it comes before the game's and may not take the glow for its background), and
  the small white one in a reminder. If the dark iron is lost on a dark wallpaper, brighten the glow (`GLOW`).
- **Done when** it looks right in all of them.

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

### Skills and combat rework
Fights should build toward a burst, bosses should fight back, and every skill should have a reach and a motion of its own, all
within [the slow build-up](DESIGN.md#1-the-vision-in-one-paragraph). **Ask the user before working on any skill:** offer a few options for what it does, its reach, when it
casts and its second effect, a grade at a time, and build it once they've picked. New skills are wanted too, offered the same way.

Settled: no mana (cooldowns and stacks set the rhythm); second phases for Trial monsters only; AUTO bursts decently and a well-timed tap does better.

1. **Every grade is in.** Rusted, Steel, Moonsteel and Ashen look good to the user. **Still open, to check on the phone:**
   - Iron: Whirlwind's spin, Second Wind's slow half, Vigil's ring, and Shoulder Bash: does AUTO visibly stop blows, and is the spin plain enough for Iron?
   - Ashen: Ember Wave's roll, whether Cinderbrand's glow shows well on every weapon, Heartfire's thrust and burst, and whether AUTO's timing of Bloodrite and Heartfire feels right.
   - Abyssal: Void Rend's cut and slam, whether the tear hides too much of the enemy, Black Sun's dark background and how the pack bunches up, whether Abyssal Pact's price feels
     fair with and without Bloodrite, and whether Void Heart's beat on big hits is quiet enough.
2. **Shadow, maybe a later skill** (the user likes it): a passive. His own shadow stands behind him and repeats each big hit about a second later for part of its damage. Settle its numbers,
   its name, its grade and its look with the user before building it.
3. **AUTO saves for a burst** as in [Skills](SKILLS_AND_PROMOTIONS.md#1-skills). Look at it again after the new [level flow](#level-flow-ten-waves-to-a-stage): Black Sun is worth more in bigger packs.
4. **Boss fights:** health in layers and a timer bar, a wind-up to see before a special attack, bosses that knock the knight back, and a second phase for
   Trial monsters. Set boss HP together with item 8's ramp.
   - **A health bar for each Trial monster**, its frame styled after the monster, in place of the plain gold bar all of them share (`BattleView._draw_overlay`).
     It has to hold the layers and the timer above.
   - **A name of its own for each Trial monster**, shown as part of its health bar. Today they go by what they are, such as Griffon or Ash Dragon (`Promotion.MONSTERS`).
     Offer the user names to pick from.
   - **A short entrance for each Trial monster:** the fight stops for a moment while the camera moves to it and zooms in or out to suit its size, and it plays
     an entrance animation of its own. Today they only walk, stomp, loom, swoop or rise in (`BattleView.ENTRANCES`) while the fight goes on. The Trial's timer waits for it.
5. **Skill screens:** what a held skill is waiting for, clearer callouts, and item 10's loadouts. Ask the user what else to change on the Skills page and the slots.
6. **PixelLab effects.** The icons are done. Redraw the effect sheets (now `tools/art/skill_fx.py`) with PixelLab:
   animations of single images in `images.json`, which `pixellab.py` can already make, turned into the same square
   frames so `BattleView` still reads them. Compare one effect side by side with the current one before doing them all, and
   let the user pick.
- **Balance at the end of each grade:** `/skill-table`, `/sim-year`. With Rusted alone Champion came about 12 days late; with Iron in, seeds 1 to 3
  were back to day 83 to 92, about where it was. With Steel, ten seeds average day 99 against 91 before it, each about 10 days either way; with Moonsteel still 99, with Ashen 102.
  With Abyssal in, ten seeds
  over 365 days leave Champion where it was (day 99), but Lord Commander comes on day 199 against 177 and Ashen Knight on day 291 against 264. That's Black Sun: Trials are one on one, where it's
  worth less than a strike (`"boss": 3` in its hunger), and one more skill in the grade means fewer copies of each. The other two keep the old pace.
  Compare ten seeds, not three, and re-tune once the new level flow is in.
- Also left from the first pass: a looping aura per buff instead of the one shared loop tinted by grade,
  a look for a stunned enemy, a setting to turn the screen shake
  down, and a listen to the skill sounds on the phone against the music (Whirlwind, Shoulder Bash, Rend, Battle Tempo, Moonlit Flurry, Frenzy, Full Moon, Ember Wave, Cinderbrand, Heartfire, Void Rend, Black Sun and Void Heart are new).
- **Done when** every skill is settled with the user and in with tests, bosses fight as above, and the year sim holds.

### Level flow: ten waves to a stage
Farming should flow more as it does in Slayer Legend (inspiration, not a copy): he runs, cuts through a line of monsters and runs on. The plan is agreed with the user;
only the new skills' details are still to be settled with them.
- **Today** a stage is played in runs of 10 enemies, one every 2.5 s on average (`Combat.SPAWN_GAP`) in packs of 2 or 3, no more than 3 on the road (`MAX_ALIVE`), walking at him
  (`ENEMY_WALK`). In the year sim he needs 3 to 8 swings an enemy in the first weeks, 2 to 6 on day 30 and one or less from about day 60 to 90, so from then on he mostly waits.
- **A lap is 10 waves, then the chest,** then a shorter fade than now. Challenge still works any time, and auto-boss comes after a full lap's chest.
- **A progress bar** under the stage's name (`StageBar`): ten notches with a chest at the end, one notch filling for each wave cleared.
- **Monsters stand and wait,** breathing a little (they have a standing frame but no idle animation). Bosses and Trial monsters still stride in: that's their entrance.
- **A wave is a line** he runs into and cuts through, all of it on the road at once, with a short empty stretch before the next. The limit of 3 goes. It has to read well on the phone.
- **Wave size belongs to the stage,** the same for all ten waves:

  | Stages (counted from 1) | About when | Monsters a wave |
  |---|---|---|
  | 1–10 | the first minutes | 1, growing to 3 |
  | 11–30 | day 1 | 3–4 |
  | 31–60 | week 1 | 5 |
  | 61–100 | month 1 | 6, growing to 8 |
  | 101–120 | month 2 | 10 |
  | 121–150 | month 3 | 12–16 |
  | 151 on | after that | the first 18, then anywhere from 6 to 18, holding for a few stages at a time |

- **Health, blows, gold and EXP are set per wave** and shared among its monsters, so on the same stage a small wave has tougher monsters that hit harder and a big one is a crowd to cut
  through (one in a wave of 4 has 4.5 times the health of one in a wave of 18). The wave's total still grows with the stage. Bosses and Trials don't change with wave size.
- **He runs at one speed all year,** about 0.5 screens a second (120 art px on a 240 px wide road; today he runs at 60 while they walk at him at 40). His stage, rank and gear never change it. The rest comes from skills:
  - **Lunge** (Rusted): the early charge. It comes back sooner and hits softer, and also carries him over the empty stretch between waves.
  - **A new Steel skill:** the farming charge, a short dash through everything within about 3 steps on a cooldown of a few seconds. Lunge can't fill this for long: it hits one enemy, and a
    Rusted skill is outgrown in about a month.
  - **Frenzy** (Moonsteel) also makes him run about 50% faster while it lasts.
  - **A new Ashen skill:** a long charge through the whole line that hits everything on the way.
  - **Settle with the user** the two new skills' names, looks, numbers and second effects, and what happens when a monster survives a charge (suggested: he stops at the first one still standing).
    AUTO needs a rule for charging along an empty road.
- **Laps to aim for:** about 2 minutes early and 1½ late, with late kills coming 2 to 3 times as fast as today or more.
- **Income must not run away:** `Combat.seconds_per_kill`, `run_break`, `seconds_per_run` and `farm_rate`, which offline earnings and the year sim use, have to follow waves and laps, and the
  gold and EXP of a wave are set so the ranks stay on their days. The chest stays worth about a fifth of its lap.
- **The save:** `PlayerState.kills` counts 0 to 10 toward auto-boss today and can count waves instead (`/save-change`).
- **Area skills gain a lot** from long lines (`SkillDB.AOE_SHARE`, Black Sun's hunger), so the skills' final re-tune comes right after.
- **What Slayer Legend does,** measured from clips: ten waves fill the bar, a chest ends the lap, monsters never move, a wave of 10 takes about 8.7 s with skills off. He runs 1.07 screens a second on any
  stage, about 1.8 with its speed buff (10 s of every 20), 2.5 to 3 in its short charge (every 0.5 s) and 3.7 in its long one (every 5 s). He stands still 53% of the time without skills and 20% with them.
  Its monsters' health doesn't depend on wave size; ours does on purpose.
- **Done when** the user likes the flow on the phone early, in the middle and late, tests cover wave sizes, shares and laps, the estimates match live fights, and the year sim keeps the ranks on their days.

### The Shop and crests: check on the phone
- **Check on the phone:** the full-screen Shop on both Fold screens, whether its fade from the camp feels right, and whether the expand button
  in the other pages' headers is easy to hit.
- **Vesper's lines:** whether she reacts often enough when tapped (`Vesper.EVENT_SHARE`), whether any line sounds
  wrong for her, and whether a long save's first few greetings catch up on old news too eagerly.
- **Holiday outfits** for [Vesper](VESPER.md#her-outfits) and [Alistair](ALISTAIR.md#its-outfits) are in, seven each. Look through them with Settings › Cheats › Outfits: which don't suit them,
  whether the days are right, and whether their lines about them sound like them.
- **Maybe:** daily deals between task currencies, and a sound of her own for Vesper. The Orders banner (item 11) becomes a fifth section: it needs about 190 px, which
  a 16:9 phone doesn't have.
- **Done when** the user has checked these on the phone.

### Ingots and Scrolls back in the top bar
The user wants both counters back beside Gold and Stars (`TopBar.COUNTERS`), rather than only on the pages that spend them.
- Four counters must fit a 720 px wide top bar with late-game amounts (screenshot option `wealthy`), beside the portrait, crest and menu button.
- A currency shows in one place at a time ([Menus](MENUS.md#pages)), so take the Ingots off Gear, and the Scrolls off the Shop's skill section and Techniques.
- Hearts and Crystals stay beside training.
- **Done when** it's checked in screenshots on a phone and both Fold screens, `test_the_pages_show_what_they_spend` follows, and Menus and Design say where each shows.

### Earnings from time away: an icon to tap
The user wants to collect the Gold and EXP earned while the game was closed by tapping an icon, in place of the Welcome back pop-up that opens on its own (`Main._show_offline_reward`).
- **The icon** shows only while something waits to be collected. A tap pays the Gold and EXP and tells how much of each it was. Ask the user first where it goes and what it
  looks like (it belongs with the [floating icons](MENUS.md#pages) over the battle), and how the amounts show: a small panel, or numbers flying to the counters.
- **Nothing is paid before the tap.** Today `Offline.collect` pays at once and the pop-up only reports it. Uncollected earnings have to be kept in the save (`/save-change`), so
  that closing the game or updating it loses nothing, and level-ups come with the tap.
- **Another absence before the tap** adds to what waits. Settle with the user whether the cap (8 to 12 hours) then counts for everything waiting or for each absence.
- Coming back to a game the phone froze in the background (`Game._catch_up`) works the same way. Check what waits on the pop-up today: the camp screen, and the back button's test.
- **Done when** no pop-up opens by itself, tests cover saving, adding up and collecting once, the icon is checked in screenshots on a phone and both Fold screens, and
  Design, Menus and Gear & customization describe it.

### Leaner screen: what's left
- **Fewer red dots.** With a rich save nearly every tab has one, so none stands out; maybe only the bottom
  tabs, or only for things that can't wait.
- **The Techniques page** still wraps its effect text in three narrow columns; try rows as on Growth.
- **Done when** each change is checked in screenshots and the docs describe it.

### Floating icons over the battle: check on the phone
In: [plain icons without plates](MENUS.md#pages), with Vesper's lantern at the bottom left (the user's pick, for now) and lasting buffs in a row at the top right.
- **Check on the phone:** whether the lantern is easy to hit and in nobody's way, whether AUTO on and off tell apart at a glance and it stays in the corner with a menu open, and whether a claimable
  favor's glow is noticed. Short skill buffs (Battle Cry, Frenzy) have no icons, as they'd flicker in and out.
- **Done when** the user has tried it on the phone.

### Tasks rework
- **A lighter edit control.** The quill button on each row (`LedgerPanel`, 68 px) is large and crowds the
  row. Options to try: a small pencil in the row's corner, a long press on the row, or a swipe that shows
  edit and delete. Keep editing as easy to find.
- Other rough edges in the task list as they come up while reworking it.
- **Done when** the new edit control is checked in screenshots and DESIGN describes it.

### Vesper's Favors: check on the phone
The tutorial is in ([how it works](DESIGN.md#the-tutorial)). Left to judge while playing:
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
The hero and every enemy now come from PixelLab ([How the art is made](ART_DIRECTION.md#how-the-art-is-made)).
It beat rendering free 3D models (KayKit, through Blender), which looked like small 3D and had no ghoul or
wraith. New characters can go ahead.
- Hit and death animations aren't drawn (the hero flashes instead).
- **Done when** the hero has a hit and a death animation.

### 2. Lands, enemies and bosses: check on the phone
In: fourteen lands, each with two regular enemies and a boss of its own ([Enemies](ART_DIRECTION.md#enemies), [Biomes](ART_DIRECTION.md#biomes)).
Settings › Cheats opens every stage, so any land can be visited.
- **Size:** are the enemies right beside the knight? The wraith is the smallest, and kept its old look.
- **Crowding:** does a pack of three read well? Ice wolves and ink horrors overlap the most (`Combat.SPACING`).
- **Specials:** do bosses' special attacks feel heavier than their other blows (`Combat.SPECIAL_MULT`, `BattleView.SPECIAL_SHAKE`)?
- **Pace:** do the lands change often enough? The Plague Quarter, the Bone Wastes and the Sunken Library have one chapter each.
- **Done when** the user has checked these, and fixes are in.

### 3. A monster for each promotion trial: check on the phone
In: all [seventeen](ART_DIRECTION.md#trial-monsters), in place of the recolored knight. Settings › Cheats fights any of them at any rank.
- **Check:** the sizes, whether the shaking road under the heavy ones is too much (`BattleView.ENTRANCES`), and whether their specials read as one.
- **Maybe:** land bosses have the same feet drawn from above, but only 2 to 5 rows of it. If one seems to float, give it a `depth` too.
- **Done when** the user is happy with them.

### Rename the main character, and maybe the game
The user doesn't want him called "hero" or "knight" any more, and moving away from the knight theme may call for a new name for the game too.
- **Choose with the user first:** what he's called, whether the game gets a new name, and how far the theme moves: several ranks are knightly
  (Squire, Knight, Knight-Errant, Templar, Paladin, Ashen Knight...).
- **The level loses "hero" either way:** "Hero Level" on Self › Level (`level_panel.gd`), and the same words on the Promotion page, the portrait's tooltip and Vesper's
  Favors (`vesper_favors.gd`).
- **Then every line the player reads:** Vesper's and Alistair's lines and tales, reminders, the Ledger, the ranks (`Promotion.RANKS`; crest files are named after them), README and docs.
- **A new game name** also goes in `project.godot`, `export_presets.cfg`, Settings, reminders and the README, and needs a new base. **Keep** the package
  `com.knightlytasks.app` and the ids that saves store: a new package would install as a second app, without the save.
- Names in the code (`hero_level`, `HeroSprite`) can stay: the player never sees them.
- **Done when** no screen, line or reminder says "hero", or "knight" for him, and the user has settled the game's name.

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

### 8. Stage road: boss ramp and a breather
The waves themselves are in [Level flow](#level-flow-ten-waves-to-a-stage).
- **Boss HP multiple that ramps**: about 6× early, rising through the mid game to something like 50–100× by
  late chapters, so late bosses test burst damage rather than staying power.
- **A breather in the curve**: a flatter stretch of enemy growth in the middle of the year, so progress there
  feels earned rather than gated. Place it with the year sim. The dry spells to fix are listed in
  [SKILLS_AND_PROMOTIONS](SKILLS_AND_PROMOTIONS.md#simulated-year).
- **Done when** tests cover the boss multiples and the year sim keeps the ranks on their days.

### 9. Stage rewards: per-kill materials, gear drops
Gold and EXP per wave are in [Level flow](#level-flow-ten-waves-to-a-stage).
- Materials (Ingots now; more as systems arrive) roll per kill, so bigger waves pay more of them.
- **Low-grade gear drops** from kills: a small chance, a fixed grade per stage that rises up to a ceiling
  (about Steel), weapons on most stages and accessories on every 5th. A trickle that never replaces Star
  summons, so tasks stay the fast lane.
- The treasure chest ending each run (`Combat._open_chest`) can hold the stage's materials too.
- The deepest-stage idle income and Stage Gold ladder are item 7.
- **Done when** materials roll per kill, drops land in the bag with a toast, tests cover both, and the year
  sim still paces.

### 10. Skill loadouts and the "what's holding you back" hint
- Two saved skill loadouts, Farming (where the charges and Frenzy earn their slots) and Bosses. Boss fights and promotion trials switch to Bosses on their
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
- **To change: Alistair flies down only once a night,** the first time the player comes to the camp after Last Light opens at 5 PM. Flying in on every
  visit feels odd. On later visits that night it's already on its perch, also after the game was closed and opened again, so the night it last flew in has to be saved.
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
- More animation: hero hit and death frames.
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
- Vesper and Alistair could also have outfits that are earned or picked rather than dated; what's owned and picked would be new save data.
- More outfits for the knight: seasonal ones and new milestones ([recipe](KNIGHT.md#a-new-outfit)).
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
- The Promotion page's estimate of a Trial (`promotion_panel.gd`) uses average damage, crits included. With a late ring and little Crit, one rare crit is worth
  hundreds of blows, so it can promise a win that luck then denies. Judge by damage without crits, or show a range.
Rare, found in review:
- **A rollback cut short** between throwing the bad pack away and putting `prev.pck` back runs the APK's version instead. Finish the
  move in `Boot._mount` when only `prev.pck` is there, and limit its loop to two passes. Both need a new base, so do them with the next one.

## Recently done
In short, newest first. How each works is in the other docs, and the whole story in git.
- **Holiday outfits:** Vesper and Alistair dress for seven holidays by the date, with lines about what they have on.
- **Fourteen lands with their own enemies:** six new lands, 28 enemies and 14 bosses that walk, attack and die, a special attack for each boss, and a road that
  goes from boars and wolves to the things beyond.
- **Floating icons:** the lantern, AUTO and the rest's scroll stand over the battle without plates.
- **Cats are rarer:** one a day at most, by the road or at the camp.
- **Safer saves:** a damaged value comes back from the last backup, a restored Ledger can't pay twice, and a newer build's task tiers and categories survive a rollback.
- **Last Light past midnight:** a talk put off can be finished until 5 AM.
- **A new app icon:** Vesper's lantern on a night sky's glow, also tinted, at start-up and in the reminders.
- **Android's back button:** goes back one step at a time, and leaves the app only from the battle.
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

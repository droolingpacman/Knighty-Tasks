# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### The older menus: bring them up to the rest
Past pages, Promotion and New/Edit task are redone, and are the bar for the rest.
- **Check on the phone:** in those three, whether a day's five notches are clear at their size, whether the task editor's tiles are easy to hit with the on-screen keyboard up, and whether the monster's picture earns its room.
- **Next, weakest first:**
  - Growth and Level still have small bare icons and no bars, beside Training's framed rows (`UpgradeRow`). On a 16:9 phone Level's tabs scroll away with the page.
  - Skills has two pairs of equal buttons, over and under the slots. Level all and Equip best belong at the bottom, as on Gear, which gives the collection more room.
  - Settings: "Check for updates" is crimson and as wide as the page, and its help texts are long.
  - Phone emoji among the pixel art: the flame and pin on the Ledger's rows, and the locks on the region map and Techniques.
- **Done when** the menus above are redone and the user is happy with them on the phone.

### Training and Techniques: check on the phone
In: [six drills](GEAR_AND_CUSTOMIZATION.md#training-self--training) on a page of their own, and [Techniques on three paths with Forms](SKILLS_AND_PROMOTIONS.md#2-techniques-skills--techniques),
each with a picture of its own.
- **Come back to 13 pictures and try again:** Precision, Vitality, Iron Hide, Sharpened Edge, Battle Rhythm, Butcher, Follow-Through, Flowing Blade, Open Wounds, Killing Blow, Long Breath, Kindled and Echo. The user picked
  the ones in now from six ideas each (`candidates/icon_options/`) as good enough, not as final. Next time bring new ideas, drawn as a [batch](../.claude/skills/art-batch/SKILL.md), once the monthly generations have refilled. Vitality's heart looks much like the Hearts that pay for it, and Steel is mostly blades.
- **Check on the phone:** the pictures at their size, whether the four slots and the
  switch between Farming and Bosses explain themselves, and whether a Form is felt in a fight: Echo's second numbers, Follow-Through's carried blow, Last Stand's gold flash.
- **Forms to watch:** for bosses the year sim picks change from row to row through the year, but for farming it nearly always takes Follow-Through, Flowing Blade, Breaker and Killing Blow. If the user
  does too, give the Ember Forms something for a farming lap.
- **Done when** the user is happy with both pages and no Form is the only sensible pick of its row.

### The forge: put it to work
In: [the forge](FORGE.md) and `/forge`, our own art tool, now [the first stop for new art](ART_DIRECTION.md#which-tool-first), with PixelLab to finish what needs it. Its samples: twelve icons, two armors' icons (antlered, rimeguard), three
skills' (chain hook, frost nova, thunder maul), a tent, thirteen camp props, a cauldron, a barrel, two gravestones, a land (the Wreckers' Coast), a grade of armor past Wyrmforged on the knight with its sword (Starfallen), a mimic, a greater
demon that breathes, and the knight's own tent grown cozy. None of these is in the game; the fourteen lands it painted [are](#2-lands-enemies-and-bosses-check-on-the-phone).
- **Make it better,** a round at a time with `/forge`: change, review blind, show the user before and after. Known weak:
  - the cooking spit: the stew is a jumble. Its kettle stays [as it is](FORGE.md#is-it-better);
  - the chain hook: its chain is a grey lump, not links;
  - the well: the bucket and rope are muddled in its mouth;
  - the map table: the map's marks can't be read at phone size;
  - the forge's props share one honey-colored wood and one oval of earth, which is how a reviewer told them apart;
  - creatures: shoulders and raised arms. These can wait.
- **Ask the user** which samples should go in. The cozy tent and the signpost PixelLab finished are chosen for [the camp, later](#14-the-camp-last-light-as-a-place-of-its-own). The camp props are the readiest: the first nine were tried in a copy of the
  camp, by day and by night, at 70% of their size, the well, map table, cat bed and banner only in a picture of it by day, at full size. The user keeps the coast ([item 15](#15-the-wreckers-coast-a-new-land)) and
  the two armors ([item 16](#16-two-new-armors-antlered-and-rimeguard)) for later. A skill would need its rules and its effect. The demon would need its walk, attack, special and death; Starfallen its
  three other weapons, ring, amulet and pacing (`/new-grade`).
- **Done when** the user has picked or turned down every sample.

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
  still enter at the edge; maybe let them fade in nearer instead), and banners shown before a resize keep their
  old place. Check the cover's camera hole against the top bar, and the crease against the battle.
- **Other phones:** add a few common sizes to `ScreenFit.DEVICES` (a 20:9 phone, a small one, a tablet)
  and check every tab on them.
- **Done when** the user has checked both Fold screens on the phone, the tidy-ups above are in, and every
  tab is checked on the added devices.

### The knight's new look: check on the phone
[The redrawn knight](KNIGHT.md) is the only one now, and the weapons, thrust and particles are settled ([Weapons](WEAPONS.md)). Left to judge by eye on the phone:
- The rebuilt [Look page](MENUS.md#the-look-page): are the tiles and swatches easy to hit, and does it open and scroll smoothly with so many knights on it?
- Does any armor, cape or outfit still flicker or leave a stray pixel?
- The [scarf and cape of each armor](KNIGHT.md#the-armors) (Look › Cape › Armor's own): does each fit its armor?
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
   - Abyssal: Void Rend's cut and slam, whether the tear hides too much of the enemy, Black Sun's dark background and how the line bunches up, whether Abyssal Pact's price feels
     fair with and without Bloodrite, and whether Void Heart's beat on big hits is quiet enough.
2. **Shadow, maybe a later skill** (the user likes it): a passive. His own shadow stands behind him and repeats each big hit about a second later for part of its damage. Settle its numbers,
   its name, its grade and its look with the user before building it.
3. **AUTO saves for a burst** as in [Skills](SKILLS_AND_PROMOTIONS.md#1-skills). Look at it again now that enemies stand in [long lines](#level-flow-ten-waves-to-a-stage): most of a line falls in a blow or two, so there the big hits are mostly wasted and he may as well save them for the boss.
4. **Boss fights** are in: [layers, a timer bar, specials to break, the throw and health that climbs](GEAR_AND_CUSTOMIZATION.md#boss-fights), and for Trial monsters
   [names, frames, entrances and a second phase](SKILLS_AND_PROMOTIONS.md#3-promotions-self--promotion). Settings › Cheats fights any Trial monster.
   **Check on the phone:**
   - Is 1.2 seconds enough to see the wind-up and tap a skill, and does the ring show when the blow falls (`Combat.SPECIAL_WINDUP`)? Rend, Heartfire and Void Rend are raised first, so they need an early tap.
   - Is breaking a special worth it (`STAGGER_TIME`, `STAGGER_VULN`)? Riposte breaks every one by itself: too strong?
   - Is being thrown back a blow you feel, or a nuisance (`Balance.BOSS_THROW`)?
   - Do late bosses last long enough, and do you lose to the clock as well as to blows? In the year sim it's nearly always the clock from stage 100 on (`Balance.BOSS_HP`, `BOSS_ATK`).
   - Are the layers' colors and the thin timer clear? The three new sounds: the growl, the break and the throw.
   - Trial monsters: do 3 seconds of entrance get old on a retry (a tap skips it)? Can you read the twist's line and tell what to do? Is "fury" clear from the red glow? Do the frames suit their monsters?
   - Which twists are fun and which only annoy (`Promotion.TWISTS`)? The roar's sound.
5. **Skill screens:** what a held skill is waiting for, clearer callouts, and the loadouts (item 10). Ask the user what else to change on the Skills page and the slots.
6. **PixelLab effects,** now that [the player character is redrawn](#1-the-player-character-built-to-grow). The icons are done. Redraw the effect sheets (now `tools/art/skill_fx.py`) with PixelLab:
   animations of single images in `images.json`, which `pixellab.py` can already make, turned into the same square
   frames so `BattleView` still reads them. Compare one effect side by side with the current one before doing them all, and
   let the user pick.
- **Balance:** the final re-tune is in, and the [year](SKILLS_AND_PROMOTIONS.md#simulated-year) keeps its pace. After any change to a skill: `/skill-table`, `/sim-year`. Trials are one on one, so a skill
  that only shines against lines slows the ranks.
- Also left from the first pass: a looping aura per buff instead of the one shared loop tinted by grade,
  a look for a stunned enemy, a setting to turn the screen shake
  down, and a listen to the skill sounds on the phone against the music (Whirlwind, Shoulder Bash, Rend, Battle Tempo, Moonlit Flurry, Frenzy, Full Moon, Ember Wave, Cinderbrand, Heartfire, Void Rend, Black Sun, Void Heart, Breakthrough and Cinder Step are new).
- **Done when** every skill is settled with the user and in with tests, bosses fight as above, and the year sim holds.

### Level flow: ten waves to a stage
Farming should flow more as it does in Slayer Legend (inspiration, not a copy): he runs, cuts through a line of monsters and runs on. The plan was agreed with the user and is built; it's left to be judged on the phone.
1. **In: [laps and waves](GEAR_AND_CUSTOMIZATION.md#4-battle-loop),** with standing monsters, the progress bar, and estimates that match live laps. **Check on the phone:**
   - Does it flow early, in the middle and late? Is running at one speed right (`Combat.RUN_SPEED`), and the empty road between waves long enough (`SPAWN_X`)?
   - Does a long line read well? Ice wolves and ink horrors overlap the most (`Combat.SPACING`). Is the breathing visible but calm?
   - Are the ten notches and the chest clear at their size?
   - Bosses and Trial monsters still stride in, but he now runs to meet them twice as fast, so their entrance lasts about 1 second. Lengthen it with the boss fights below.
2. **In: the [speed skills](SKILLS_AND_PROMOTIONS.md#1-skills),** Lunge across the empty road, Breakthrough (Steel), Cinder Step (Ashen) and Frenzy's faster run. **Check on the phone:**
   - Do the charges feel fast but calm? Does Breakthrough come round too often? With two or three charges equipped, is he ever still?
   - Is it clear that he stops at the first one still standing and the blow goes on without him?
   - Does the view follow him well (`BattleView.RUSH_LEAD`), and is it right that Cinder Step hides him in the fire?
   - Breakthrough reaches three enemies, so it gets back 1.5s at most, and the full 2.5s only when Black Sun has bunched them up. Is that worth it, or should each kill give back more?
   - The new sounds: Breakthrough, Cinder Step and its burst.
- **What Slayer Legend does,** measured from clips: ten waves fill the bar, a chest ends the lap, monsters never move, a wave of 10 takes about 8.7 s with skills off. He runs 1.07 screens a second on any
  stage, about 1.8 with its speed buff (10 s of every 20), 2.5 to 3 in its short charge (every 0.5 s) and 3.7 in its long one (every 5 s). He stands still 53% of the time without skills and 20% with them.
  Its monsters' health doesn't depend on wave size; ours does on purpose. In the year sim he stands still nearly 80% of the time in the first weeks and about a third late.
- **Done when** the user likes the flow on the phone early, in the middle and late.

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

### Leaner screen: what's left
- **Fewer red dots.** With a rich save nearly every tab has one, so none stands out; maybe only the bottom
  tabs, or only for things that can't wait.
- **Done when** each change is checked in screenshots and the docs describe it.

### Floating icons over the battle: check on the phone
In: [plain icons without plates](MENUS.md#pages), with Vesper's lantern at the bottom left (the user's pick, for now) and lasting buffs in a row at the top right.
- **Check on the phone:** whether the lantern is easy to hit and in nobody's way, whether AUTO on and off tell apart at a glance and it stays in the corner with a menu open, and whether a claimable
  favor's glow is noticed. Short skill buffs (Battle Cry, Frenzy) have no icons, as they'd flicker in and out.
- **The sack of time-away loot:** whether it's noticed and clear without being in the way, whether the amounts stay long enough to read, and whether Alistair
  bringing every one stays welcome when the game is opened often.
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

### 1. The player character: built to grow
In: [the redrawn knight](KNIGHT.md#who-he-is-on-screen), with an armor for every grade, his coat, 4 hair styles, 8 outfits, capes and all the
weapons, three [blows](WEAPONS.md#how-he-attacks) that take turns for each kind of weapon, one-handed, two-handed and heavy stances, and the system that lets a piece or an animation be added without touching the rest. The one he replaced is in [an archive](../tools/art/archive/old_knight/README.md), out of the game.

**The user decides:**
- **[His new name](#rename-the-main-character-and-maybe-the-game).** His look is chosen: the wanderer's face and scarf with the ember look's armor (`candidates/player/`).
- **Check on the phone:** his size beside the enemies, spears in two hands, whether the three blows of each kind read apart at full speed and the heavy ones hit hard enough without shaking too much, whether a heavy weapon sits well on his shoulder with every armor, whether he slides along in the crouch of a heavy smash after a kill, whether his arms swing the right amount and the shoulder plate sits right on them, the stroll into camp, whether the hit reaction comes too often when he's surrounded, how long he lies there when he falls, and [the armors](KNIGHT.md#the-armors): does each read at a glance, and are the tall shoulders (Moonsteel, Hallowed, Primordial, Wyrmforged) too much?

**Still to do:**
- Being thrown back, and landing.
- New slots the system has room for: off-hand, something on his back, dyes for each part, mixing pieces of different armors on the Look page, body types.

Best settled before the PixelLab skill effects, more outfits and armor looks for each star: all of them are drawn to fit his poses.
- **Done when** he has his name and holds up beside the bosses in captures of every animation.

### The tenth gear grade: check on the phone
In: [Wyrmforged](ART_DIRECTION.md#the-grades), past Primordial. It arrives about day 350. Settings › Cheats › Unlock all gear shows it at once.
- **Check:** whether the dragon's skull reads as one on his shoulder at real size, whether its near-black body stands out in the darkest lands, and whether the Dragonbreath is too big beside his face.
- **Done when** the user is happy with it.

### 2. Lands, enemies and bosses: check on the phone
In: fourteen lands, each with two regular enemies and a boss of its own ([Enemies](ART_DIRECTION.md#enemies), [Biomes](ART_DIRECTION.md#biomes)).
Settings › Cheats opens every stage, so any land can be visited.
- **Size:** are the enemies right beside the knight? The wraith is the smallest, and kept its old look.
- **The lands' new look:** does the Robbers' Road hideout still read when the dead trees pass in front of it? do the Kingswood's trees hold still as he walks, now that art pixels are drawn all one width? The fighters aren't drawn that way; if it helps, they could be. Is a fight as easy to follow, and do the library's flying books distract?
  The shader that does it reads each picture four times a pixel: watch for heat and dropped frames.
- **Known weak in it:** the Kingswood's crowns differ in outline but share one leaf texture (two ways of varying it were no better in blind reviews), and the shaded side of each is dark. The glowing rim of the camp library's broken dome has no thickness.
- **Pace:** do the lands change often enough? The Plague Quarter, the Bone Wastes and the Sunken Library have one chapter each.
- **Done when** the user has checked these, and fixes are in.

### 3. A monster for each promotion trial: check on the phone
In: all [seventeen](ART_DIRECTION.md#trial-monsters), in place of the recolored knight. Settings › Cheats fights any of them at any rank.
- **Check:** the sizes, whether the shaking road under the heavy ones is too much (`BattleView.ENTRANCES`), and whether their specials read as one.
- **Thunderlid's face needs work** (it waits for the monthly PixelLab generations to refill): he should have one eye, but the brow and sockets of two ordinary eyes still show below it, with flat grey lids laid over them. His picture is an edit that covered
  the small eyes (`trials/storm_cyclops` in `images.json`). Redraw the face with smooth skin and one brow over the one eye, and no sockets beside the nose. Then make his four animations again from it, and let the user pick from a few tries.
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
- One free key per dungeon a day; the daily goal chest gives extra keys, so tasks stay the fast lane. Alistair's [feathers](#14-the-camp-last-light-as-a-place-of-its-own) (part d) may take
  the free key's place, and Alistair would then introduce the page. That would also move its opening past Sergeant.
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

### 8. Six more ranks, and the stages to hold them
Agreed with the user. The artwork waits for more PixelLab generations; the design, the unlocks and the curve don't.
- **Settle with the user first:** the six names, what each rank unlocks, and where they go. After Legend is the simplest: every rank already won stays as it is. Squeezed in between the late
  ranks, they'd bring a promotion every 2 to 4 weeks, but would move the ranks saves already hold.
- **Unlocks for the late ranks:** nothing opens after Warlord today, so Lord Commander to Legend need something too, not only the new six. The systems under [Later](#later) are made for this.
- **For each rank:**
  - its crest ([recipe](ART_DIRECTION.md#rank-crests)),
  - its Trial monster with its name, entrance, attacks, death and bar frame ([recipe](ART_DIRECTION.md#trial-monsters)), and a twist of its own (`Promotion.TWISTS`),
  - its entry in `Promotion.RANKS`, a recommended level, and what players usually have by then (`Advice.TYPICAL`), all from the year sim run on past the year,
  - lines for Vesper and Alistair where they speak of ranks.
- **More stages:** at the 18 stages a rank takes now, six ranks need 108 more, from chapter 29 to 39. Stages have no end in the code, but the last land, the Abyssal Spire, starts at chapter 26 and would hold
  them all. So also:
  - three or four new lands after it (the [Wreckers' Coast](#15-the-wreckers-coast-a-new-land) could be one), 3 or 4 chapters each, with two enemies, a boss, named areas and lines ([recipe](ART_DIRECTION.md#biomes)),
  - boss health and blows, which stop changing at stage 240, and an easier stretch if the sim shows a long wait,
  - gear past Wyrmforged, which by then is a tier like any other (`/new-grade`), and Techniques that don't run out, as Training doesn't.
- **Done when** the six ranks and their stages are in with art, unlocks, tests and docs, no rank won in an older save changes, and the year sim run on to the last rank has no wait longer than today's.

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

### 10. Skill loadouts and the balance pass: check on the phone
In: [two sets of skills and a smarter Equip best](SKILLS_AND_PROMOTIONS.md#1-skills), and [a year in a new shape](SKILLS_AND_PROMOTIONS.md#5-the-1-year-pace).
- **Check:** whether the change to the Bosses set is noticed and felt, whether the two tabs above the slots are clear, and whether Equip best takes a noticeable moment.
- **Check the balance:** whether late bosses feel like a race against the clock, and whether enemies on the stage the player's save is at now are still fun to farm. Since Training and Techniques multiply, enemies have 1.3 times the health at stage 60, 4 times at 120 and 11 times
  at 188, so a save from before may have to [travel back](SKILLS_AND_PROMOTIONS.md#after-changing-the-pace) until its drills and Techniques are learned again.
- **Check the start:** whether the first two weeks still go too fast, and whether the first month is tense or only frustrating: in the year sim he falls to regular enemies then in about one year of three.
  [What the knobs do](SKILLS_AND_PROMOTIONS.md#what-the-knobs-do-measured) has the numbers for going further or back.
- **Done when** the user has checked these, and fixes are in.

### 11. Orders (the class ladder)
The genre's first big goal: a second permanent ATK/HP multiplier on top of promotions.
- Opens at Templar (days 28–51), starting the mid game. An Orders banner paid with **Stars** (shared with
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
- The hoot and the wings on real speakers.
- Whether the note stays clear of the on-screen keyboard.

**c. Making it yours.** Cosmetics for the camp (tent, fire, banner, seat, lights, things lying about), unlocked and picked like the knight's outfits.
- Only for looks at first. Upgrades that help the knight may come later, so leave room for them.
- Unlocked by the total of evenings checked in, and a few by reaching new lands; never by streaks, so a missed night costs nothing.
- What's owned and picked is new save data (`/save-change`).

**d. Alistair's oak, and its feathers.** Now and then the oak over the shop rustles and one of Alistair's feathers floats down for the player to pick up. At first nobody says what
they're for. Later Alistair has noticed, and explains. Build it in three steps, each fit to ship by itself:
1. **The oak reads as its home.** It [lives there](ALISTAIR.md#who-it-is), but the tree is half hidden behind the shop, with no hole to be seen. Give it a clear crown over the roof, the hole and the branch
   before it, in sight on a phone's width and both Fold screens, by day and night and in snow. By day a bit of sleeping owl could show in the hole. Alistair flies down from there (`Owl.FROM`).
2. **The feathers,** a small surprise and never a chore:
   - **When:** each comes loose at a random time, 4 to 9 hours after the last, so about four a day. The next time is drawn once and saved, so opening the camp again doesn't change it.
   - **Nothing is lost by being late.** They come loose with the game closed too, and up to 8 (about two days' worth) wait in the leaves for the next visit. Looking in once a day brings as many as looking in five times.
     One that has landed lies in the grass until it's picked up. No timer, streak or count of missed ones, and no reminder or red dot: the rustle is the only sign.
   - **What it looks like:** the leaves shake, a feather rocks down past the roof and lands in the grass, and a tap picks it up, in the air or on the ground. Several come one after another.
     By day Alistair is turning over in its sleep. While it's on its perch in the evening, they fall as it fluffs itself up there instead.
   - **What the player is told:** only how many he has, shown at the camp from the first one on, and a line such as "A brown feather, barred. Somebody's." The top bar is full, and it has no use yet.
3. **What they're for.** Once the activity is ready and the player has picked up about 10, Alistair brings it up itself, as news in its evening hello: "You've been keeping my feathers. I wondered where they went."
   Owls fly without a sound, so whoever carries one can slip in where he'd be heard. That's why a feather opens the way to [a dungeon](#6-adventure-daily-dungeons), or whatever the activity becomes.
   Everything picked up before then counts, and it's told only once.
- **Settle with the user before step 3:** what feathers open (recommended: the dungeons, in place of the free daily key), what one try costs, and when it opens. Sergeant, where Adventure
  is planned, comes on day 1 or 2, too soon for a mystery; Knight-Errant (about day 13) would leave time for one. Tasks must stay the fast lane, so the daily chest should give feathers too.
- **New save data** (`/save-change`): how many he has, how many wait, when the next comes loose, and whether Alistair has told him. A changed clock may bring no more than the 8 that can wait.
- **This part is done when** the oak is checked in screenshots and the fall in a capture, tests cover the random times, the 8 that wait and a visit after days away, Alistair's lines pass its
  tests, and the camp's and Alistair's documents describe it.

**e. The camp grows with him.** The camp starts bare and gets cozier as the knight gets on, so the player sees how far he has come. Unlike the cosmetics it isn't picked: it just happens.
- **The first step is drawn and the user likes it:** his own tent grown cozy (`tools/art/forge_tent.py`, `forged/cozy_tent.png`): flaps tied back, a lantern, a bed, a rug, his shield by the door. No flag on top, the user
  had it taken off. The tent he has now stays as the one he starts with.
- **To put it in:** a second tent in `camp.py` with its snow, the grass kept clear of its rug, and its place in `CampScene`; `forge_tent.py` has the numbers from trying it in a copy of the game. Its lantern could flicker and light the ground.
  Weakest: the tied-back flaps look a little like sacks, and at night Alistair on its perch hides the right half.
- **To settle with the user:** what brings each step (ranks, lands or evenings checked in; ranks suggested), how many steps there are, and how a new one is shown the first time.
- **Ideas for other steps:** the fire (a ring of stones, then a pot over it), the seat (a log, then a bench), a rack for his weapons, a rug and lanterns outside, a banner with his crest, a bed for the cats, a better perch for Alistair, Vesper's shop
  doing better too, a signpost by the path (drawn: `candidates/forged/sign_101.png`). Each one the same thing made better, never swapped for another, so it stays his camp.

- **Done when** the check-in happens in the camp with its new character, the camp follows the current land and has its cats, cosmetics can be unlocked
  and placed, all of it is checked in screenshots and captures on both Fold screens, and the docs describe it.

### 15. The Wreckers' Coast: a new land
A drowned shore under a low moon, where a lighthouse was lit to lure ships in. The user likes its picture and keeps it for later; nothing of it is in the game.
- **Drawn:** its five layers (`layers` in `tools/art/forge_land.py`), and the whole of it in `forged/coast.png`.
- **Touch up first:** the lighthouse's beam is a hard-edged net of dots, and the anchor's arms are lost in the bank it stands in. Show the user before and after.
- **Settle with the user first:** where it goes. After the Abyssal Spire, as one of the lands [item 8](#8-six-more-ranks-and-the-stages-to-hold-them) needs, no land in the game moves; between two of today's, chapters shift for every save.
- **To put it in:** paint its layers once more with the forge's kit in `forge_lands.py`, since they're older and plainer than the other lands', and follow the [recipe](ART_DIRECTION.md#biomes). It needs two regular enemies and a boss with their animations, a named area for each chapter, its light and motes, and lines for Vesper
  and Alistair. The enemies take PixelLab generations.
- **Done when** the knight crosses it with its own enemies and boss, `/sim-year` shows the lands on their days, and it's checked in screenshots and captures.

### 16. Two new armors: Antlered and Rimeguard
The user likes both and keeps them for later; nothing of them is in the game.
- **Drawn:** only their icons, `antlered` (green old bronze, a stag's antlers, leaves for a skirt) and `rimeguard` (frosted steel, white fur, ice on the shoulders), in `forge_pieces.py` and `forged/`.
- **Settle with the user first:** what they are. Every grade has its armor already, so they could be looks earned like the [outfits](GEAR_AND_CUSTOMIZATION.md#outfits-earned-by-logging-never-bought), looks for an armor's higher stars, or the armors of new
  grades. A new grade also needs its weapons, ring, amulet and pacing (`/new-grade`), a look needs a way to earn it.
- **To put them in:** each drawn on the knight ([how an armor is drawn](KNIGHT.md#drawing-an-armor)), which takes PixelLab generations, with its icon as the guide, and `icons.py` reading the icon from `forged/`. What's owned or picked may be new save data (`/save-change`).
- **Done when** both can be had and worn, and hold up in captures of every animation with every cape and hair style.

## Later
- **A second guide, his own shade:** the user's idea. An undead double of him, a shade or a skeleton, perhaps from another time, that the player can talk to and fight. It tells what to work on next, how to win
  the next fight and the like, so the small helper lines can leave the menus.
  - **Settle with the user first:** the story (who it is, which time it's from), its name and look, where it's met, what fighting it is for, and how it shares the teaching with Vesper, whose Favors are
    [the tutorial](DESIGN.md#the-tutorial).
  - **What it says:** what's holding him back (`Advice.next`) and the odds of a Trial (`Promotion.forecast`) are worked out already, and no menu shows them any more. Look for other helper lines through the menus.
  - **Done when** it gives that advice in its own words and no menu does.
- **Starting over (new game plus):** the user's idea, so the game never runs out. It lasts about a year now. More lands, enemies and systems make it longer, but in the end they'd make it too much, and a habit tracker shouldn't have
  a point where nothing moves forward any more.
  - **The idea:** the second guide above is an earlier version of him. He gives himself up, becomes that character, and the timeline starts again.
  - **Kept:** the whole Ledger: tasks, past pages, streaks and Last Light. The journal has [a file of its own](DESIGN.md#6-data-model), so a reset of the game save leaves it alone, and the outfits earned by logging with it.
  - **Reset:** everything else, unless the choices below say otherwise.
  - **What a new round could bring (ideas, none settled):** cosmetic rewards, a harder start, and story that only a second time round can tell.
  - **Settle with the user first:**
    - when it opens (after the last rank, or earlier for who wants it), and that it's always a choice, never forced;
    - whether outfits, gear, currencies or a small lasting bonus carry over, and what a harder start means for someone who only logs a few tasks a day;
    - how many rounds there can be, and what tells one from the next;
    - who the guide is in a round where he has become it;
    - what Vesper and Alistair remember. What they've said and told is in the game save, so it resets unless it's moved.
  - **Before it's built:** a question that says what goes and what stays, a backup of the game save as it was, and a year sim of a second round.
  - **Done when** a player past the last rank can start again with every past page in place, and has a reason to.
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

### A town of his own
The user's idea, for much later: past a certain rank the camp grows into a town or a city. Less a mini game than a game within the game. How it ties in is open, so what follows is options and suggestions; nothing is settled.

**Why it fits.** Nothing opens after Warlord (about day 157), so the last six ranks only add to his strength: the town could be what they open. It also shows what the player's own days have built, which a number can't.

**How it could be played**
| Way | What it is | For | Against |
|---|---|---|---|
| **A road from the camp** (suggested) | A path by the tent leads to a street seen from the side, with set plots. The player picks what goes on each and it grows in steps. The street gets longer with each rank | Looks like the rest of the game, the forge draws it with its kit for lands, works with one thumb, can start small | Fewer choices of layout |
| **A map from above** | Free building on a grid, with roads, walls and neighbors that matter | The most of a real city builder | All its art is seen from a new side, and small tiles are hard to hit on a phone. The biggest job by far |
| **Taking back the lands** | Each land he has crossed has a ruin to rebuild, on the region map | Gives old lands a use | Spread out: never one place that's his |
| **It builds itself** | No choices: it grows from what was logged | Nothing to look after | Something to look at, not a game. Better as a part of the first |

The camp itself stays small and quiet with any of them: it's where [Last Light](CAMP.md#what-its-for) is held. Its [growing with him](#14-the-camp-last-light-as-a-place-of-its-own) (part e) comes first and leads up to this.

**How real life could build it** (suggested). Each task logged is a stretch of work by the town's builders, on top of what it pays now, so nothing else gets poorer. Each category has its own quarter and works fastest there, and any
task helps a little anywhere, so a player who logs no Work tasks isn't stuck. After a year the town looks like the life behind it.
| Category | Its quarter | Could hold |
|---|---|---|
| Care | Homes | Cottages, an infirmary, a stable |
| Chores | The yards | A sawmill, a smithy, a well, a market |
| Work | The hall | An archive, a map room, a town hall |
| Health | The green | A training yard, a bathhouse, an orchard |
| Personal | The lanes | A tavern, a theater, a stargazer's tower |

**What there would be to do**
- **Choose:** what to build next, what goes on a plot, and which of two ways a building grows (the tavern gets rooms, or a stage).
- **Meet people:** someone comes to live there from each land he has crossed, with a line or two and a small wish, such as a lamp by the bridge. Vesper and Alistair have opinions.
- **Look:** smoke, lit windows at night, snow, the holidays, the cats. It follows the clock and the season as the camp does.

**What it could give back**
- **Looks and stories only:** safe for the balance, but it may feel like it doesn't matter.
- **Comforts** (suggested): longer time away, a little more Gold, outfits and camp pieces, a daily gift from a building. Felt, without making him hit harder.
- **Strength:** ATK and HP from buildings. The strongest pull, but then it's one more thing that has to be kept up, and the year has to be tuned again.

**A home for other systems, not one more pile.** Several plans could be a building instead of another menu: the War Table in the hall, relics in a museum, [dungeons](#6-adventure-daily-dungeons) through the gate, [companions](#4-companions) in the stable,
the second guide in the graveyard. That would keep a long game from getting too full.

**When it opens**
- **Lord Commander** (suggested, about day 183): fills the empty ranks, a quarter for each of the next five. A signpost at the camp could hint at it long before.
- **Banneret** (about day 25), when the tutorial ends: more players see it, but the early game is full already.

**If he starts over** (new game plus, above): the town could reset with the rest, stay as it is, or be found again as the ruins of an older one, to rebuild on. The last suits the story best, and a layer from each round shows how long the player has been here.

**Rules to keep**
- Nothing burns down, is raided, decays or leaves because of a missed day. No timers to wait out or pay past, and no reminders to come and collect.
- A look a day, a minute or two, is enough. Tasks build it; tapping more doesn't.
- It never runs out: when every plot is full, there's another street or another step.

**Settle with the user first:** which way it's played, what it gives back, when it opens, what happens when he starts over, and its name and story.

**In steps, each worth having by itself**
1. A picture of the finished street from the forge, and one building in its steps from plot to grown, to see whether the user likes the idea before anything is built.
2. The road from the camp and one quarter: plots, building by logging, saved (`/save-change`).
3. People, and their wishes.
4. The other quarters, one with each rank.
5. Other systems moving in.

**Done when** the user has picked from the options, the design has a document of its own, and the steps are items of their own in this list.

## Ideas
(Unsorted. Add freely; they get sorted into the list above from time to time.)
- Gear borders: the same on the Look page's armor tiles, and borders of their own for skills, which keep the plain frame. On the phone, see whether ★3 and ★4 Iron can be told apart, whether a pull of 30 still reads,
  and whether ten in rows of four look right (their borders need the room; it was five).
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
- Combat Power shows only on the Self tab's Growth page; a header above the Growth / Training / Level /
  Promotion / Look tabs would keep it in view on all five.
- A drag that starts on a Ledger row's check box doesn't scroll the list (the box keeps its touch so it
  can uncheck). If it gets in the way, let the box pass touches on and find its tap in the row's handler.
- A look of its own for each star of a grade for armor, rings and amulets too, as weapons have. Armor is the big job: 30 more
  drawings ([recipe](KNIGHT.md#drawing-an-armor)), about 10 generations each.
- Vesper and Alistair could also have outfits that are earned or picked rather than dated; what's owned and picked would be new save data.
- More outfits for the knight: seasonal ones and new milestones ([recipe](KNIGHT.md#adding-to-him)).
- Late laps last about 40 s on average, but 30 to 35 s where waves are small (6 to 9 enemies) and 50 to 60 s where they're big. If the short ones feel hurried on the phone, give small
  late waves more health and as much more pay (`Balance.WAVE_HP`, `WAVE_PAY`).
- With Challenge open at any time, the year sim's player beats early bosses as soon as its power allows and
  reaches stages whose regular enemies it can't yet clear well: in one of three years the knight fell twice around day 10 and again around day 30, which it didn't when each boss waited for ten kills. Watch whether players hit this.
- Tapping Challenge while a lap's chest is out waits for the knight to open it and the fade (about 3 s);
  if that feels slow, the chest could be skipped (or opened at once) when a fight is asked for.

- The boss button in the stage plate is 42 px tall (about 24 dp), well under the 48 dp touch target; check
  on the phone whether it's easy enough to hit.
- Traveling on the region map jumps to the new stage at once; it could use the laps' fade.

## Bugs
Rare, found in review:
- **A rollback cut short** between throwing the bad pack away and putting `prev.pck` back runs the APK's version instead. Finish the
  move in `Boot._mount` when only `prev.pck` is there, and limit its loop to two passes. Both need a new base, so do them with the next one.
- **Big gear pulls look crowded:** among the Shop's results, a border's ornaments overlap a little between rows when many high grades come at once: a ★4 foot is partly hidden by the crest under it, spikes of neighbors cross, and the glows of rare
  tiles side by side meet. Stars and "NEW" still read. More `v_separation` for gear in `ShopPanel._show_results` should do; there's height to spare.
- **Two tasks can end up with one name:** Edit task lets a task be renamed to a name another one has. Nothing is lost, but New task then only finds the first of them. Edit task could say so too.
- **New task, when the name is there already,** still lights its own guess on the dimmed tiles, not that task's category and size. "Edit it" opens with the right ones. Lighting none would do.

## Recently done
In short, newest first. How each works is in the other docs, and the whole story in git.
- **Three older menus redone:** [Past pages](MENUS.md#past-pages) is a calendar with a notch for each task, read first and edited with the quill. [New task and Edit task](MENUS.md#picking-one-of-a-few) are tiles that show what each size pays,
  and guess the category from the name. [The Promotion page](MENUS.md#the-promotion-page) shows the Trial's monster and the ranks to come, and no longer says how a fight would go or what to work on.
- **Update downloads go on when Settings is closed,** aren't fetched twice, and no longer fail for taking over 30 seconds ([how](DESIGN.md#updates)).
- **Every gear grade has a drawn border that grows with its stars,** in place of a thin colored line: the bare frame, then its corners, a crest (a skull, a halo, a dragon's face) and at four stars the rest of it, on the Gear tab, in
  the item's pop-up and among the Shop's results ([how](MENUS.md#collection-tiles)).
- **Every land has a landmark of its own,** in place of one stone tower in seven of them: a timber lookout, a robbers' hideout cut into the rock, a post mill, a square ruined castle, a church with a crooked spire, a giants' foundry, a crown of claws. The bridge on the Robbers' Road hangs between two rocks.
- **The Look page shows instead of naming:** tiles of the knight in each outfit, armor and hair, swatches for colors, and what a locked outfit takes ([how](MENUS.md#the-look-page)).
- **All fourteen lands painted anew by the forge:** old oaks, broken cliffs, a volcano that smokes, a library whose books fly, on the road, the region map and the camp's horizon. They slide by smoothly, with every art pixel one width.
- **The forge, our own art tool:** it draws pixel art in the game's look from code, for free: wood, metal, carved and mossy stone, walls and arches, cloth, fire, pots, and bodies with a pencil. With it came `/forge`, a blind way to judge
  each change, a handoff to PixelLab, and some thirty samples. [How it draws, and what it taught](FORGE.md).
- **Training is six drills on a page of its own,** and each level is worth as much late in the year as early. **Techniques** run on three paths (Steel, Ember, Oak), and each row opens a Form: one of
  three ways to fight, picked for the Farming and the Bosses set apart. 30 new pictures, and tougher enemies so the ranks keep their days.
- **Alistair flies down to the camp once an evening,** and stays there: it's on its perch on every later visit, and flies along in battle only until then. A red dot on the Camp tab shows
  while Last Light waits.
- **Ingots and Scrolls are back in the top bar** beside Gold and Stars, so what there is shows on every page.
- **The sack stands in the open sky:** large, with what's in it and what to do written under it, and big amounts in its place after the tap. Alistair brings it every
  time, whatever the hour, and has something to say about it.
- **A sack to tap for time away:** the Gold and EXP earned while the game was closed wait in a sack over the battle, and fly to the top bar with a tap. The Welcome back pop-up is gone.
- **A pass over all the text:** letters stand evenly now, without the holes round i, l and full stops, and lines in the menus, Vesper's and Alistair's that didn't make sense were rewritten.
- **Briefings:** `/briefing` makes a page about the project in the game's look, told by Vesper, to send to someone. The first tells how the game was built.
- **A slower start:** the first ranks come 1 to 2 days later, those from Paladin to Warlord 3 to 8, and from Lord Commander on the year is as it was.
- **Real tasks are the main source of EXP again:** 2.4 times as much from each, and from the daily chest, about 60% of a day's.
- **Time away pays what playing does:** late in the year it paid about a third too little, because the estimate missed whole lines falling to one skill, and what Frenzy does.
- **A balance pass on the whole year:** every promotion at least doubles him, an easier stretch from Lord Commander to Grave Knight, late bosses are lost to the clock and not to blows, and Wyrmforged comes about day 350.
- **Two sets of skills:** Farming and Bosses, which change by themselves, and an Equip best that knows the difference.
- **New blows and heavy weapons:** three blows that take turns for each kind of weapon, and big axes and hammers carried over his shoulder, with blows and a shake of their own.
- **The redrawn knight takes over:** he's the only knight, with every armor, outfit, cape and weapon, long weapons held in both hands, and parts that can grow. The old one is archived outside the game.
- **A scarf and cape for every armor:** from a patched sackcloth to a dragon's wing.
- **A tenth gear grade, Wyrmforged:** dragon scale, bone and lime fire. It was the test of `/new-grade`, which is corrected from it.
- **Nine armors with shapes of their own:** grander by grade, with new icons for everyone, and `/new-grade`, a tried recipe for adding the next grade.
- **Boss fights:** health in layers, a timer bar, specials to break with a skill, and a throw when they land. Trial monsters have names, entrances and a second phase.
- **Skills that carry him:** Breakthrough and Cinder Step charge through the line, Lunge crosses the empty road, and Frenzy makes him run faster.
- **Level flow:** ten waves to a lap, with a progress bar and a chest at the end, and monsters who stand and wait.
- **The combat rework:** every skill has a reach and a motion of its own, with new skills in most grades, up to the Abyssal Black Sun.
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

# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### 1. Stage bar, boss button and region map
Stages should play like the genre: you choose where to fight and when to take on the boss.
- **Stage bar** across the top of the battle pane: land name, area and zone (see below), stage number and
  kill progress. It's a button that opens the region map.
- **Challenge boss button**: appears once the stage's kills are done. Winning moves you to the next stage
  (and unlocks it the first time); losing keeps you farming the same stage at no cost. The existing auto-boss
  setting stays but defaults **off** (today it defaults on): the player chooses when to push. Existing saves
  keep their setting.
- **Region map**: one banner per land, each a cropped strip of that land's background in its tint, with its
  name and stage range. Locked lands are dimmed with the stage that opens them. Tapping an unlocked land opens
  its stages (cleared ✔, current, deepest). Any cleared stage and the next one can be picked freely; moving
  resets the stage's kill count. New lands from item 3 just add banners.
- **Areas and zones**: each land gets a few named areas, and each stage a Roman-numeral zone ("Rotwood Hollow
  III"), shown on the stage bar and in the map. Names only, from `Biomes.LIST`.
- **Done when** screenshots show the stage bar, the boss button and the map (unlocked and locked lands),
  moving between stages is saved and tested, the year sim (which taps Challenge boss whenever
  the stage is done) still paces to ~1 year, and
  DESIGN's battle loop section describes it.

### 2. Enemies and bosses per land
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

### 3. More lands (8 → about 14)
The year sim reaches chapter ~28, so with 8 lands each one lasts a month or more late in the year. Aim for a
new land every 2–3 weeks.
- Add about 6 biomes in `tools/art/biomes.py` (same five layers; keep the contrast rule) with motes and tint,
  then re-spread the `from` chapters in `scripts/systems/biomes.gd` using the year sim.
- Candidate lands: Plague Quarter, Sunken Library, Crystal Hollows, Stormspire Peaks, Iron Foundry,
  the Sky Bastion.
- **Done when** each new land has a preview and an in-game screenshot, the year sim shows a new land about
  every 2–3 weeks, and the ART_DIRECTION biome table is updated.

### 4. Companions
The last "depth" feature: a pet or squire that fights beside the knight and grows from logged tasks.
- Needs design choices from the user first (what kind, what it does, how it levels, which resource).
- **Done when** the design is in a doc, the companion shows in battle, and the year sim still paces to ~1 year.

### Progression path
Items 5–11 are the first batch of a progression pass modelled on the genre: a hero level track beside stage
and rank, a new system opening at most ranks, multipliers over small increments, and dailies that add up
(here, real tasks are the dailies). The later systems of the pass are under **Later**. Every item keeps the
ranks on the days in the year sim: new multipliers mean re-tuning the enemy curve, not a faster year.

### 5. Hero level and Squire's Orders
The genre has three progression tracks (level, stage, rank); the game has the last two.
- Hero level from EXP: kills (more per stage) plus a chunk for each task logged, by tier. Each level gives a
  point to spend on a small attribute panel (e.g. Might ATK %, Fortitude HP %, Fortune Gold/EXP %). Levels
  gate Adventure (item 6).
- Squire's Orders: a one-time chain of about 30 steps (buy ATK, summon a weapon, equip a skill, log tasks,
  win the Squire trial …) that introduces each system as it opens, pays Stars and Scrolls, and ends around
  Banneret.
- **Done when** both are saved and shown on the Hero tab, tests cover EXP, points and the chain, the year sim
  still paces the ranks, and DESIGN describes both.

### 6. Adventure (daily dungeons)
- An Adventure page opening around Sergeant, with dungeons gated by hero level: Ingot Mine (Ingots) first,
  then a Scroll Archive (Scrolls) and a Boss Rush (Stars). Each has floors that get harder; the deepest
  floor cleared sets the payout.
- One free key per dungeon a day; the daily goal chest gives extra keys, so tasks stay the fast lane.
- Short timed runs in the battle view.
- **Done when** each dungeon is playable with a screenshot, keys and floors are saved and tested, and the
  year sim runs dungeons daily and still paces to ~1 year.

### 7. Rally and deepest-stage rewards
- Logging a Big task starts a **Rally**: an hour of double gold and EXP (in place of the genre's ad boosts).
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
  feels earned rather than gated. Place it with the year sim.
- **Done when** the battle view spawns waves, tests cover wave size and boss multiples, and the year sim
  keeps the ranks on their days.

### 9. Stage rewards: per-wave gold, per-kill materials, gear drops
- Gold (and EXP, item 5) is a fixed budget per wave, split among its enemies, so clear speed is what matters.
- Materials (Ingots now; more as systems arrive) roll per kill, so bigger waves pay more of them.
- **Low-grade gear drops** from kills: a small chance, a fixed grade per stage that rises up to a ceiling
  (about Steel), weapons on most stages and accessories on every 5th. A trickle that never replaces Star
  summons, so tasks stay the fast lane.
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
- Opens at Templar (days 33–42), starting the mid game. An Orders banner paid with **Stars** (shared with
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

## Later
- Progression pass, after items 5–11, roughly in the order they open:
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

## Bugs
(None known.)

## Recently done
- Development workflow: a short CLAUDE.md, WORKFLOW.md, chat shortcuts, review and balance helpers,
  screenshot tooling in `tools/dev`.
- In-app updates with Stable/Test channels; game-pack updates without reinstalling, with rollback.
- Medieval menu kit, readable fonts, 8 lands with ambient particles and tinted enemies.
- Sound and music; daily reminders; streak outfits.
- Late gear grades with awakening; skill fusion; skills, Techniques and promotions with a 1-year pace.

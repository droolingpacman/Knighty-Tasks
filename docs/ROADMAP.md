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
  then re-spread the `from` chapters in `scripts/systems/biomes.gd` using the year sim. Each land needs one
  area name per chapter (a test checks it); the region map picks up new lands by itself.
- Candidate lands: Plague Quarter, Sunken Library, Crystal Hollows, Stormspire Peaks, Iron Foundry,
  the Sky Bastion.
- **Done when** each new land has a preview and an in-game screenshot, the year sim shows a new land about
  every 2–3 weeks, and the ART_DIRECTION biome table is updated.

### 3. Companions
The last "depth" feature: a pet or squire that fights beside the knight and grows from logged tasks.
- Needs design choices from the user first (what kind, what it does, how it levels, which resource).
- **Done when** the design is in a doc, the companion shows in battle, and the year sim still paces to ~1 year.

### Progression path
Items 4–10 are the first batch of a progression pass modelled on the genre: a hero level track beside stage
and rank, a new system opening at most ranks, multipliers over small increments, and dailies that add up
(here, real tasks are the dailies). The later systems of the pass are under **Later**. Every item keeps the
ranks on the days in the year sim: new multipliers mean re-tuning the enemy curve, not a faster year.

### 4. Hero level and Squire's Orders
The genre has three progression tracks (level, stage, rank); the game has the last two.
- Hero level from EXP: kills (more per stage) plus a chunk for each task logged, by tier. Each level gives a
  point to spend on a small attribute panel (e.g. Might ATK %, Fortitude HP %, Fortune Gold/EXP %). Levels
  gate Adventure (item 5).
- Squire's Orders: a one-time chain of about 30 steps (buy ATK, summon a weapon, equip a skill, log tasks,
  win the Squire trial …) that introduces each system as it opens, pays Stars and Scrolls, and ends around
  Banneret.
- **Done when** both are saved and shown on the Hero tab, tests cover EXP, points and the chain, the year sim
  still paces the ranks, and DESIGN describes both.

### 5. Adventure (daily dungeons)
- An Adventure page opening around Sergeant, with dungeons gated by hero level: Ingot Mine (Ingots) first,
  then a Scroll Archive (Scrolls) and a Boss Rush (Stars). Each has floors that get harder; the deepest
  floor cleared sets the payout.
- One free key per dungeon a day; the daily goal chest gives extra keys, so tasks stay the fast lane.
- Short timed runs in the battle view.
- **Done when** each dungeon is playable with a screenshot, keys and floors are saved and tested, and the
  year sim runs dungeons daily and still paces to ~1 year.

### 6. Rally and deepest-stage rewards
- Logging a Big task starts a **Rally**: an hour of double gold and EXP (in place of the genre's ad boosts).
  Another Big task extends it rather than stacking.
- Offline earnings come from the deepest stage cleared, not the current one, and a stage gold multiplier
  steps up every 10 stages, so pushing deeper pays even when you farm lower.
- **Done when** both are in with tests and the year sim still paces to ~1 year.

### 7. Stage road: waves, boss ramp and a breather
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

### 8. Stage rewards: per-wave gold, per-kill materials, gear drops
- Gold (and EXP, item 4) is a fixed budget per wave, split among its enemies, so clear speed is what matters.
- Materials (Ingots now; more as systems arrive) roll per kill, so bigger waves pay more of them.
- **Low-grade gear drops** from kills: a small chance, a fixed grade per stage that rises up to a ceiling
  (about Steel), weapons on most stages and accessories on every 5th. A trickle that never replaces Star
  summons, so tasks stay the fast lane.
- The deepest-stage idle income and Stage Gold ladder are item 6.
- **Done when** rewards follow the split, drops land in the bag with a toast, tests cover both, and the year
  sim still paces.

### 9. Skill loadouts and the "what's holding you back" hint
- Two saved skill loadouts, Farming and Bosses. Boss fights and promotion trials switch to Bosses on their
  own.
- The Promotion page names what's holding you back, in this order: a trial waiting, then the loadout, then
  the upgrade furthest behind (gear, training, Techniques), then farming.
- **Done when** both are in with tests and a screenshot of the hint.

### 10. Orders (the class ladder)
The genre's first big goal: a second permanent ATK/HP multiplier on top of promotions.
- Opens at Templar (days 33–42), starting the mid game. An Orders banner paid with **Stars** (shared with
  gear summons, so the player chooses), with summon levels and pity like the other banners.
- About 12–15 Order ranks with original names. Merge 5 → 1 of the next rank, enhance with Ingots. The
  equipped Order multiplies ATK and HP; owned ones add a little, like gear.
- A crest for each Order on the Hero tab; maybe a tabard color on the knight.
- **Done when** the design is in SKILLS_AND_PROMOTIONS, banner, merge and enhance work with tests, and the
  re-tuned year sim shows the ranks on the same days and Orders climbing all year.

### 11. Smart Today list: the rest
- Time-of-day sorting ("Let the dogs out" first in the morning), learned from when tasks get checked.
- Export the journal to a file (today it's clipboard copy/restore).
- **Done when** both are in, with tests.

### 12. Home-screen widget
Check off tasks without opening the app. Needs native Android work in `native/android-notify`, so it ships
as a new APK (raise `base` in `build.json`).

## Later
- Progression pass, after items 4–10, roughly in the order they open:
  - **Land relics** (from Templar–Warden): each land's boss drops blueprints for that land's relic, a passive
    stat crafted and levelled without failure odds. Pairs with item 2.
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
- The year table in SKILLS_AND_PROMOTIONS is out of date: seed 1 now reaches Ashen Knight on day 215
  (table: 179–190), Grave Knight 260 (218–234) and Abyssal Knight 293 (303–309). It predates the stage bar
  work (same results before it). Re-run `/sim-year` on 3 seeds and update the table, or re-tune.

## Recently done
- Stage bar, Challenge Boss button (auto-boss now off by default), region map with a banner per land and
  free travel between reached stages, named areas and zones.
- Development workflow: a short CLAUDE.md, WORKFLOW.md, chat shortcuts, review and balance helpers,
  screenshot tooling in `tools/dev`.
- In-app updates with Stable/Test channels; game-pack updates without reinstalling, with rollback.
- Medieval menu kit, readable fonts, 8 lands with ambient particles and tinted enemies.
- Sound and music; daily reminders; streak outfits.
- Late gear grades with awakening; skill fusion; skills, Techniques and promotions with a 1-year pace.

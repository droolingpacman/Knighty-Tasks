# Gear, Progression & Customization Design

How the knight gets stronger, and how they get *your* look. These are the genre's familiar mechanics
(summon → merge → enhance → equip, gold growth stats, costumes) with original names, numbers and art.
All numbers live in `scripts/systems/balance.gd` so they're easy to tune.

---

## 1. Currencies: who pays for what

| Currency | Source | Spent on |
|---|---|---|
| 🪙 **Gold** | Killing enemies and the chest ending each run (also earned offline), the daily chest | **Growth stats** (ATK, HP, Regen, Crit, Crit DMG, Attack Speed) |
| ⭐ **Stars** | *Personal* tasks, chapter clears, the daily chest, Vesper's Favors | **Summoning** gear |
| ⛓️ **Ingots** | *Chores* tasks, boss first-clears, the daily chest | **Enhancing** gear |
| 💎 **Crystals** | *Health* tasks | **Training**, the Body drills (ATK, crit damage, Gold and EXP) |
| ❤️ **Hearts** | *Care* tasks | **Training**, the Heart drills (HP, healing, boss damage) |
| 📜 **Scrolls** | *Work* tasks, chapter clears, Vesper's Favors | **Skill summons** and **Techniques** (see [SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md)) |

The idle half (Gold) gives slow, steady growth. The real-life half (tasks) pays for the big jumps.

---

## 2. Gear

### Slots
| Slot | Equipped effect | Owned effect (always on, for every item you own) |
|---|---|---|
| ⚔️ Weapon | ATK % | ATK % (¼ of equipped) |
| 🧥 Armor | HP % | HP % (¼) |
| 💍 Ring | Crit DMG % | Crit DMG % (¼) |
| 📿 Amulet | Gold Find % | Gold Find % (¼) |

**Owned effects** make collecting matter: every item you've ever unlocked keeps giving a small bonus, even
in your bag.

### Grades and tiers
Ten grades, each with four tiers (★1 → ★4), for **40 ranks per slot**:

| Grade | Color | Weapons, ★1 to ★4 | Weapon first equipped* |
|---|---|---|---|
| Rusted | grey | Shortsword, Hatchet, Spiked Club, Pitchfork | day 1 |
| Iron | green | Arming Sword, Mace, War Axe, Halberd | day 1 |
| Steel | blue | Longsword, Rapier, Warhammer, Partisan | days 1–10 |
| Moonsteel | purple | Katana, Naginata, Crescent Axe, Ringblade | days 2–13 |
| Ashen | orange | Emberblade, Censer, Greataxe, Flamberge | about day 26 |
| Abyssal | crimson | Voidglass Edge, Trident, Thornmaul, Twinfang | about day 75 |
| Hallowed | pale gold | Greatsword, Morningstar, Crozier, Lance | about day 150 |
| Eclipsed | teal | Reaver, Kris, Orbstaff, Harvester | about day 255 |
| Primordial | magenta | Worldcleaver, Starhammer, Riftspear, Genesis Axe | about day 320 |
| Wyrmforged | acid lime | Fang, Jawbone, Wingblade, Dragonbreath | about day 350 |

\* From `tests/sim_year.gd`: a simulated year of steady task logging, 20 seeds, counting drops and merges.

The grade name doubles as the item's material (Moonsteel Katana). The last four grades exist so the year never runs out of
new gear to chase.

Every weapon rank is a **different kind of weapon** with its own name and look, and every grade has its own armor. Both
show on the knight, so upgrading is visible. The icons match what he wears. Rings and amulets have a look per grade. How they look
is in [Weapons](WEAPONS.md) and [The knight](KNIGHT.md#the-armors). A grade is added with [`/new-grade`](WORKFLOW.md#chat-shortcuts).

### Getting gear: the Shop
- The **Shop**, entered from [the camp](CAMP.md), sells summons over the counter of its keeper, [Vesper](VESPER.md):
  the three gear banners below, and the Skills banner.
- **One free pull a day**, on any one banner (`Shop.pull_free`). It counts toward the summon level and pity like
  any other, and comes back at midnight.
- Pay **1 Star per pull** (×1, ×10 or ×30 at once). Each slot type has its own banner: Weapons, Armor,
  Accessories.
- **Summon level** (1–11) goes up as you pull on a banner (50, 150, 300 … 2,490 pulls). Each level has its own
  odds table (`Balance.GRADE_ODDS`), and the late grades only appear at higher levels:

| Level | Rusted | Iron | Steel | Moonsteel | Ashen | Abyssal | Hallowed | Eclipsed | Primordial | Wyrmforged |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 80% | 17% | 2.7% | 0.27% | 0.03% | — | — | — | — | — |
| 4 | 58% | 28% | 11% | 2.5% | 0.45% | 0.06% | 0.005% | — | — | — |
| 7 | 46% | 32% | 16% | 5% | 1.1% | 0.2% | 0.04% | 0.005% | 0.0005% | — |
| 10 | 40% | 33% | 18% | 7% | 1.7% | 0.3% | 0.1% | 0.02% | 0.003% | — |
| 11 | 39% | 33% | 18.5% | 7.4% | 1.85% | 0.33% | 0.12% | 0.025% | 0.005% | 0.001% |

- **Pity:** if 100 pulls in a row give nothing of the banner's pity grade or better, the next pull is
  guaranteed it. The pity grade rises with summon level: Moonsteel (levels 1–2), Ashen (3–4), Abyssal (5–6),
  Hallowed (7–8), Eclipsed (9), Primordial (10), Wyrmforged (11). Each banner shows "<grade>+ in N", and its
  **Odds** button lists the odds at this summon level and the next.
- Tier odds within a grade: ★1 50%, ★2 30%, ★3 15%, ★4 5%.

### Improving gear
- **Merge:** 5 copies of an item → 1 copy of the next rank (★4 Steel → ★1 Moonsteel). A *Merge All* button does
  every possible merge.
- **Enhance:** spend Ingots to level an item up. Each level adds +10% to both its equipped and owned
  effect. Max level rises with grade (Rusted 10 … Wyrmforged 100).
- **Awaken** (✦, up to 5): spend spare copies of an item (1, then 2, 3, 4, 5) to make it **+25% stronger**
  and raise its max level by 5. It's the use for copies you can't merge yet: late-game merging takes
  months, so awakening the item you're wearing keeps it growing in between.
- Item strength grows 30% per rank up to ★4 Abyssal, then a gentler 15% per rank through Wyrmforged, so the
  last grades stay a slow climb instead of instantly doubling your power.
- **Equip:** one item per slot. New gear auto-equips if it's better than what you're wearing (can be
  turned off).

---

## 3. Growth stats (Gold)

| Stat | Per level | Cap |
|---|---|---|
| ATK | +4 base ATK | — |
| HP | +20 base HP | — |
| HP Regen | +1 HP/sec | — |
| Crit Rate | +0.1% | 50% |
| Crit DMG | +1% | — |
| Attack Speed | +0.5% | +150% |

Costs grow exponentially per level, so levels get gradually more expensive. On the Self tab each row has
the stat's icon and previews the hero's real stat before and after the purchase (for example
`2.14K → 2.99K`), at the x1 / x10 / x100 amount picked beside the two-column stat summary. When a step is
too small to change the rounded number, the row shows the gain as a percentage instead.

### Training (Self › Training)
Six drills, paid with what real tasks earn and nothing else:

| Body, with Crystals (Health tasks) | Heart, with Hearts (Care tasks) |
|---|---|
| **Power:** ATK | **Vitality:** HP |
| **Precision:** crit damage | **Recovery:** healing: regen, and every heal of his skills |
| **Endurance:** Gold and EXP | **Courage:** damage to bosses and Trial monsters |

Each level multiplies its stat by 1.01, and every tenth level by another 1.02, on top of everything else he has (`Balance.TRAINING_PCT`, `TRAINING_STEP_PCT`).
So a workout or a walk with the dog adds as much to his strength in December as in January. The price rises to what a Big task pays on a full streak
and stays there (`Balance.TRAINING_COST`), so a Big task always buys at least a level. There is no highest level.

**Final stat formula:**
`ATK = (10 + growth ATK) × (1 + weapon % + owned ATK % + skills' owned % + Might %) × Power × Sharpened Edge
× rank multiplier`. HP works the same way (armor, Fortitude, Vitality and Iron Hide).

---

## 4. Battle loop

- Chapters of **10 stages**. Each chapter is a named area of its land and each stage a zone in it, so stage
  6-3 is "Rotwood Hollow III".
- The **stage plate** at the top middle of the battle shows the stage number, the area and zone, the lap's progress
  (`StageBar`: a notch lights up for each wave cleared, and the chest at the end opens with the real one) and the boss button (crossed swords).
- **Laps:** a stage is played in laps of **ten waves**. After the last one the road brings a large
  treasure chest into view, its front turned toward the knight, and he opens it for 2 waves' worth of Gold and EXP (`Balance.CHEST_WAVES`). The
  screen then fades to black and a new lap starts at full HP; skill cooldowns and buffs carry over. Falling to a wave costs time, not
  the lap: he gets up at full HP in front of the ones still standing. A boss or a Trial leaves the lap where it was, but a lost boss
  that came by itself wants a new chest first.
- **Waves:** every wave of a stage has the same number of enemies (`Balance.WAVE_SIZES`, `WAVE_ROUND`): 1 to 3 on stages 1–10, 3 or 4 to stage 30, 5 to 60,
  6 to 8 to 100, 10 to 120, 12 to 16 to 150, and from there on anywhere from 6 to 18, a few stages on each size. Health, blows, Gold and EXP belong to
  the whole wave (`Balance.wave_hp`, `wave_atk`, `wave_pay`) and are shared among its enemies. So on the same stage a small wave has tough enemies that
  hit hard, and a big one is a crowd to cut through. A lap takes about 2 minutes in the first weeks, and from the second month on
  30 seconds to a minute, longest where the waves are biggest.
- Tap **Challenge** on the stage plate to fight the stage's boss at any time. The lap under way ends in a
  quick fade and the boss comes at once, with **30 seconds** to beat it ([below](#boss-fights)).
  Until you tap, the knight keeps farming laps. With *Challenge bosses automatically* (Settings, off by
  default) the boss also comes by itself after a lap's chest, and after a loss it comes again after
  the next chest.
- Win: a fade into the next stage, plus first-clear rewards the first time (below). Boss fights have no chest.
- Lose (timer runs out or the knight falls): a fade back into the same stage's laps; challenge again
  whenever you like.
- **Region map** (tap the stage plate): a banner for each land, cut from its background, with locked lands
  dimmed until their first stage is reached. Tap a land for its stages and tap a stage to go there: any
  cleared stage and the next one. Moving starts the stage afresh; travel waits while a promotion Trial is on.
- Enemy HP grows ~35% per stage early, settling to ~11% per stage late; damage grows more slowly; gold 9%.
  Bosses have [many times that](#boss-fights).
- First clear of a boss: a few Ingots. At a chapter's end, also 5 Stars and 3 Scrolls.
- **Promotion Trials:** once you reach a rank's stage, beat its monster to be promoted (big permanent
  ATK/HP multiplier). See [SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md).

### Pacing: a ~1 year slow burn
`tests/sim_year.gd` simulates a year of play with typical task rewards. The ranks spread over the whole
year, with Deathless in its last quarter and the last ranks beyond it. Details and results are in
[SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md#5-the-1-year-pace).
- **Offline earnings:** when you return, a [sack over the battle](MENUS.md#pages) holds the Gold and EXP you'd have earned on your current stage
  while you were away (`Offline`; whether the phone closed the game or kept it frozen in the background,
  and only for absences over a minute), the laps' chests included. Nothing is paid before the tap: it waits in the save, and another absence adds to it, up to 8 hours in all (12 with the Nightwarden and Champion ranks). It's worked out rather than played (`Combat.farm_rate`), within about a quarter of live laps all year with a Farming set from Equip best,
  and the year sim prints both.

---

### Boss fights
Bosses and [Trial monsters](SKILLS_AND_PROMOTIONS.md#3-promotions-self--promotion) fight by the same rules:
- **The bar** (`BossBar`) sits under the stage plate: the name, the health in layers, how many are left, and a timer that turns red for its last 8 seconds.
  Each layer has its own color, and the next one shows under it as it empties. There are 2 layers at first and 10 late in the year
  (`Balance.BOSS_LAYERS`). They only show the health; the total is the same.
  A Trial monster's bar has [a frame of its own](ART_DIRECTION.md#trial-monsters).
- **Health and blows:** a boss has 6 times the enemy health of its stage up to stage 90, climbing to 100 times by stage 240, while its blows soften from 1.8 times to just under 1 (`Balance.BOSS_HP`,
  `BOSS_ATK`). So early bosses are over quickly, and late ones are a race against the clock.
- **The special** is every third blow (a Trial monster's second of every three): 1.4 times as hard, where the others are 0.8, so the damage evens out. The boss winds it up for 1.2 seconds
  (`Combat.SPECIAL_WINDUP`): it rears up and glows while a ring closes on it, and the blow falls as the ring shuts.
- **Breaking it:** a big hit, a stun or a parry in that time ([which skills](SKILLS_AND_PROMOTIONS.md#1-skills)) takes the special away. The boss staggers for 1.5 seconds: it doesn't strike, and takes 30% more damage.
- **Trial monsters** also have an entrance and [a second phase](SKILLS_AND_PROMOTIONS.md#3-promotions-self--promotion).
- **The throw:** a special that lands throws the knight back, a push from early bosses and about two steps later (`Balance.BOSS_THROW`). He loses the swing under way and runs in again, which takes
  about half a second; Lunge, Breakthrough and Cinder Step bring him back at once.

## 5. Character customization

Hair, armor, cape and keepsake combine freely, and each can change color ([how he's built](KNIGHT.md#the-rig)). Picked on
Self › Look ([the page](MENUS.md#the-look-page)).

| Option | Choices |
|---|---|
| Armor shown | Match equipped (the default), Own coat, or any armor grade you own. Looks only: the equipped armor still gives the stats |
| Hair style | Spiky, Swept, Long tied, Cropped |
| Hair color | Ink, Ash white, Crimson, Raven blue, Copper, Silver |
| Skin tone | 5 tones |
| Eye color | Steel, Amber, Cyan, Crimson, Violet |
| Coat color | Black, Ash grey, Midnight blue, Blood red, Forest, Bone white (offered while he wears his own coat) |
| Cape | Crimson, Ash, Royal blue, Gold, None (no cape), Armor's own (the default in a new game). "Armor's own" shows the [scarf and cape each armor comes with](KNIGHT.md#the-armors); his own coat has none and shows Crimson |
| Show shoulder armor | On / Off (on his own coat; its color follows your Armor grade; off, it takes the coat's color) |

### Keepsakes (earned by logging, never bought)
Headgear and capes unlocked by your **best logging streak** (days in a row with at least one task logged)
or by **tasks logged overall**. Pick one on Self › Look (`Outfits` in the code). They are single pieces worn with everything else, not whole outfits, so the game
doesn't call them that. A banner announces each new one, and each shows its own progress on the Look page. Hoods and helms replace the hair, the mask and the crown go over it, and mantles take the
cape's place in their own color, even with the cape set to None. The armor always stays.

| Piece | Earned by | Look |
|---|---|---|
| Wayfarer's Hood | 3-day logging streak | brown leather cowl |
| Squire's Helm | 50 tasks logged | iron nasal helm |
| Ashen Hood | 30-day logging streak | ash-grey cowl with an ember trim |
| Bone Mask | 250 tasks logged | skull mask over the face |
| Crimson Mantle | 60-day logging streak | long crimson cape, gold clasp |
| Grave Crown | 1,000 tasks logged | tarnished crown, green gem |
| Voidwalker Shroud | 180-day logging streak | violet-lit hood and cape |
| Legend's Helm | 365-day logging streak | plumed gold great helm and cape |

Streaks count your **best ever** run, so a missed day never takes one away.

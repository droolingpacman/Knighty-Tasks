# Gear, Progression & Customization Design

How the knight gets stronger, and how they get *your* look. These are the genre's familiar mechanics
(summon → merge → enhance → equip, gold growth stats, costumes) with original names, numbers and art.
All numbers live in `scripts/systems/balance.gd` so they're easy to tune.

---

## 1. Currencies: who pays for what

| Currency | Source | Spent on |
|---|---|---|
| 🪙 **Gold** | Killing enemies and the chest ending each run (also earned offline), the daily chest | **Growth stats** (ATK, HP, Regen, Crit, Crit DMG, Attack Speed) |
| ⭐ **Stars** | *Personal* tasks, chapter clears, the daily chest, Squire's Errands | **Summoning** gear |
| ⛓️ **Ingots** | *Chores* tasks, boss first-clears, the daily chest | **Enhancing** gear |
| 💎 **Crystals** | *Health* tasks | **Power training** (ATK %) |
| ❤️ **Hearts** | *Care* tasks | **Vitality training** (HP %, Regen) |
| 📜 **Scrolls** | *Work* tasks, chapter clears, Squire's Errands | **Skill summons** and **Techniques** (see [SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md)) |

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
Nine grades, each with four tiers (★1 → ★4), for **36 ranks per slot**:

| Grade | Color | Weapons, ★1 to ★4 | Weapon first equipped* |
|---|---|---|---|
| Rusted | grey | Shortsword, Hatchet, Spiked Club, Pitchfork | day 1 |
| Iron | green | Arming Sword, Mace, War Axe, Halberd | day 1 |
| Steel | blue | Longsword, Rapier, Warhammer, Partisan | days 1–9 |
| Moonsteel | purple | Katana, Naginata, Crescent Axe, Ringblade | days 8–14 |
| Ashen | orange | Runeblade, Censer, Greataxe, Flamberge | days 24–34 |
| Abyssal | crimson | Voidglass Edge, Trident, Thornmaul, Twinfang | days 68–78 |
| Hallowed | pale gold | Greatsword, Morningstar, Crozier, Lance | days 113–165 |
| Eclipsed | teal | Reaver, Kris, Orbstaff, Harvester | days 266–276 |
| Primordial | magenta | Worldcleaver, Starhammer, Riftspear, Genesis Axe | days 333–340 |

\* From `tests/sim_year.gd`: a simulated year of steady task logging, seeds 1–4, counting drops and merges.

The grade name doubles as the item's material (Moonsteel Katana). The last three grades exist so the year never runs out of
new gear to chase.

Every weapon rank is a **different kind of weapon** with its own name and look, in its grade's material and colors, and every
grade has its own armor. Four star weapons give off particles, and the pointed ones (Pitchfork, Rapier,
Partisan, Trident, Lance, Riftspear) thrust instead of slashing (same timing and damage). Both show on the knight and match their icons, so upgrading is visible. Rings and amulets share
a look per grade.

### Getting gear: the Shop
- The **Shop** tab sells summons over the counter of its keeper, [Vesper](VESPER.md):
  the three gear banners below, and the Skills banner.
- **One free pull a day**, on any one banner (`Shop.pull_free`). It counts toward the summon level and pity like
  any other, and comes back at midnight.
- Pay **1 Star per pull** (×1, ×10 or ×30 at once). Each slot type has its own banner: Weapons, Armor,
  Accessories.
- **Summon level** (1–10) goes up as you pull on a banner (50, 150, 300 … 2,250 pulls). Each level has its own
  odds table (`Balance.GRADE_ODDS`), and the late grades only appear at higher levels:

| Level | Rusted | Iron | Steel | Moonsteel | Ashen | Abyssal | Hallowed | Eclipsed | Primordial |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 80% | 17% | 2.7% | 0.27% | 0.03% | — | — | — | — |
| 4 | 58% | 28% | 11% | 2.5% | 0.45% | 0.06% | 0.005% | — | — |
| 7 | 46% | 32% | 16% | 5% | 1.1% | 0.2% | 0.04% | 0.005% | 0.0005% |
| 10 | 40% | 33% | 18% | 7% | 1.7% | 0.3% | 0.1% | 0.02% | 0.003% |

- **Pity:** if 100 pulls in a row give nothing of the banner's pity grade or better, the next pull is
  guaranteed it. The pity grade rises with summon level: Moonsteel (levels 1–2), Ashen (3–4), Abyssal (5–6),
  Hallowed (7–8), Eclipsed (9), Primordial (10). Each banner shows "<grade>+ in N", and its
  **Odds** button lists the odds at this summon level and the next.
- Tier odds within a grade: ★1 50%, ★2 30%, ★3 15%, ★4 5%.

### Improving gear
- **Merge:** 5 copies of an item → 1 copy of the next rank (★4 Steel → ★1 Moonsteel). A *Merge All* button does
  every possible merge.
- **Enhance:** spend Ingots to level an item up. Each level adds +10% to both its equipped and owned
  effect. Max level rises with grade (Rusted 10 … Primordial 90).
- **Awaken** (✦, up to 5): spend spare copies of an item (1, then 2, 3, 4, 5) to make it **+25% stronger**
  and raise its max level by 5. It's the use for copies you can't merge yet: late-game merging takes
  months, so awakening the item you're wearing keeps it growing in between.
- Item strength grows 30% per rank up to ★4 Abyssal, then a gentler 15% per rank through Primordial, so the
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

**Training** (task resources) multiplies everything: Power training (Crystals) is +5% ATK per level, and
Vitality training (Hearts) is +5% HP and Regen per level.

**Final stat formula:**
`ATK = (10 + growth ATK) × (1 + weapon % + owned ATK % + training % + Technique % + skills' owned % + Might %)
× rank multiplier`. HP works the same way (armor, Vitality training, Techniques and Fortitude).

---

## 4. Battle loop

- Chapters of **10 stages**. Each chapter is a named area of its land and each stage a zone in it, so stage
  6-3 is "Rotwood Hollow III".
- The **stage plate** at the top middle of the battle shows the stage number, the area and zone, and
  the boss button (crossed swords).
- **Runs:** a stage is played in runs of **10 enemies**. After the last one the road brings a large
  treasure chest into view, its front turned toward the knight, and he opens it for 2 kills' worth of Gold and EXP (`Balance.CHEST_KILLS`). The
  screen then fades to black and the run starts again at full HP; skill cooldowns and buffs carry over.
- Tap **Challenge** on the stage plate to fight the stage's boss at any time. The run under way ends in a
  quick fade and the boss comes at once, with a **30-second timer** counting down on the same button.
  Until you tap, the knight keeps farming runs. With *Challenge bosses automatically* (Settings, off by
  default) the boss also comes by itself after a full run's chest, and after a loss it comes again after
  another full run.
- Win: a fade into the next stage, plus first-clear rewards the first time (below). Boss fights have no chest.
- Lose (timer runs out or the knight falls): a fade back into the same stage's runs; challenge again
  whenever you like.
- **Region map** (tap the stage plate): a banner for each land, cut from its background, with locked lands
  dimmed until their first stage is reached. Tap a land for its stages and tap a stage to go there: any
  cleared stage and the next one. Moving starts the stage afresh; travel waits while a promotion Trial is on.
- Enemy HP grows ~35% per stage early, settling to ~7% per stage late; damage grows more slowly; gold 9%.
  Bosses have 6× HP.
- First clear of a boss: a few Ingots. At a chapter's end, also 5 Stars and 3 Scrolls.
- **Promotion Trials:** once you reach a rank's stage, duel a rival knight to be promoted (big permanent
  ATK/HP multiplier). See [SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md).

### Pacing: a ~1 year slow burn
`tests/sim_year.gd` simulates a year of play with typical task rewards. The ranks spread over the whole
year, with Grave Knight in its last quarter and the last ranks beyond it. Details and results are in
[SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md#5-the-1-year-pace).
- **Offline earnings:** when you return you get the Gold and EXP you'd have earned on your current stage
  while you were away (`Offline`; whether the phone closed the game or kept it frozen in the background,
  and only for absences over a minute), run chests included (`Combat.farm_rate`) (up to 8 hours, 12 with the Warden and Champion ranks).

---

## 5. Character customization

The knight is a stack of layers, each storing a **material** per pixel ([How the art is
made](ART_DIRECTION.md#how-the-art-is-made)), so hair, armor, cape and outfit combine freely and each can change color
without redrawing the animations. A recolor moves the drawn shades of a material together, so the shading
survives (`HeroLook.shift`).

| Option | Choices (first pass) |
|---|---|
| Armor shown | Match equipped (the default), Own coat, or any armor grade you own. Looks only: the equipped armor still gives the stats |
| Hair style | Spiky, Swept, Long tied, Cropped |
| Hair color | Ink, Ash white, Crimson, Raven blue, Copper, Silver |
| Skin tone | 5 tones |
| Eye color | Steel, Amber, Cyan, Crimson, Violet |
| Coat color | Black, Ash grey, Midnight blue, Blood red, Forest, Bone white (offered while he wears his own coat) |
| Cape | Crimson, Ash, Royal blue, Gold, None (no cape), Armor's own. The color shows on every armor, and his collar and trim follow it. Moonsteel, Abyssal and Primordial were drawn with capes of their own, which "Armor's own" shows; other armors show Crimson then |
| Show shoulder armor | On / Off (on his own coat; its color follows your Armor grade; off, it takes the coat's color) |

**Gear shows on the character:** he holds the equipped weapon, the attack's slash arc takes
its grade's glow color, and he wears the equipped armor unless the Look tab says otherwise.

### Outfits (earned by logging, never bought)
Headgear and capes unlocked by your **best logging streak** (days in a row with at least one task logged)
or by **tasks logged overall**. Pick one on Self › Look. A banner announces each new one, and the Look page
shows progress toward the next. Hoods and helms replace the hair, the mask and the crown go over it, and mantles take the
cape's place in their own color, even with the cape set to None. The armor always stays.

| Outfit | Earned by | Look |
|---|---|---|
| Wayfarer's Hood | 3-day logging streak | brown leather cowl |
| Squire's Helm | 50 tasks logged | iron nasal helm |
| Ashen Hood | 30-day logging streak | ash-grey cowl with an ember trim |
| Bone Mask | 250 tasks logged | skull mask over the face |
| Crimson Mantle | 60-day logging streak | long crimson cape, gold clasp |
| Grave Crown | 1,000 tasks logged | tarnished crown, green gem |
| Voidwalker Shroud | 180-day logging streak | violet-lit hood and cape |
| Legend's Helm | 365-day logging streak | plumed gold great helm and cape |

Streaks count your **best ever** run, so a missed day never takes an outfit away.

---

## 6. What's built vs later

| Built in this pass | Later |
|---|---|
| Growth stats, summon, merge, enhance, equip, owned effects | Companions / pets |
| Combat, stages, bosses, offline Gold and EXP | More outfits (seasonal, milestone) |
| Hero recolorable by material, a blade glow per weapon grade, 4 hair styles, 8 outfits earned | |
| Appearance editor, Training upgrades | |
| Skills, Techniques, Promotions ([details](SKILLS_AND_PROMOTIONS.md)) | |

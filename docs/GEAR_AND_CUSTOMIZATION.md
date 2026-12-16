# Gear, Progression & Customization Design

How the knight gets stronger, and how they get *your* look. These are the genre's familiar mechanics
(summon → merge → enhance → equip, gold growth stats, costumes) with our own names, numbers and art.
All numbers live in `scripts/systems/balance.gd` so they're easy to tune once we play-test.

---

## 1. Currencies: who pays for what

| Currency | Source | Spent on |
|---|---|---|
| 🪙 **Gold** | Killing enemies (also earned offline) | **Growth stats** (ATK, HP, Regen, Crit, Crit DMG, Attack Speed) |
| ⭐ **Stars** | *Personal* tasks, chapter clears | **Summoning** gear |
| ⛓️ **Ingots** | *Chores* tasks, boss first-clears | **Enhancing** gear |
| 💎 **Crystals** | *Health* tasks | **Power training** (ATK %) |
| ❤️ **Hearts** | *Care* tasks | **Vitality training** (HP %, Regen) |
| 📜 **Scrolls** | *Work* tasks, chapter clears | **Skill summons** and **Techniques** (see [SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md)) |

The chores resource was "Gold" in the first plan. It's now **Ingots** (iron bars) so it isn't confused with
the gold coins enemies drop.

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
Six grades, each with four tiers (★1 → ★4), for **24 ranks per slot**:

| Grade | Color | Example weapon |
|---|---|---|
| Rusted | grey | Rusted Shortsword |
| Iron | green | Iron Arming Sword |
| Steel | blue | Steel Longsword |
| Moonsteel | purple | Moonsteel Katana |
| Ashen | orange | Ashen Runeblade |
| Abyssal | crimson | Abyssal Voidglass Edge |

The grade name doubles as the item's material (decided Dec 16: gritty names over Common…Mythic).

Each grade has its **own weapon look** in battle (shape + blade glow color), so upgrading is visible.

### Getting gear: Summon
- Pay **1 Star per pull** (×1, ×10 or ×30 at once). Each slot type has its own banner: Weapons, Armor,
  Accessories.
- **Summon level** (1–10) goes up as you pull on a banner, which improves the odds of higher grades.
- **Pity:** if 100 pulls in a row give nothing Moonsteel or better, the next pull is guaranteed Moonsteel+.
- Tier odds within a grade: ★1 50%, ★2 30%, ★3 15%, ★4 5%.

### Improving gear
- **Merge:** 5 copies of an item → 1 copy of the next rank (★4 Steel → ★1 Moonsteel). A *Merge All* button does
  every possible merge.
- **Enhance:** spend Ingots to level an item up. Each level adds +10% to both its equipped and owned
  effect. Max level rises with grade (Rusted 10 … Abyssal 60).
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

Costs grow exponentially per level, so levels get gradually more expensive.

**Training** (task resources) multiplies everything: Power training (Crystals) is +2% ATK per level, and
Vitality training (Hearts) is +2% HP and +1% Regen per level.

**Final stat formula:**
`ATK = (10 + growth ATK) × (1 + weapon % + owned ATK % + training %)`. HP works the same way.

---

## 4. Battle loop

- Chapters of **10 stages**. Each stage: defeat **10 enemies**, then a **boss** appears with a **30-second
  timer**.
- Win: advance to the next stage, plus first-clear rewards (Stars, Ingots).
- Lose (timer runs out or the knight falls): stay on the stage and keep farming, then retry the boss
  automatically or with a tap.
- Enemy HP grows ~35% per stage early, settling to ~7% per stage late; damage grows more slowly; gold 9%.
  Bosses have 6× HP.
- First clear of a boss: a few Ingots. At a chapter's end, also 5 Stars and 3 Scrolls.
- **Promotion Trials:** once you reach a rank's stage, duel a rival knight to be promoted (big permanent
  ATK/HP multiplier). See [SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md).

### Pacing (decided Dec 16: "~1 year slow burn", replaces "slower")
`tests/sim_year.gd` simulates a year of play with typical task rewards. The ranks spread over the whole
year, with Voidbound and Legend beyond it. Details and results are in
[SKILLS_AND_PROMOTIONS.md](SKILLS_AND_PROMOTIONS.md#4-the-1-year-pace).
- **Offline earnings:** when you return you get the gold you'd have earned on your current stage while you
  were away (up to 8 hours, 12 with the Warden and Champion ranks).

---

## 5. Character customization

The knight is drawn in **layers** (legs, coat, head, hair, scarf, shoulder armor, weapon), and each layer
is **palette-swappable**. Any piece can change shape or color without redrawing the animations.

| Option | Choices (first pass) |
|---|---|
| Hair style | Spiky, Swept, Long tied, Hooded |
| Hair color | Ink, Ash white, Crimson, Raven blue, Copper, Silver |
| Skin tone | 5 tones |
| Eye color | Steel, Amber, Cyan, Crimson, Violet |
| Coat color | Black, Ash grey, Midnight blue, Blood red, Forest, Bone white |
| Scarf | Crimson, Ash, Royal blue, Gold, None |
| Show shoulder armor | On / Off (its look follows your Armor grade) |

**Gear shows on the character:** the weapon's shape and glow follow the equipped weapon's grade, and the
shoulder plate follows armor grade. Later: unlockable outfits from streaks and milestones (e.g. "30-day
streak: Ashen Hood").

---

## 6. What's built vs later

| Built in this pass | Later |
|---|---|
| Growth stats, summon, merge, enhance, equip, owned effects | Companions / pets |
| Combat, stages, bosses, offline gold | Unlockable outfits from task streaks |
| Layered, recolorable hero + 6 weapon looks | |
| Appearance editor, Training upgrades | |
| Skills, Techniques, Promotions ([details](SKILLS_AND_PROMOTIONS.md)) | |

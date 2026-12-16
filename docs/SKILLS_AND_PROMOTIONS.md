# Skills, Techniques & Promotions (and the 1-year pace)

Three power sources on top of gear and growth stats. Skills and Techniques are paid with **Scrolls**
(from *Work* tasks). Promotions are earned in battle. All numbers live in
`scripts/systems/skill_db.gd`, `techniques.gd`, `promotion.gd` and `balance.gd`.

Decided Dec 16: get skills **both ways** (summon + a Scroll-bought passive tree), **promotions with
skills**, a **~1 year** slow burn, and **auto-cast** skills.

---

## 1. Skills

**Getting them:** the **Skills banner** on the Summon tab, 2 Scrolls a pull. It uses the same grade odds,
banner levels and Moonsteel+ pity as the gear banners. A new game starts with *Lunge*.

**Levelling:** duplicate copies level a skill up: `1 + level/2` copies per level, up to Lv 30. Each level
adds +10% of the base damage/heal (+4% for buffs).

**Owned effect:** like gear, every skill you own adds ATK % (0.5% per level for Rusted, doubling each grade
up to 16% per level for Abyssal), equipped or not.

**Auto-cast:** equipped skills fire on their own when off cooldown and an enemy is in reach. Cooldowns keep
ticking while the knight walks. *Second Wind* waits until HP is under 60%. Recasting a buff refreshes it.

| Grade | Skill | Kind | Base effect | Cooldown |
|---|---|---|---|---|
| Rusted | Cleave | Hits every enemy | 220% ATK | 7s |
| Rusted | Lunge | Single hit | 380% ATK | 8s |
| Iron | Second Wind | Heal | 25% max HP | 14s |
| Iron | Whirlwind | 4 hits | 160% ATK each | 10s |
| Steel | Battle Cry | Buff | +40% ATK for 8s | 20s |
| Steel | Rend | Single hit | 900% ATK | 12s |
| Moonsteel | Moonlit Flurry | 7 hits | 260% ATK each | 14s |
| Moonsteel | Frenzy | Buff | +50% attack speed for 10s | 24s |
| Ashen | Ember Wave | Hits every enemy | 1600% ATK | 15s |
| Ashen | Bloodrite | Buff | +30% crit chance for 9s | 26s |
| Abyssal | Void Rend | 2 hits | 3200% ATK each | 22s |
| Abyssal | Abyssal Pact | Buff | +120% ATK for 12s | 34s |

**Slots:** 1 to start, then more with promotions (Squire, Sergeant, Knight-Errant, Templar, Warlord: 6 max).

**In battle:** the skill's name floats up in its grade color and an effect plays: a slash arc on the
target, a burst ring, or a rising aura under the knight while a buff lasts. Skill damage numbers are cyan.

## 2. Techniques (Skills › Techniques)

A small passive tree bought with Scrolls, one point at a time. Costs grow 12% per level.

| Row | Opens at | Also needs | Techniques (per level) | Base cost |
|---|---|---|---|---|
| 1 | Man-at-Arms | – | Sharpened Edge +4% ATK · Iron Hide +4% HP · Plunder +4% Gold | 3 |
| 2 | Knight | 15 points above | Keen Eye +0.4% crit · Focus +5% skill dmg · Butcher +6% crit dmg | 8 |
| 3 | Banneret | 40 points above | Quickened Mind −1% cooldowns · Battle Rhythm +1% speed · Tenacity +8% regen | 20 |
| 4 | Paladin | 80 points above | Weapon Mastery +15% ATK · Ashen Arcana +15% skill dmg · Fortune +15% Gold | 50 |

Scrolls are shared with skill summons, so the player chooses how to split them.

## 3. Promotions (Hero › Promotion)

Reach a rank's stage, then tap **Begin Trial** (on the Promotion page or over the battle). A rival knight
appears (a hooded, mirrored knight whose gear improves with your rank) and you have **45 seconds** to beat
it. The rival has 12× the HP and 2.5× the damage of a normal enemy at that stage. Losing costs nothing;
try again when you're stronger. The Promotion page shows a forecast ("Looks winnable", "Close fight",
"Not yet") from your current damage and toughness.

Every rank multiplies ATK and HP **for good**:

| Rank | Stage needed | ATK & HP | Total | Unlocks |
|---|---|---|---|---|
| Squire | 2-1 | ×2.3 | ×2 | 2nd skill slot |
| Man-at-Arms | 3-1 | ×2.0 | ×4 | Techniques row 1 |
| Sergeant | 4-3 | ×2.1 | ×9 | 3rd skill slot |
| Knight | 5-7 | ×2.1 | ×20 | Techniques row 2 |
| Knight-Errant | 7-3 | ×2.1 | ×41 | 4th skill slot |
| Banneret | 9-1 | ×2.1 | ×86 | Techniques row 3 |
| Templar | 10-9 | ×1.9 | ×168 | 5th skill slot |
| Warden | 12-7 | ×1.9 | ×316 | Offline time +2h |
| Paladin | 14-5 | ×1.9 | ×590 | Techniques row 4 |
| Champion | 16-3 | ×1.9 | ×1.1K | Offline time +2h |
| Warlord | 18-1 | ×1.9 | ×2.1K | 6th skill slot |
| Lord Commander | 19-9 | ×2.0 | ×4.2K | |
| Ashen Knight | 21-7 | ×2.1 | ×8.8K | |
| Grave Knight | 23-5 | ×2.2 | ×19K | |
| Abyssal Knight | 25-3 | ×2.3 | ×44K | |
| Voidbound | 27-1 | ×2.5 | ×107K | |
| Legend | 29-1 | ×2.9 | ×313K | |

## 4. The 1-year pace

### What Slayer Legend does
Slayer Legend has ~2,000 stages and 24 promotion ranks. Each rank multiplies stats permanently (Bronze ×2,
growing to tens of millions in total), and recommended levels climb from ~50 (Bronze) to ~3,000 (Gigarock).
Players describe the first hundred stages as quick, with the first promotions in a few days, and the
later ranks as month-long grinds. Skills come from summons in 7 grades, and duplicates level them.
Sources: [Slayer Legend Wiki](https://slayerlegend.wiki/), [Promotions](https://slayerlegend.wiki/character/promotions),
[Leveling guide](https://slayerlegend.wiki/progression/leveling), [Skills](https://slayerlegend.wiki/skills),
[TalkAndroid tier list](https://www.talkandroid.com/460487-slayer-legend-tier-list/).

### How we copy that feel
- **Enemy toughness grows fast early, then slower.** Each stage multiplies enemy HP by a rate that starts at
  ~35% and settles to ~7% (`Balance.enemy_hp_log`). Early stages fly by; late ones are a grind.
- **Promotions are a sawtooth.** Each rank's multiplier cancels part of the toughness gained since the last
  rank: 30% of it early, rising to 78% for the last ranks. A promotion feels like a big jump; the rest has to
  come from gear, skills, training and techniques, and that is the grind between trials.
- **Enemy damage grows slower than HP** (exponent 0.78), so late trials are lost to the clock, not one-shots.

### Simulated year
`tests/sim_year.gd` plays a year with a simple, sensible strategy: 90 minutes of active play a day,
offline the rest, and a typical task log (work on weekdays, chores and care daily). Days each rank was
reached, over 3 seeds:

| Rank | Day | Rank | Day |
|---|---|---|---|
| Squire, Man-at-Arms | 1 | Paladin | 60–84 |
| Sergeant | 2 | Champion | 71–104 |
| Knight | 5–9 | Warlord | 99–135 |
| Knight-Errant | 12–17 | Lord Commander | 138–193 |
| Banneret | 19–31 | Ashen Knight | 204–234 |
| Templar | 37–50 | Grave Knight | 248–294 |
| Warden | 46–60 | Abyssal Knight | ~300–320 (2 of 3 seeds) |

Voidbound and Legend are past the first year on purpose: a long tail for dedicated players.

Run it yourself (takes ~20 s):
```
godot --headless --script res://tests/sim_year.gd -- <seed> <days>
```

### Known gap
In the simulation the weapon reaches the top grade (Abyssal) around day 60 and skills sit at low levels
for months. Rank and training keep growing, but the *visible* upgrades slow down. See the decisions log in
[PLAN.md](PLAN.md) for what we do about it.

## 5. Tuning knobs
| Want | Change |
|---|---|
| Faster/slower overall | `Balance.ENEMY_HP_RATE_LATE` (late growth per stage) |
| Easier start | `Balance.ENEMY_HP_RATE_EARLY`, `FALLOFF` |
| Bigger promotion jumps | `Promotion.COVER_EARLY/LATE` |
| Easier trials | `Promotion.TRIAL_HP_MULT`, `TRIAL_ATK_MULT`, `TRIAL_TIME` |
| More skill copies | `SkillBook.SUMMON_COST`, `SkillDB.level_cost()` |

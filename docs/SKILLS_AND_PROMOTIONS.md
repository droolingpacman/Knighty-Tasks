# Skills, Techniques, Promotions & Hero Level (and the 1-year pace)

Four power sources on top of gear and growth stats, all paced for a **~1 year** slow burn. Skills (summoned,
auto-cast in battle) and Techniques (a passive tree) are paid with **Scrolls** from *Work* tasks. Promotions
are earned in battle. The hero level grows from EXP, which kills and every logged task give. All numbers
live in `scripts/systems/skill_db.gd`, `techniques.gd`, `promotion.gd`, `hero_level.gd`,
`squire_errands.gd` and `balance.gd`.

---

## 1. Skills

**Getting them:** the **Skills banner** on the Summon tab, 2 Scrolls a pull. It uses the same grade odds,
banner levels and rising pity grade as the gear banners. Skills stop at Abyssal: a Hallowed-or-better roll
gives an Abyssal skill. A new game starts with *Lunge*.

**Levelling:** duplicate copies level a skill up: `1 + level/2` copies per level, up to Lv 30. Each level
adds +10% of the base damage/heal (+4% for buffs).

**Fusion:** copies of a Lv 30 skill are spare. Fuse 5 spare copies into 1 copy of a random skill one grade
up (Rusted → Iron … Ashen → Abyssal). Use *Fuse 5 → Iron* on the skill, or *Fuse spares* to fuse everything,
lowest grade first. It turns the hundreds of leftover low-grade copies into progress on the rare skills.

**Owned effect:** like gear, every skill you own adds ATK % (0.5% per level for Rusted, doubling each grade
up to 16% per level for Abyssal), equipped or not.

**Auto-cast:** equipped skills fire on their own when off cooldown, on any enemy on screen (not only one in
sword reach), each kind when it pays off. A skill that waits stays charged. Cooldowns keep ticking while the
knight walks. Recasting a buff refreshes it.

| Kind | Casts when | Target |
|---|---|---|
| Strike | an enemy one plain blow won't kill is on screen, or a boss or the Trial rival | the toughest enemy on screen |
| Area | 2 or more enemies are on screen, or a boss or the rival | every enemy on screen |
| Heal | HP is under 60% (it heals); above that, when a tough enemy comes (it shields) | the knight |
| Buff | an enemy one plain blow won't kill is on screen, or a boss or the rival | the knight |

So on stages where every enemy falls to one blow, strikes and buffs are saved for the boss and area skills
clear packs before they reach the knight.

Every skill has a second effect:

| Grade | Skill | Kind | Base effect | Second effect | Cooldown |
|---|---|---|---|---|---|
| Rusted | Cleave | Hits every enemy | 220% ATK | Bleed: half the hit again over 3s | 7s |
| Rusted | Lunge | Single hit | 380% ATK | Knocks the enemy back and resets its blow | 8s |
| Iron | Second Wind | Heal | 25% max HP | Unhurt: a shield blocking 12% of max HP for 6s | 14s |
| Iron | Whirlwind | 4 hits | 160% ATK each | Heals 10% of the damage dealt | 10s |
| Steel | Battle Cry | Buff | +40% ATK for 8s | Stuns every enemy on screen for 1s | 20s |
| Steel | Rend | Single hit | 900% ATK | Armor break: the enemy takes +25% damage for 5s | 12s |
| Moonsteel | Moonlit Flurry | 7 hits | 260% ATK each | The hits leap from enemy to enemy | 14s |
| Moonsteel | Frenzy | Buff | +50% attack speed for 10s | Swings also hit the next enemy for 50% | 24s |
| Ashen | Ember Wave | Hits every enemy | 1600% ATK | Burn: 30% of the hit again over 4s | 15s |
| Ashen | Bloodrite | Buff | +30% crit chance for 9s | Each crit heals 2% of max HP | 26s |
| Abyssal | Void Rend | 2 hits | 3200% ATK each | Double damage on enemies under 30% HP | 22s |
| Abyssal | Abyssal Pact | Buff | +150% ATK for 12s | Costs 10% of current HP | 34s |

**Slots:** 1 to start, then more with promotions (Squire, Sergeant, Knight-Errant, Templar, Warlord: 6 max).

**In battle:** attack skills make the knight swing; the skill's name floats up in its grade color and an effect plays: a slash arc on the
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

Reach a rank's stage, then tap **Begin Trial** on the Hero tab's Promotion page (a red dot on the tab shows
when one is open). A rival knight appears (a mirrored knight in a blood-red coat whose gear improves with your rank) and you have **45 seconds** to beat
it. The rival has 12× the HP and 2.5× the damage of a normal enemy at that stage. Losing costs nothing;
try again when you're stronger. The Promotion page shows a forecast ("Looks winnable", "Close fight",
"Not yet") from your current damage and toughness, and a recommended hero level: the level a typical player
has when winning that rank in the year sim (`Promotion.RECOMMENDED_LEVEL`). It's a hint, never a gate.

Every rank multiplies ATK and HP **for good**:

| Rank | Stage needed | ATK & HP | Total | Unlocks |
|---|---|---|---|---|
| Squire | 2-1 | ×2.3 | ×2 | 2nd skill slot |
| Man-at-Arms | 3-1 | ×2.0 | ×4 | Techniques row 1 |
| Sergeant | 4-3 | ×2.1 | ×9 | 3rd skill slot |
| Knight | 5-7 | ×2.0 | ×19 | Techniques row 2 |
| Knight-Errant | 7-3 | ×2.0 | ×37 | 4th skill slot |
| Banneret | 9-1 | ×1.9 | ×71 | Techniques row 3 |
| Templar | 10-9 | ×1.8 | ×125 | 5th skill slot |
| Warden | 12-7 | ×1.7 | ×209 | Offline time +2h |
| Paladin | 14-5 | ×1.6 | ×336 | Techniques row 4 |
| Champion | 16-3 | ×1.6 | ×530 | Offline time +2h |
| Warlord | 18-1 | ×1.6 | ×827 | 6th skill slot |
| Lord Commander | 19-9 | ×1.6 | ×1.3K | |
| Ashen Knight | 21-7 | ×1.6 | ×2.0K | |
| Grave Knight | 23-5 | ×1.6 | ×3.1K | |
| Abyssal Knight | 25-3 | ×1.6 | ×4.9K | |
| Voidbound | 27-1 | ×1.6 | ×7.7K | |
| Legend | 29-1 | ×1.7 | ×13K | |

## 4. Hero level and Squire's Errands

The genre's third progression track, beside stage and rank. Like there, the level adds a little power
directly; it mostly marks progress and, later, opens content (Adventure is planned to be gated by it).

**EXP.** Each normal kill gives `kill_exp(stage)` = 2 × 1.09^stage (bosses 4.7×), growing like enemy gold.
Offline time pays EXP the same way it pays Gold. A paid task gives 2,500 / 7,500 / 20,000 kills' worth at
the deepest stage reached (Small / Medium / Big), the daily chest 5,000, and each errand 500. On a typical
day tasks and the daily chest give about 60% of the EXP.

**Levels.** Going from level L to L+1 costs `kill_exp(L) × (10 + 5L²)`: kills at the stage matching the
level, more of them each level. Because EXP follows the stage you're on, the level keeps pace with the stage
on its own and trails it a little; an old save starts at Lv 1 and quickly climbs to where its stage puts it.
There's no cap. A level up glows on the knight with a sound and a banner.

**Points.** Each level gives one point for Hero › Level:

| Attribute | Per point | Adds to |
|---|---|---|
| Might | +1% ATK | the same % pool as gear and Power training |
| Fortitude | +1% HP | the same % pool as armor and Vitality training |
| Fortune | +1% Gold and +1% EXP | Gold found (with the amulet), and EXP from every source |

Reset points is free, so there's no wrong choice. A red dot on Hero › Level shows unspent points.

**Squire's Errands** (`SquireErrands`) is a one-time chain of 34 small goals, from "Buy ATK 5 times" and
"Log your first task" through each trial to "Become a Banneret". Each pays a Star and a Scroll (a trial 3 and
2, Banneret 6 and 4: 49 Stars and 42 Scrolls in all) and a little EXP. The rewards and the points are kept small
because more of either made the first ranks come days early in the year sim. The goals are read from the save and the journal, never counted from
events, so none can be missed and an older save claims what it has already done. The current errand shows
at the right of the battle (it pulses gold when done; tap to claim) and as a card on Hero › Level.
In the year sim the chain ends on days 20–27, with Banneret.

## 5. The 1-year pace

### Genre reference
Slayer Legend has ~2,000 stages and 24 promotion ranks. Each rank multiplies stats permanently (Bronze ×2,
growing to tens of millions in total), and recommended levels climb from ~50 (Bronze) to ~3,000 (Gigarock).
Players describe the first hundred stages as quick, with the first promotions in a few days, and the
later ranks as month-long grinds. Skills come from summons in 7 grades, and duplicates level them.
Sources: [Slayer Legend Wiki](https://slayerlegend.wiki/), [Promotions](https://slayerlegend.wiki/character/promotions),
[Leveling guide](https://slayerlegend.wiki/progression/leveling), [Skills](https://slayerlegend.wiki/skills),
[TalkAndroid tier list](https://www.talkandroid.com/460487-slayer-legend-tier-list/).

### The pacing model
- **Enemy toughness grows fast early, then slower.** Each stage multiplies enemy HP by a rate that starts at
  ~35% and settles to ~7% (`Balance.enemy_hp_log`). Early stages fly by; late ones are a grind.
- **Promotions are a sawtooth.** Each rank's multiplier cancels part of the toughness gained since the last
  rank: 30% of it early, rising to 38% for the last ranks. A promotion feels like a big jump; the rest has to
  come from gear, skills, training and techniques, and that is the grind between trials.
- **Enemy damage grows slower than HP** (exponent 0.78), so late trials are lost to the clock, not one-shots.

### Simulated year
`tests/sim_year.gd` plays a year with a simple, sensible strategy: 90 minutes of active play a day,
offline the rest, a typical task log (work on weekdays, chores and care daily), points split two Might to
one Fortitude, and every errand claimed. Days each rank was reached, over 4 seeds:

| Rank | Day | Rank | Day |
|---|---|---|---|
| Squire, Man-at-Arms | 1 | Paladin | 54–92 |
| Sergeant | 1–2 | Champion | 91–120 |
| Knight | 2–5 | Warlord | 109–134 |
| Knight-Errant | 11–14 | Lord Commander | 136–187 |
| Banneret | 20–27 | Ashen Knight | 200–284 |
| Templar | 31–40 | Grave Knight | 305–332 |
| Warden | 36–69 | Abyssal Knight | 363 (1 of 4 seeds) |

The spread in the mid game comes mostly from summon luck: the seed that reaches Paladin on day 54 pulled an
Abyssal weapon on day 33.

The hero level reaches 30–33 on day 1, 60–66 in week 1, 97–107 on day 30, 149–160 on day 90, 195–211 on
day 180 and 245–251 on day 365. Tasks and the daily chest give 60–61% of the EXP.

The weapon reaches a new gear grade along the way too (days in
[GEAR_AND_CUSTOMIZATION.md](GEAR_AND_CUSTOMIZATION.md#grades-and-tiers)).

Abyssal Knight, Voidbound and Legend are past the first year on purpose: a long tail for dedicated players.
The sim still shows dry spells with no new rank for 8 weeks or more on most seeds: Lord Commander to Ashen
Knight (up to 14 weeks) and Ashen Knight to Grave Knight (up to 15 weeks, with only the Eclipsed weapon and
the Hollow Cathedral in between), and on some seeds Paladin to Champion or Warlord to Lord Commander. Roadmap item 8's breather is meant to fix them.

Run it yourself (takes ~30 s):
```
godot --headless --script res://tests/sim_year.gd -- <seed> <days>
```

### Late game
Three top grades (Hallowed, Eclipsed, Primordial) only appear at high summon levels, a pity grade rises with
summon level, and **awakening** spends spare copies. A new grade lands every few months and awakening fills
the gaps between them, so visible upgrades never dry up.

## 6. Tuning knobs
| Want | Change |
|---|---|
| Faster/slower overall | `Balance.ENEMY_HP_RATE_LATE` (late growth per stage) |
| Easier start | `Balance.ENEMY_HP_RATE_EARLY`, `FALLOFF` |
| Bigger promotion jumps | `Promotion.COVER_EARLY/LATE` |
| Easier trials | `Promotion.TRIAL_HP_MULT`, `TRIAL_ATK_MULT`, `TRIAL_TIME` |
| More skill copies | `SkillBook.SUMMON_COST`, `SkillDB.level_cost()`, `SkillBook.FUSE_COST` |
| Faster/slower hero levels | `Balance.KILLS_PER_LEVEL_BASE`, `KILLS_PER_LEVEL_SQ` |
| More or less EXP from tasks | `Balance.TASK_EXP_KILLS`, `CHEST_EXP_KILLS` |
| Stronger level points | `Balance.ATTRIBUTE_PCT` |
| Errand goals and rewards | `SquireErrands.STEPS` |

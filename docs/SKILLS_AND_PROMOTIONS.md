# Skills, Techniques, Promotions & Level (and the 1-year pace)

Four power sources on top of gear and growth stats, all paced for a **~1 year** slow burn. Skills (summoned,
auto-cast in battle) and Techniques (three paths, with Forms to pick from) are paid with **Scrolls** from *Work* tasks. Promotions
are earned in battle. The knight's level grows from EXP, which kills and every logged task give. All numbers
live in `scripts/systems/skill_db.gd`, `techniques.gd`, `forms.gd`, `promotion.gd`, `hero_level.gd`,
`vesper_favors.gd` and `balance.gd`.

---

## 1. Skills

**Getting them:** the **Skills banner** in the Shop, 2 Scrolls a pull (or the day's free pull). It uses the same grade odds,
banner levels and rising pity grade as the gear banners. Skills stop at Abyssal: a Hallowed-or-better roll
gives an Abyssal skill. A new game starts with *Lunge*.

**Levelling:** duplicate copies level a skill up: `1 + level/2` copies per level, up to Lv 30. Each level
adds +10% of the base damage/heal (+4% for buffs, Moonwell, Vigil, Cinderbrand, Full Moon and Void Heart, which multiply the rest).

**Fusion:** copies of a Lv 30 skill are spare. Fuse 5 spare copies into 1 copy of a random skill one grade
up (Rusted → Iron … Ashen → Abyssal). Use *Fuse 5 → Iron* on the skill, or *Fuse spares* to fuse everything,
lowest grade first. It turns the hundreds of leftover low-grade copies into progress on the rare skills.

**Owned effect:** like gear, every skill you own adds ATK % (0.5% per level for Rusted, doubling each grade
up to 16% per level for Abyssal), equipped or not.

**Auto-cast:** with the AUTO switch in the corner of the battle on (settings `auto_skills`, the default), equipped skills fire on their own when off cooldown, on the enemies within their reach,
each kind when it pays off. A skill that waits stays charged. Cooldowns keep ticking while the
knight runs. Recasting a buff refreshes it.

With AUTO off only taps cast; passives still work on their own.

**Casting on a tap:** the home pane and the top of the Skills page show the six skill slots as tiles
(`SkillBar`: an empty open slot shows a plus, and on the home pane opens Skills; a locked one shows a
padlock, and on the home pane the rank that opens it). Each icon darkens with a clockwise sweep and the seconds left while on cooldown, glows in its
grade color when a tap would cast it, and has a bar under it while its buff runs. Tapping a glowing icon
casts the skill on the next frame (`Combat.request_cast`), skipping the rules above: a strike or buff on
any enemy in sight (the toughest), an area skill on a single enemy, the heal on any lost HP. It still
needs an enemy in sight and something to do (the heal: HP to restore; Moonwell: a
skill on cooldown). A tap that can't cast plays the deny sound. Passives show their icon (Riposte its
cooldown) but take no taps.

**Reach** is counted in steps: 1 is sword reach, each step more is one enemy's space further (34 art px), and 5 is
the whole screen (`Combat.reach_px`). A skill only sees the enemies within its reach, for casting on its own, for a tap
and for what it hits. Only Lunge, Thrown Dagger and Black Sun cover the whole screen. A charge sees the whole screen too, and counts its reach from the first enemy it meets.

| Kind | Casts when | Target |
|---|---|---|
| Charge (Lunge, Breakthrough, Cinder Step) | it's ready and anyone is on screen, also across the empty road | the nearest enemy, and for the last two those behind it |
| Strike (nearest: Thrown Dagger) | the nearest enemy in reach is still out of sword reach, or one plain blow won't kill it | the nearest enemy |
| Strike timed to a blow (Shoulder Bash) | a tough enemy in reach lands its blow within 0.3s (of a boss or the Trial monster, only its special attack), or none has for 3s (`Combat.BLOW_SOON`, `BLOW_WAIT`) | the nearest enemy |
| Strike that waits for a buff (Rend, Moonlit Flurry) | as below, but it waits up to 4s (`Combat.BUFF_WAIT`) while a buff to ATK or crit chance is nearly ready and none is up, or while Full Moon lacks one cast and a skill that isn't a big hit is nearly ready | the toughest enemy in reach |
| The same (Void Rend) | as above, and it also waits for Rend's armor break when that's nearly ready | the toughest enemy in reach |
| Strike that goes in first (Heartfire) | as below, but it waits up to 4s (`Combat.LEAD_WAIT`) while a buff to ATK, crit chance or swings, or another big hit, is nearly ready. It goes in ahead of the big hit, or right after the buff | the toughest enemy in reach |
| Strike | an enemy one plain blow won't kill is on screen, or a boss or the Trial monster | the toughest enemy on screen |
| Area | 2 or more enemies are in reach, or a boss or the Trial monster | every enemy in reach |
| Area that waits for a buff (Ember Wave, Black Sun) | as above; for a boss or the Trial monster it waits like Rend, for a pack it doesn't | every enemy in reach |
| Heal | HP is under 60% | the knight |
| Buff | an enemy one plain blow won't kill is in reach, or a boss or the Trial monster; before any other skill that's ready | the knight |
| Buff that waits for a wound (Bloodrite) | as above, once he's under 70% HP (`Combat.WOUND_BELOW`) or it has waited 5s (`WOUND_WAIT`) beside a tough enemy | the knight |
| Buff with a price (Abyssal Pact) | as for a buff, but never under 50% HP (`Combat.PRICE_ABOVE`), and it waits up to 4s (`PRICE_WAIT`) for a big hit that's nearly ready. It goes before the other buffs, and Bloodrite waits for it | the knight |
| Support (Moonwell) | as for a buff, once at least three quarters of the cooldown it can take off would be used (`Combat.CHARGE_USED`), or after waiting 5s in a fight (`CHARGE_WAIT`) while another skill is on cooldown | the other skills |
| Passive | never cast: works on its trigger (every Nth swing, every few seconds of fighting, a blow parried or taken, a skill cast, or always) | – |
| Innate | never cast and takes no slot: works while owned | – |

**Every big hit** also waits up to 1.5s (`Combat.STACK_WAIT`) for the last stack of Cinderbrand or Heavy Blow, which raise it, within the 4s it may wait in all.
Battle Tempo only raises swings, so nothing waits for it.

**Other area skills** wait up to 2s (`Combat.SUN_WAIT`) for Black Sun when it's nearly ready and a pack is in reach, and then until the pack is bunched up.

So on stages where every enemy falls to one blow, the other strikes and buffs are saved for the boss and area skills
cut through the line.

Each grade has at least three skills, and they follow [the slow build-up](DESIGN.md#1-the-vision-in-one-paragraph): plain steel at Rusted,
wilder with each grade. Every cast skill has a second effect; some passives, Moonwell and Void Heart are the effect themselves:

| Grade | Skill | Kind | Base effect | Second effect | Cooldown |
|---|---|---|---|---|---|
| Rusted | Cleave | Hits every enemy within 2 steps | 150% ATK | Bleed: half the hit again over 3s | 7s |
| Rusted | Lunge | Dashes to the nearest enemy on screen and stays there | 240% ATK | Knocks the enemy back and resets its blow | 5s |
| Rusted | Thrown Dagger | Single hit on the nearest enemy on screen | 125% ATK | First strike: +50% on an enemy still out of sword reach | 3s |
| Rusted | Heavy Blow | Passive | Every 5th swing adds 160% ATK | Momentum: each one adds +4% ATK, up to 8 times | – |
| Iron | Second Wind | Heal | 15% max HP | Recovery: the same again over 5s | 14s |
| Iron | Whirlwind | 4 spins, each hitting every enemy within 2 steps | 90% ATK each | Gathering speed: each spin hits 15% harder than the last | 10s |
| Iron | Vigil | Passive | Each blow taken: 2% less damage, up to 10 times | – | – |
| Iron | Shoulder Bash | Single hit on the enemy in front of him | 600% ATK | Stun: it loses the blow it was winding up and stops for 1.5s | 9s |
| Steel | Battle Cry | Buff | +60% ATK for 10s | Flinch: enemies within 3 steps lose the blow they were winding up | 20s |
| Steel | Rend | Slow single hit within 2 steps: raised for 0.4s, then brought down | 800% ATK | Armor break: the enemy takes +40% damage for 4s | 12s |
| Steel | Riposte | Passive | Parries a blow: takes 50% less damage and strikes back for 280% ATK | Opening: his next swing hits 50% harder | 3s |
| Steel | Battle Tempo | Passive | At full tempo, swings hit 60% harder | Tempo: every 5th swing adds +5% attack speed, up to 6 times | – |
| Steel | Breakthrough | Charges into the next 3 enemies | 260% ATK | Breach: each enemy it fells takes 0.5s off its cooldown, up to 2.5s | 5s |
| Moonsteel | Moonlit Flurry | Stands still for 0.5s, makes one draw, and 0.3s later 7 cuts open one by one, going round the enemies within 3 steps | 250% ATK each | Finisher: the last cut is ×3, on the toughest of them | 14s |
| Moonsteel | Frenzy | Buff | Swings hit 160% harder and 30% faster, and he runs 50% faster, for 8s | Cleave: swings also hit the next enemy for 50% | 20s |
| Moonsteel | Moonwell | Support | Takes 30% of their full cooldown off the other equipped skills | – | 20s |
| Moonsteel | Full Moon | Passive | Every 4 skills cast, his next big hit deals +100% damage | – | – |
| Ashen | Ember Wave | A wave of fire rolls down the road for 4 steps and hits each enemy as it gets there | 1600% ATK | Burn: 30% of the hit again over 4s | 15s |
| Ashen | Bloodrite | Buff | +45% crit chance for 12s at full HP, up to +80% the lower his HP at the cast | Each crit heals 2% of max HP | 24s |
| Ashen | Cinderbrand | Passive | Every 5s of fighting: +8% ATK, up to 6 times | White-hot: at full heat, his swings burn for 40% of the hit over 2s | – |
| Ashen | Heartfire | A thrust at sword reach, drawn back for 0.4s | 2600% ATK | Ember: takes in 25% of the damage the enemy takes for 5s, then bursts for as much | 16s |
| Ashen | Cinder Step | Charges through the whole line, on screen or not | 1500% ATK | Cinders: a burst where he stops, on everyone within a step, for 40% of the hit and 10% more for each enemy hit | 14s |
| Abyssal | Void Rend | Slow single hit within 3 steps, raised for 0.6s, that cuts the air open; the tear closes 1s later | 2200% ATK, then 4400% as it closes | Execute: it closes for double on an enemy under 30% HP | 22s |
| Abyssal | Abyssal Pact | Buff | +150% ATK for 12s | Price: 35% of his current HP | 34s |
| Abyssal | Black Sun | Drags every ordinary enemy on screen together in front of him and holds them for 2s, then falls on everyone in sight | 4000% ATK | Hunger: +25% for each enemy beyond the first; a boss or Trial monster counts as 5 | 24s |
| Abyssal | Void Heart | Innate | +30% skill damage while owned, with no slot | – | – |

**A charge** (Breakthrough at 420 art px a second, Cinder Step at 600: `"rush"` in `SkillDB`) carries him down the line. He hits each enemy as he gets to it and runs straight over those who fall. At the first
one still standing he stops, and only the blow goes on, to the rest of those in its reach, once each, so nobody alive is ever left behind him. He neither swings nor casts on the way; a tap waits. Cinder Step's
burst goes off once the fire has reached the last of them. AUTO spends a charge the moment it's ready, so nothing waits for one and it doesn't count as a big hit.

**A slow blow** (Rend) goes to the toughest enemy still in reach if its target falls while it's raised, and is ready again if no one is left. Nothing else
casts while the weapon is up; a tap waits for it.

**A draw** (Moonlit Flurry) is raised the same way, but he stands still for it. The cuts go to the enemies who were in reach of the draw, and once
they've all fallen to whoever is in reach. They open 0.08s apart (`Combat.CUT_GAP`) while he fights on, each with the buffs of its own moment.

**The wave** (Ember Wave) runs at 250 art px a second (`Combat.WAVE_SPEED`) while he fights on, and hits each enemy once, with the buffs of that moment.

**The ember** (Heartfire) counts the HP the enemy really loses, whatever takes it, from just after the thrust. If the enemy falls first, it bursts at once on those within
a step instead. The burst can't crit, and armor break doesn't raise it a second time.

**Burns** don't add up: the stronger one burns on, and a new one at least as strong takes its place without putting off its next tick. So Cinderbrand's quick swings keep a small
fire going and leave Ember Wave's alone.

**The tear** (Void Rend) hangs on its enemy, and hits with the buffs of the moment it closes. If the enemy falls first, it stays where it was on the road and closes on the
nearest one within a step.

**The sun** (Black Sun) also takes hold of enemies who come into reach while it hangs there. Held enemies neither walk nor strike, and lose the blow they were winding up; he fights on, and what he
hits reaches the bunch. Afterwards they step apart again. A boss or Trial monster isn't held or stopped, only hit.

**The price** (Abyssal Pact) is taken from the HP he has, so it can't fell him. Paid at full HP, it leaves him at 65%, where Bloodrite gives 57% crit chance in place of 45%.

**The full moon** fills by a quarter with every skill he casts. A big hit is a damage skill with a cooldown of 10s or more (`SkillDB.big_hit`: Whirlwind,
Rend, Moonlit Flurry, Ember Wave, Heartfire, Void Rend, Black Sun). It empties the moon and doesn't fill it. With none equipped, any damage skill does. The moon never fades; it's lost when he falls.

**Breaking a special:** a big hit, Shoulder Bash or Riposte's parry breaks the special attack a boss or Trial monster is [winding up](GEAR_AND_CUSTOMIZATION.md#boss-fights) (`SkillDB.breaks`). AUTO saves Shoulder Bash and
Riposte for it, but breaks one with a big hit only by luck, so a well-timed tap does better. A slow blow has to be tapped early enough to land in time. Battle Cry's flinch also takes the special away, without the stagger.

**The parry** (Riposte) takes any blow of an ordinary enemy, but against a boss or Trial monster it's saved for the special attack, which comes as often as the
parry is ready.

**Stacks** (Heavy Blow's, Vigil's, Battle Tempo's and Cinderbrand's) hold while swings keep landing. After 4 seconds without one they fade, one every half second
(`Combat.STACK_HOLD`, `STACK_FADE`), so the empty road between two waves keeps them. They're lost when he falls. The skill's
icon counts them. Heavy Blow's worth counts the average over 30 seconds of fighting (`SkillDB.stack_bonus`). Battle
Tempo takes about 27 seconds to fill and then lasts between waves and laps, so its worth counts it as full nine tenths of the time (`SkillDB.TEMPO_SHARE`), as on
roads whose enemies take three blows or more. Where they fall in one or two it's full less than half the time.
Cinderbrand counts time, not swings, and goes on heating for as long as the stacks hold; its worth counts four fifths of its heat (`SkillDB.HEAT_SHARE`).

**Balance:** each grade has a damage budget, 48% ATK a second at Lv 1 for Rusted, ×1.5 a grade
(`SkillDB.budget`). Every damage skill is rated on that scale (`SkillDB.value`): a strike by its hits over
its cooldown (`SkillDB.hit_total` counts spins that grow); an area skill per enemy at 0.6 of a strike, so it wins from 2 enemies up; a buff by the share
of a typical kit (swings plus two skills of its grade) it adds while it lasts. Each skill sits within 0.8–1.25
of its budget and each grade's best is at least ×1.3 the one below (`test_skill_casting.gd`). Full Moon is rated as one big hit of its grade
made harder every 12 seconds, Bloodrite as cast at 70% HP, and Heartfire's ember as taking in 1.5 times the average damage, since it goes in just before the big hits. Black Sun is rated with two enemies caught, Cinder Step's burst with two hit, Breakthrough as felling one enemy a cast, and Void Rend as finding its enemy low on HP three times in ten. The heals, Vigil, Moonwell and Void Heart are judged in play.
In live fights the two sides of the budget come apart, as they should: against a lone Trial monster the slow single hits add the most (Void Rend, Moonlit Flurry), while against a line they add next to nothing, since they waste most of
their blow on one weak enemy. There Frenzy, the charges and whatever makes swings better earn their slots, the charges and Frenzy more the longer the line, the swings more the smaller it is. Run `godot --headless --script res://tools/dev/skill_table.gd`
(the `/skill-table` skill) to print the table.

**Slots:** 1 to start, then more with promotions (Squire, Vanguard, Griffonheart, Oathsworn, Dragonsbane: 6 max).

**Two sets fill them:** Farming for the laps, and Bosses for boss fights, Trials and sparring. The fight changes sets on its own: to Bosses as the boss
or Trial monster comes, and back while the screen is black after it (`Combat._use_set`). Cooldowns of both sets run all the time and carry over, so
a change never makes a skill ready sooner. The stacks of a passive that leaves are lost. Offline earnings go by Farming; Combat Power, Damage/s and the Trial forecast by Bosses. A new skill
fills an empty slot of both.

**Equip best** picks for the set on show (`SkillBook.best_set`): it starts from the highest grades, then swaps one skill at a time while that makes
the set worth more. For Farming that's the Gold and EXP a second on his stage, for Bosses the damage he deals before the stage's boss fells him or its time is up (`Stats.lasts`), so a skill
that keeps him standing, such as Riposte, earns its slot when he needs it. From the middle of the year on, Farming's pick earns about half as much again as the highest grades would, and Bosses' beats bosses a few stages further on.

The Skills page has a tab for each set above its slots, and the slots, the E on a tile, Equip and Equip best are all about the set on show. The home pane shows the set that fights now. Tapping a skill
opens its pop-up, which says which sets it's in: its numbers at its level (`SkillDB.numbers`), its second effect (`SkillDB.effect_text`), its reach,
when it casts (`SkillDB.cast_rule`), its cooldown and owned effect, copies toward the next level and the
next level's numbers, with Equip, Level up or Fuse. A skill not owned yet opens the same pop-up at Lv 1,
with where to get it and no buttons.

**In battle:** each skill has its own effect and sound (`BattleView.SKILL_FX` says where each plays: on
the enemies hit, flying to them, hit by hit for many-hit strikes, under the knight, on him or just ahead). A cast floats
the skill's name in its grade color (names cast together stack) and flashes the knight in that color;
attack skills make him swing, and the others stretch him up in a cast pose. A buff also loops an aura
under him while it lasts, Vigil a ring at his feet that brightens with its stacks, Second Wind rising motes while he recovers, and Battle Tempo strokes of light
beside him at full tempo. Full Moon's small moon hangs behind his shoulder and waxes with each cast; when it's full it breathes light, its icon reads FULL, and a ring of light opens
on the enemy the big hit lands on. Passives play their effect and
sound without the name, since they fire often. Big hits shake the screen (most damage skills, scaled to
the skill), and Rend, Moonlit Flurry's last cut, Ember Wave's first hit, Heartfire's thrust and burst, both hits of Void Rend and Black Sun's fall, or any cast skill that fells a boss or the Trial monster, also
freeze the battle for a moment (hit-stop). Lunge is a thrust whatever he holds: he darts across the
screen to his target, knocks it back with a slide and a puff of dust, and the view catches up with him. The battle moves him at once
(`Combat._dash_to`); only the drawing takes time (`BattleView._lag`). The dagger flies from his hand. In Whirlwind he turns on the spot with his weapon out
(`HeroSprite.hold`), a turn to each round of hits, in Shoulder Bash he throws himself shoulder first into the enemy, which is jolted back,
for Rend he holds his weapon upright, then steps in as it comes down, and before Moonlit Flurry he sinks low, then glides forward as one line of light crosses the road and the cuts
crisscross the enemies after it. Ember Wave's low bank of flames leaves his blade and runs along the road, a few flames
leaping up round each enemy it reaches. With Cinderbrand his blade glows redder with each stack, and nearly white at full heat. For Heartfire he draws back low and drives his weapon
straight in; the ember grows in the enemy's chest until it bursts, with its damage in big orange numbers. For Breakthrough he goes in shoulder first behind a bow of white air, with dust at his heels, and each enemy he runs over bursts in splinters. In Cinder Step there's nothing of him to see but a streak of fire, until he steps out of the burst it ends in. In both he
gets ahead of the view, which catches up after (`BattleView._sync_rush`), and when he's stopped the bow or the streak goes on alone. Bloodrite's name shows the crit chance it gave. In a Frenzy each swing draws a wide violet arc. Enemies start back at Battle Cry. A parried blow neither flashes nor rocks him: he thrusts
straight back, and the next swing lands with a bigger blue spark. For Void Rend he holds his weapon high, and the cut leaves a narrow black tear in
the air that gapes and slams shut. He lifts his weapon to the Black Sun: the background goes dark behind the fighters while it hangs over the road, the only skill that does this, until it drops on the bunch and
closes. With Void Heart owned, a small dark heart beats once in his chest as a big hit lands, and at no other time. Skill damage numbers are
cyan (the hits of a many-hit strike pop one after another); bleed and burn ticks are smaller red and
orange numbers with a tint on the enemy. Markers over an enemy show bleed, burn, stun and armor break
while they last. Abyssal Pact floats its HP cost; Bloodrite's heals (one per crit) float as one number
summed over 0.3 s, and Second Wind's recovery as one a second.

## 2. Techniques (Skills › Techniques)

Bought with Scrolls, one level at a time, on three paths: **Steel** (his swings and crits), **Ember** (his skills) and **Oak** (staying alive and what he brings
home). Each row holds one Technique of each path and opens with rank and levels learned. Costs grow 12% per level.

| Row | Opens at | Also needs | Steel | Ember | Oak | First cost |
|---|---|---|---|---|---|---|
| 1 | Sellsword | – | Sharpened Edge +1% ATK | Focus +2% skill damage | Iron Hide +1% HP | 3 |
| 2 | Knight | 15 levels | Keen Eye +0.4% crit chance | Quickened Mind −1% cooldowns (20) | Plunder +2% Gold | 8 |
| 3 | Runeblade | 40 levels | Battle Rhythm +1% attack speed (20) | Long Breath +1% buff time | Tenacity +8% HP regen | 20 |
| 4 | Dawnbringer | 80 levels | Butcher +2% crit damage | Ashen Arcana +3% big hits | Fortune +2% EXP | 50 |

Each goes to level 25, or 20 where it says so. All but Keen Eye and Quickened Mind **multiply** what he has from everything else, so a level is worth the same early and
late. Scrolls are shared with skill summons, so the player chooses how to split them.

### Forms
Each row also opens a **Form** slot: one of three ways to fight, one from each path (`Forms`). A Form is free and can be changed at any time. The Farming and the Bosses set
[of skills](#1-skills) each have picks of their own, and the fight takes the set it needs.

| Row | Steel | Ember | Oak |
|---|---|---|---|
| 1 | **Follow-Through:** when a swing fells an enemy, what's left of the blow hits the next one | **Kindled:** skills deal 15% more while he has over 70% of his HP | **Long Stride:** he runs 30% faster from fight to fight |
| 2 | **Flowing Blade:** every swing that lands takes 0.04 seconds off all his cooldowns | **Echo:** every 3rd damage skill strikes a second time, for 60% of its damage | **Reaper:** felling an enemy, or breaking a boss's special, heals 5% of his HP |
| 3 | **Open Wounds:** each crit leaves a wound: the enemy takes 3% more damage, up to 5 times | **Slow Burn:** big hits deal 30% more, but take 10% longer to come back | **Breaker:** a boss whose special he breaks staggers twice as long, and chests hold 50% more |
| 4 | **Killing Blow:** +50% damage to bosses under 30% of their health; other enemies that low fall at once | **Chain Casting:** after a big hit, the next skill he uses comes back 35% faster | **Last Stand:** once a fight, a blow that would fell him leaves him at 40% HP, and he deals 40% more damage for 10 seconds |

Which is best changes with his set, his gear and what's stopping him: some shorten a farming lap, some help against a boss's timer, and some keep him on his feet.
No Form should be the best of its row for everything. `Stats` estimates what each is worth, for the Trial forecast, Equip best and time away; `Combat` does what it says.
In battle an echo and a carried-over blow show as numbers in their path's color, and Last Stand lights him up in gold.

## 3. Promotions (Self › Promotion)

Reach a rank's stage, then tap **Begin Trial** on the Self tab's Promotion page (a red dot on the tab shows
when one is open). The menu closes, the rank's own [monster](ART_DIRECTION.md#trial-monsters) comes, bigger with every rank, and you have **45 seconds** to beat
it. It has twice the health of [that stage's boss](GEAR_AND_CUSTOMIZATION.md#boss-fights) and hits 1.25× as hard. Losing costs nothing;
try again when you're stronger. [The Promotion page](MENUS.md#the-promotion-page) shows a recommended level: the level a typical player
has when winning that rank in the year sim (`Promotion.RECOMMENDED_LEVEL`). It's a hint, never a gate.

**What's holding you back:** `Advice.next` names one thing to do, the first of these that's true. No menu shows it: it waits for [the Shade](SHADE.md).
1. A Trial you should win is waiting. `Promotion.forecast` works out the odds from your damage and toughness with the Bosses set. Late in the year a crit is worth hundreds of blows,
   so a win that takes lucky crits doesn't count.
2. A set of skills has an empty slot, or Equip best would make it a good deal stronger.
3. A row of Techniques is open and a set has no Form picked in it.
4. An upgrade is behind what players usually have at your rank in the year sim (`Advice.TYPICAL`): weapon, armor, ring, the Body or the Heart half of Training, or Techniques. It names the one furthest behind and
   what pays for it.
5. Otherwise, to farm on.

**The entrance** takes 3 seconds: the fight stops, the camera goes to the monster and moves in on the smaller ones, it roars and its name comes up. The timer and the cooldowns wait for it, and a tap on the battle skips it
(`Combat.INTRO_TIME`, `BattleView._sync_camera`).

**The second phase** starts at half health, which no blow takes it past: it roars, throws the knight back and turns furious. From then on every second blow is its special instead of every third,
with the same wind-up and the same damage over time, so there's more to break. From Oathsworn on, each monster also has a twist of its own, written under its bar while it's furious (`Promotion.TWISTS`). Breaking a special
takes the twist away for 6 seconds, along with what it has built up.

| Monster | Its twist |
|---|---|
| Grandfather Rot | It heals 1% of its health a second |
| The Quarrel | A special that lands heals 5% of its health |
| Winterback, the Frozen Mammoth | It takes 30% less damage |
| Threefold, the Chimera | Its special strikes twice more, each at 30%, and the last throws him |
| Cairnwing, the Bone Dragon | It falls once, and rises with 15% of its health |
| Thunderlid, the Storm Cyclops | Each special that lands makes its blows 12% harder |
| Cindermaw, the Ash Dragon | A special that lands burns him for half its damage over 4 seconds |
| The Drowned King | His healing is halved |
| Ashen Grace, the Fallen Seraph | A special that lands wards it against 5% of its health in damage |
| Hollowheart, the Void Titan | A special that lands adds 1.5 seconds to every running cooldown |
| The End of Roads | A special that lands takes 3 seconds off the timer |

Every rank multiplies ATK and HP **for good**:

| Rank | Stage needed | ATK & HP | Total | Unlocks |
|---|---|---|---|---|
| Squire | 2-1 | ×2.4 | ×2.4 | 2nd skill slot |
| Sellsword | 3-9 | ×3.0 | ×7 | Techniques row 1, 1st Form |
| Vanguard | 4-10 | ×2.0 | ×14 | 3rd skill slot |
| Knight | 5-9 | ×2.0 | ×28 | Techniques row 2, 2nd Form |
| Griffonheart | 7-3 | ×2.0 | ×57 | 4th skill slot |
| Runeblade | 9-1 | ×2.2 | ×128 | Techniques row 3, 3rd Form |
| Oathsworn | 10-9 | ×2.1 | ×268 | 5th skill slot |
| Nightwarden | 12-7 | ×2.0 | ×539 | Offline time +2h |
| Dawnbringer | 14-5 | ×2.0 | ×1.08K | Techniques row 4, 4th Form |
| Champion | 16-3 | ×2.0 | ×2.16K | Offline time +2h |
| Dragonsbane | 18-1 | ×2.0 | ×4.31K | 6th skill slot |
| Stormcrown | 19-9 | ×2.0 | ×8.63K | |
| Cinderborn | 21-7 | ×2.0 | ×17.3K | |
| Deathless | 23-5 | ×2.0 | ×34.5K | |
| Doomseer | 25-3 | ×2.0 | ×69.6K | |
| Voidbreaker | 27-1 | ×2.0 | ×142K | |
| Legend | 29-1 | ×2.3 | ×322K | |

## 4. Level and Vesper's Favors

The genre's third progression track, beside stage and rank. Like there, the level adds a little power
directly; it mostly marks progress and, later, opens content (Adventure is planned to be gated by it).

**EXP.** A kill's worth of EXP is `kill_exp(stage)` = 2 × 1.09^stage, growing like enemy gold. A whole wave gives 2 to 3 of them
(`Balance.wave_pay`), shared among its enemies, and a boss 4.7.
Offline time pays EXP the same way it pays Gold. A paid task gives 6,000 / 18,000 / 48,000 kills' worth at
the deepest stage reached (Small / Medium / Big), the daily chest 12,000, and each favor 500. On a typical
day tasks and the daily chest give about 60% of the EXP.

**Levels.** Going from level L to L+1 costs `kill_exp(L) × (10 + 5L²)`: kills at the stage matching the
level, more of them each level. Because EXP follows the stage you're on, the level keeps pace with the stage
on its own and trails it a little; an old save starts at Lv 1 and quickly climbs to where its stage puts it.
There's no cap. A level up glows on the knight with a sound and a banner.

**Points.** Each level gives one point for Self › Stats:

| Attribute | Per point | Adds to |
|---|---|---|
| Might | +1% ATK | the same % pool as gear |
| Fortitude | +1% HP | the same % pool as armor |
| Fortune | +1% Gold and +1% EXP | Gold found (with the amulet), and EXP from every source |

Reset points is free, so there's no wrong choice. A red dot on Self › Stats shows unspent points.

**Vesper's Favors** (`VesperFavors`) is a one-time chain of 34 small goals, from "Buy ATK 5 times" and
"Check off a task" through each trial to "Become a Runeblade". Each pays a Star and a Scroll (a trial 3 and
2, Runeblade 6 and 4: 49 Stars and 42 Scrolls in all) and a little EXP. The rewards and the points are kept small
because more of either made the first ranks come days early in the year sim. The goals are read from the save and the journal, never counted from
events, so none can be missed and an older save claims what it has already done. The save holds only the step's number (still under its old key,
`errand`), so steps are never moved or removed, only added at the end. How Vesper guides the player through them is in
[DESIGN](DESIGN.md#the-tutorial).
In the year sim the chain ends on days 18–29, with Runeblade.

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
  ~35% and settles to ~11% (`Balance.enemy_hp_log`). Early stages fly by; late ones are a grind.
- **Promotions are a sawtooth.** Every promotion at least doubles ATK and HP (`Promotion.LEAST_JUMP`), a little more early on. That cancels 30% of the toughness gained since the last
  rank early on, rising to 38% at the last. A promotion feels like a big jump, good for the next several stages; the rest has to
  come from gear, skills, training and techniques, and that is the grind between trials.
- **Late fights are a race against the clock.** Enemy damage grows slower than HP (exponent 0.72), and boss blows soften on top, so from stage 100 on most lost boss fights run out of time.
  HP still decides early bosses and many Trials.

### Simulated year
`tests/sim_year.gd` plays a year with a simple, sensible strategy: 90 minutes of active play a day,
offline the rest, a typical task log (work on weekdays, chores and care daily), points split two Might to
one Fortitude, Crystals and Hearts spent on the lowest drill, the best Form of each row picked for either set, every favor claimed, the Shop's free pull taken on each banner in turn, and Last Light every evening. Scrolls are split between skills and Techniques, saving up when a Technique costs more than there is, and both sets of skills are filled with Equip best. Days each rank was reached, over 20 seeds (and the median):

| Rank | Day | Rank | Day |
|---|---|---|---|
| Squire | 1 | Dawnbringer | 76–101 (87) |
| Sellsword | 1–3 (2) | Champion | 95–134 (113) |
| Vanguard | 2–6 (4) | Dragonsbane | 130–164 (154) |
| Knight | 4–8 (6) | Stormcrown | 159–202 (183) |
| Griffonheart | 7–16 (13) | Cinderborn | 195–265 (231) |
| Runeblade | 18–29 (25) | Deathless | 274–318 (291) |
| Oathsworn | 34–51 (39) | Doomseer | 329–365 (337) |
| Nightwarden | 48–82 (65) | Voidbreaker | 362–407 (377) |

Much of the spread comes from summon luck, so compare twenty seeds before tuning for a few days. The option `no_fireside` runs the year without Last Light, `skip=crystals` or `skip=hearts` without Health or Care tasks, and `quick` leaves out the live laps.
The sim also reports how long won fights last (about 10 seconds early, 20 to 25 from stage 50 on) and whether the others are lost to the clock or to blows: up to stage 50 most lost bosses are lost to blows, from stage 100 on about 4 in 5 to the clock, while Trials are lost about twice as often to blows as to the clock.

The deepest stage reached, over the same seeds (and the median):

| Day | Stage | Day | Stage |
|---|---|---|---|
| 1 | 3-7 to 4-8 (3-10) | 60 | 12-2 to 14-1 (12-7) |
| 3 | 4-9 to 6-1 (5-2) | 90 | 13-10 to 16-3 (15-3) |
| 7 | 6-1 to 8-2 (6-8) | 180 | 19-5 to 21-8 (20-2) |
| 14 | 7-4 to 9-1 (8-3) | 240 | 21-5 to 23-3 (22-7) |
| 30 | 10-3 to 11-2 (10-5) | 365 | 26-6 to 27-9 (26-10) |

The knight's level reaches 29–31 on day 1, 60–73 in week 1, 99–109 on day 30, 147–162 on day 90, 197–218 on
day 180 and 266–278 on day 365. Tasks and the daily chest give 52–64% of the EXP.

The weapon reaches a new gear grade along the way too (days in
[GEAR_AND_CUSTOMIZATION.md](GEAR_AND_CUSTOMIZATION.md#grades-and-tiers)).

Voidbreaker and Legend are past the first year on purpose: a long tail for dedicated players.
From Champion on, a new rank usually takes 4 to 9 weeks. The longest wait is for Deathless, with a median of 63 days; the worst any of the 20 seeds had was 90 days, for Deathless too.

Run it yourself (takes about a minute):
```
godot --headless --script res://tests/sim_year.gd -- <seed> <days>
```

### Late game
Four top grades (Hallowed, Eclipsed, Primordial, Wyrmforged) only appear at high summon levels, a pity grade rises with
summon level, and **awakening** spends spare copies. A new grade lands every few months and awakening fills
the gaps between them, so visible upgrades never dry up.

## 6. Tuning knobs
| Want | Change |
|---|---|
| Faster/slower overall | `Balance.ENEMY_HP_RATE_LATE` (late growth per stage) |
| Longer laps, tougher or richer waves | `Balance.WAVE_HP`, `WAVE_ATK`, `WAVE_PAY`; sizes in `WAVE_SIZES`, `WAVE_ROUND` |
| Easier or quicker start | `Balance.ENEMY_HP_RATE_EARLY`, `FALLOFF`: (early − late) × falloff is what the early stages add in all, so keep that and only the start changes |
| When a rank comes | The stage it needs, in `Promotion.RANKS` |
| Bigger promotion jumps | `Promotion.LEAST_JUMP`, `MOST_JUMP`, `COVER_EARLY/LATE` |
| What a level of Training is worth, and costs | `Balance.TRAINING_PCT`, `TRAINING_STEP_PCT`, `TRAINING_COST` |
| Stronger Techniques or Forms | `pct` in `Techniques.LIST`, `n` in `Forms.LIST` |
| Easier or longer boss fights and trials | `Balance.BOSS_HP`, `BOSS_ATK`, `BOSS_OVER`: blows move the ranks far more than health does |
| Easier trials alone | `Promotion.TRIAL_HP_MULT`, `TRIAL_ATK_MULT`, `TRIAL_TIME` |
| More skill copies | `SkillBook.SUMMON_COST`, `SkillDB.level_cost()`, `SkillBook.FUSE_COST` |
| Stronger skills per grade | `SkillDB.BUDGET_BASE`, `GRADE_STEP` (then fit each skill with `/skill-table`) |
| Faster/slower levels | `Balance.KILLS_PER_LEVEL_BASE`, `KILLS_PER_LEVEL_SQ` |
| More or less EXP from tasks | `Balance.TASK_EXP_KILLS`, `CHEST_EXP_KILLS` |
| Stronger level points | `Balance.ATTRIBUTE_PCT` |
| What counts as behind for a rank | `Advice.TYPICAL`, from the "typical at promotion" lines of the year sim |
| Favor goals, rewards and Vesper's words | `VesperFavors.STEPS` |

### What the knobs do, measured
Each result is from 20 seeds of the year sim where it says nothing else, as a starting point for the next change.

- **The three `ENEMY_HP_RATE` numbers go together.** Median days with other curves:

  | Early, late, falloff | Runeblade | Oathsworn | Dawnbringer | Dragonsbane | Cinderborn | Doomseer |
  |---|---|---|---|---|---|---|
  | 0.35, 0.115, 28 (4 seeds) | 22 | 33 | 75 | 152 | 233 | 339 |
  | 0.332, 0.107, 37 (8 seeds) | 27 | 41 | 86 | 152 | 223 | 331 |
  | **0.315, 0.107, 42** (in use) | 25 | 39 | 87 | 154 | 231 | 337 |

- **The stage a rank needs sets how hard its Trial is, too,** so early ones move the days a lot. Sellsword is won on day 1 at 3-7, on day 2 at 3-9 and on day 3 at 4-3; at 4-7 it takes 8 days, and Vanguard and Knight come right after
  it (6 to 12 seeds each). Ranks further apart also multiply his strength by more in all. Without `Promotion.MOST_JUMP`, Sellsword at 3-9 gave ×3.7, and Deathless came 16 days sooner.

- **What multiplies his strength moves the ranks a lot.** Training and Techniques went from sharing a pool with the gear to multipliers of their own, and the ranks from Dragonsbane on came 70 to 140
  days early until the enemies had 11 times the health at stage 188 and 48 times at 260.
- **Health and Care tasks are worth about a rank a year each.** Without the Crystals of Health tasks (`skip=crystals`, 4 seeds) Stormcrown comes 27 days later, Cinderborn 40 and Deathless 49;
  without the Hearts of Care tasks 30, 43 and 35.
- **EXP from tasks barely moves the ranks,** because a level adds little power. 2.4 times as much took tasks and the daily chest from 40% to 60% of
  the EXP and the knight's level about 5 higher at each promotion, and no rank's median moved by more than 10 days.

### After changing the pace
These come from the sim, so bring them along in the same push:
1. The tables and figures in [Simulated year](#simulated-year), and the table above if the curve changed.
2. `Promotion.RECOMMENDED_LEVEL`: the median level at each promotion, rounded, each higher than the last (a test holds that).
3. `Advice.TYPICAL`, from the "typical at promotion" lines.
4. The multipliers in [the table of ranks](#3-promotions-self--promotion), from `Promotion`.
5. The days of the [gear grades](GEAR_AND_CUSTOMIZATION.md#grades-and-tiers) and of the [lands](ART_DIRECTION.md#biomes).

A save keeps its stage and rank whatever changes, but the enemies on that stage take the new health at once, so after a tougher curve a knight can stand too deep for his strength
until he travels back.

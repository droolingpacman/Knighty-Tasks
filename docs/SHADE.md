# The Shade

**Not in the game yet.** The glitching double of the main character who knows it's all a game: his story, voice and look as far as they've been thought out. What's left to do is in the
[roadmap](ROADMAP.md#a-second-guide-his-own-shade).

"The Shade" is a working name. **Page** is the one the user sees something in: he seems to be a servant boy, and turns out to be a page of the Ledger. The main character has no name of his own and stays the knight,
and the game stays *Knightly Tasks*, a play on "nightly tasks".

## What the user wants
- An undead double of the main character, an earlier version of him, whom the player can talk to and fight.
- **He knows he's a character and that it's all a game.** He has realized that he is the player, and that the player's real tasks have been driving him all along: a break in the fourth wall, with something of
  an isekai RPG.
- He knows things he shouldn't.
- His art is slightly glitchy.
- He's the second guide: he says what to work on next and how to win the next fight, so the small helper lines can leave the menus.
- He's part of [starting over](ROADMAP.md#starting-over-new-game-plus): the main character becomes him, and the timeline starts again.
- He warns of what's always coming, [Entropy](ROADMAP.md#entropy-the-reason-to-start-over), and knows what it can't take.

The user likes the storyline below as a whole. Its details are suggestions, open to change until he's built.

## His story
He was a fighter who grew stronger and couldn't find out why. Then he saw that every bit of it came from someone in another world who did the dishes, went for a walk or paid a bill. That someone was the
player, and so was he: he's **the player's own past self**.
- **He alone knows the menus and the numbers for what they are.** That's why he can give advice. Vesper speaks of levels and pages as if they were ordinary things.
- **He knows who fills the daily chest.** [Vesper doesn't](VESPER.md#who-she-is). The player does, with their tasks.
- **The Ledger is the one part that's real,** which is why it's what stays when all else starts over.
- **The twist is a hopeful one:** the sword is made up, the things the player did aren't.

## How it unfolds
| When | What happens |
|---|---|
| The start | The main character is simply himself. Nothing hints at more |
| About Runeblade, as [Vesper's tutorial](DESIGN.md#the-tutorial) ends | A flickering double turns up and takes over as guide. He knows the odds of the next Trial and won't say how |
| The middle of the year | He knows too much, and mentions a real task by name |
| The last rank | He says it outright, and opens the player's own Ledger, with every day in it |
| Starting over | The main character understands, and that's what turns him into the next Shade. A new one sets out |

- **From the second round on** the guide is the character the player played the round before, glitching, in the look he finished in. He remembers that round's days, because they're in the Ledger. Each round leaves another behind.
- **The first Shade** needs an answer of his own, as nobody was played before him. Suggested: he's the player from before they wrote anything down. His days weren't empty, only nobody wrote them down.
- **Vesper and Alistair never learn it.** Vesper may suspect something.

## How he talks
Wry, and tired in a friendly way. Lines to find his voice by, none of them final:
- "You did the laundry. He hit harder after that. You never wondered?"
- About the chest: "You do. She's been wondering for years."
- "The sword's made up. The four hundred things you did aren't."
- As the first Shade: "My pages are blank. Not empty days. Just nobody wrote them down."

**Limits:**
- He's never cruel: no "nothing matters", and no guilt about tasks not done, missed days or time away.
- He never quotes a Health task or a name that sounds like health (`Vesper.quotable`), and knows only what the game already saves on the phone.
- He gives his advice in his own words, and it's clear before it's clever.

## How he looks
- The main character's double, drained of color, with thin slices of him slipping sideways and cyan showing in the gaps.
- Nearly steady while calm. He breaks up more when he says something he shouldn't know.
- Mostly an effect laid over [the art there is](KNIGHT.md#the-rig), so he needs few drawings of his own.
- **Only he glitches.** No pretended crash, error or lost save: people's real records are in here, and nothing may look like a bug. No hard flashing.

## Still open
- His name.
- Where he's met: at the camp, on the road, or in the graveyard of [the town](ROADMAP.md#a-town-of-his-own), and whether he's a shade or a skeleton.
- What fighting him is for.
- How he shares the teaching with Vesper.
- Whether the player learns it slowly, as above, or he jokes about it openly from the start.

## When he's built
- **What he says is worked out already,** and no menu shows it: what's holding the player back (`Advice.next`) and the odds of a Trial (`Promotion.forecast`).
- `Talk` (`scripts/systems/talk.gd`) picks lines for Vesper and Alistair, and can for him.
- The look he finished in and the round he's from have to be saved (`/save-change`), and must outlive the reset.

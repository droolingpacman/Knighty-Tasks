# Vesper

Everything about the shopkeeper: who she is, how she talks, how she looks and how to draw more of her. Other
documents link here. The room around her is in [Art direction](ART_DIRECTION.md#the-shop), what she sells in
[Gear](GEAR_AND_CUSTOMIZATION.md).

![Vesper as she is, then two trial outfits; idle above, happy below](screenshots/vesper-outfits.png)

*Left: Vesper, the original. Middle and right: trial outfits (winter, Halloween) that show the recipe below. They
aren't in the game.*

## Who she is
An original character: a young adult woman who keeps a shop of curiosities, open at night. She inherited it and
didn't ask from whom. She's calm, sleepy and dry, a little fond of her wares and of the knight, and would never
quite say so.

**Facts her lines have settled.** New lines may add to these but not contradict them:
- She sleeps by day and works by night. She sweeps at midnight, and the shop's clock stopped years ago.
- The lantern was her grandmother's.
- She owns one dress, "nine times". So an outfit goes over it or trims it; she isn't one for a new wardrobe.
- Candles and lace are her two extravagances. She takes her tea black.
- The skulls are company, and she speaks of them as staff. The small one is a cat.
- She keeps a ledger of everything, which is where the Ledger tab gets its name.
- She asks the knight small favors and pays for them. On the road her voice comes by the lantern's light, and she doesn't
  explain how. She gives her name there, the first time she speaks,
  so in the Shop she never introduces herself.
- Her grandmother had a saying, or a technique, for most things, and wrote them on the backs of receipts.
- The training yard behind the shop isn't hers, and she doesn't know who fills the daily chest.
- She was going to travel, then sat down. She plays the low half of the harpsichord.
- Her age is never settled in her lines ("older than I look, or younger"), but she's always drawn as an adult.

## How she talks
Calm, dry, short, a little fond. The joke is in what she leaves out.

| She does | She never |
|---|---|
| Understate: "I'm quietly impressed." | Gush, use exclamation marks or pet names |
| Notice small things: "You track in less mud than most." | Act cute, flirt or tease about looks |
| Treat odd things as ordinary: "That skull isn't for sale. He's management." | Explain the joke |
| Welcome the player back: "I kept your place by the candles." | Cause guilt about tasks not done, time away or late nights |
| Let rest count: "It's the other hinge." | Give health advice, or hint at a Health task |

**Rules for new lines** (`scripts/systems/vesper_lines.gd`, by topic):
- A line fits three rows of her bubble. `tests/test_vesper.gd` checks every one.
- Task names can be anything, sad ones too, so a line with `{task}` must suit any name.
- Health tasks, and names that sound like health, are never quoted (`Vesper.quotable`).
- She knows only what the game already saves on the phone.
- Give a topic several lines, and read them aloud: if it could be anyone's line, it isn't hers.

## When she speaks
Outside the Shop she's the player's guide: she asks for each of her favors and keeps it in her menu ([the
tutorial](DESIGN.md#the-tutorial)). Those lines are in `scripts/systems/vesper_favors.gd` and follow the rules above, but fit two rows of the wider
bubble as well as her Shop bubble, and the hints put being clear before being dry.

Her menu is where she has room to talk: a short story about each favor (up to five rows) and her thanks for it (up to three), in
`scripts/systems/vesper_tales.gd`. A story is about her, the shop or the road, never what to tap; that's the hint's job. It holds
up on the tenth reading, since a favor can take days, and stands on its own: the line she asked with is gone by then.

In the Shop she greets the player and answers a tap (`scripts/systems/vesper.gd`):
1. **Big news**, each told once: a new rank, land or first of a grade, a boss that fell after 3 or more losses, and
   marks in the day streak, tasks logged and hero level.
2. **Today's events**, each once a day, some of the taps: time away, holidays, the daily goal, tasks and streaks, a boss
   or Trial that keeps winning, luck at the shelves, the free pull, the hour and the day of the week.
3. **Small talk**: her wares, the skulls, the shop, the land the knight is in.

At the counter she comments on each pull and on how many Stars or Scrolls are missing. Lines she said lately stay
away until the rest of their topic has been used. She smiles at a rare pull (Ashen or better) and at good news
(`HAPPY` and `HAPPY_KINDS`).

## How she looks
**The master is `tools/art/pixellab/vesper/portrait.png`** (96×96, transparent). Every other picture of her is made
from it. When this table and the master disagree, the master is right.

| Part | Look | Colors in the master |
|---|---|---|
| Framing | Facing the viewer, head to waist, centered, cut off by the bottom edge | |
| Skin | Very pale, a little warm | `#fee7dd`, shade `#f6ccc0` |
| Eyes | Pale cyan, half-lidded, dark lashes | `#c9ebf1`, `#879ba7`; lashes `#292f34` |
| Hair | Black bob to the jaw, straight, with a fringe between the eyes | `#3b3737`, `#595051`, shine `#857e84` |
| Veil | Black lace over the head and past the shoulders, blue-grey where light comes through | `#000000`, `#3a4445`, `#636f7f` |
| Circlet | Thin silver band above the fringe | `#dee2e1` |
| Dress | Black, high-necked, puffed shoulders, long sleeves with pale lace cuffs, a small silver brooch at the throat | `#000000`, `#151415`, `#2c2c2d` |
| Lantern | Black iron, held up by the ring in front of her, a warm flame | `#fbf37a`, `#fdbd68`, `#df9346` |
| Expression | Calm and sleepy, mouth closed; happy is eyes closed, a small smile, head slightly tilted | |

**Never changes**, whatever she wears: her face, eyes, bob, pale skin, pose, size in the frame, and the lantern with
its warm light. **May change:** the veil, circlet, cuffs, what's worn over the dress, and one accent color.

**Outfits stay hers:** mostly black, one accent, muted rather than bright, lace or velvet or fur, warm and covered up.
Festive the way she'd allow it: a sprig of holly, not a Santa suit.

**In the game** she's drawn behind the counter, at 3× or up to 6× where there's the height (`Shopkeeper.zoom`), with two animations: *idle* (16 frames, 5 a second: breathing, one
blink, the flame) and *happy* (8 frames, 9 a second, holding the last for a few seconds).

## Drawing more of her
**What repeats and what doesn't.** `tools/art/shop.py` rebuilds her game art from the saved frames exactly, every
time, without PixelLab. New drawings come from PixelLab, whose seed gives nearly the same picture, not the same one:
two runs of one outfit differed in about 9% of pixels. So:
- The master is **locked**: `images.json` holds its SHA-256, and `pixellab.py` stops if the file is missing or changed.
  It was drawn without a recorded seed and can't be drawn again. Never delete it.
- A new picture is an **edit of the master**, never a fresh drawing from words, which would give another face.
- An approved picture is **committed with its frames**. The files are the record; the recipe is for making the next one.

### A new outfit
Needs the PixelLab key ([how the art is made](ART_DIRECTION.md#how-the-art-is-made)). An outfit costs about 4 generations:
1 for the portrait and 3 for both animations.

1. Add it to `vesper` → `outfits` in `tools/art/images.json`. `change` says only what's different; the tool adds
   `outfit_keep`, which holds her face, hair, pose and lantern. `subject` describes the result, for the animations.
   ```json
   "winter": {
    "change": "Change her outfit to a winter one: a black velvet cloak with thick white fur trim around the shoulders and collar, over her black dress, and a few snowflakes on her black lace veil.",
    "seed": 8,
    "subject": "bust portrait of a young woman in a black lace veil and a fur-trimmed black cloak holding a lantern"
   }
   ```
2. Draw the portrait alone: `python3 tools/art/pixellab.py --portraits vesper`
3. Compare it with the master: `python3 tools/art/shop.py --outfits out.png`. This also counts the changed pixels in her
   face, out of 357. The trials had 6 and 14; look closely at anything over 25.
4. Not right? Delete `tools/art/pixellab/vesper/outfits/<name>/`, change the seed or the words, and go back to step 2.
5. Animate it: `python3 tools/art/pixellab.py vesper`, then compare again. The motions are the same `anims` as the original's.
6. Build the game sheet, `assets/sprites/shop/vesper_<name>.png`, with `python3 tools/art/shop.py`. It has the same layout as
   `vesper.png`.
7. Commit the spec, the frames and the sheet together.

**Showing it in the game** isn't built: `Shopkeeper.SHEET` is always the original. Seasonal outfits would pick the sheet there,
and `Vesper.holiday` already knows the dates.

**Outfits tried:** the winter one above, and Halloween with seed 7: *"Change her outfit for Halloween: a black witch's
hat with a deep purple band in place of the veil, and a deep purple shawl over her black dress."* Its subject:
*"bust portrait of a young woman in a black witch's hat and a purple shawl holding a lantern"*.

**What works in the words:**
- Name the garment, material, color and where it sits. One main piece and one small detail is enough at this size.
- To remove something, say what takes its place ("in place of the veil").
- There's almost no room above her head, so tall hats lose their tips.
- Small patterns turn to noise. Snowflakes and trim survive; fine embroidery doesn't.

### A new expression or movement
Add it to `anims` in the same file: the image it starts from (`portrait`), the motion, and a frame count that is a multiple of
4. Describe only the movement, and say what stays still ("Her hands stay in place"). Then give it a row in `ROWS`
(`shop.py`) and in `ANIMS` (`shopkeeper.gd`). Every outfit gets the new animation too.

### At the camp
A tiny likeness of her passes behind the counter in the shop's doorway. It's drawn in code, apart from the portrait
([how](CAMP.md#changing-the-shops-front-or-the-weapons)), so an outfit shown in the game needs its colors there too.

### A bigger picture or another pose
Not tried yet. Start from the master with PixelLab's `edit-image-pixen`, which can also draw on a larger canvas (up to
256×256), and check the face against the master by eye. The words the master was drawn from are in `images.json`
(`style` and `portrait`); use them to describe her, not to redraw her.

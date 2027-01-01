# Alistair

Everything about the owl who asks about the day: who it is, how it talks, when it comes, how it looks and how to draw more of it. What the
evening check-in asks and pays is in [Last Light](DESIGN.md#last-light), the place in [The camp](CAMP.md).

![Alistair on its perch at the camp](screenshots/camp.png)

## Who it is
A young long-eared owl in a green travelling cloak: shy, curious, and a good listener. It wonders about everything and says what it means. It comes
down of an evening because it wants to know how the knight's day was, and that's the whole reason. It's "it" in these documents; the game never says he or she.

**Facts its lines have settled.** New lines may add to these but not contradict them:
- It lives in the oak over Vesper's shop, in a hole with a branch of its own. It can hear her sweep, and sits on her chimney when it's cold.
- They're neighbours and fond of each other. She leaves her lamp on for it and says it's for customers. She answers its questions, and wouldn't call them friends;
  it would.
- It sleeps through the day, unless there's loot to bring, and only knows from others what one is like. It wakes at dusk.
- The cloak came off a scarecrow. It asked first. The clasp is bronze, and there are pockets.
- It keeps things it finds: a button, a ribbon from Vesper, the last thing people say before the lights go out.
- It weighs about a loaf. It's brave about small things, a bit scared of geese, and still working on its landings.
- It dresses up for holidays, in things it found, made or was given, and takes each quite seriously. It can't see itself, so it asks how it looks.
- It gets on with the camp's cats and the skull that is a cat.
- It watches the knight on the road, and flies along when it has something to ask.

## How it talks
Short, plain, open. Where Vesper leaves the kind thing out, Alistair says it, then is a little surprised that it did.

| It does | It never |
|---|---|
| Say what it feels: "The evening looked a bit empty without you in it." | Be dry, sly or knowing; that's Vesper's |
| Wonder: "What's it like, having a door?" | Give advice, a lesson or a silver lining |
| Stay with a bad day: "You don't have to say why." | Cheer someone up who didn't ask, or make light of it |
| Be glad with a good one | Praise the tasks done, or count what wasn't |
| Make itself small: "Is it a good time? I can wait very quietly if it isn't." | Cause guilt about a missed evening, a short answer or an empty note |

**Rules for new lines** (`scripts/systems/alistair_lines.gd`, by topic):
- A line fits three rows beside its face. `tests/test_alistair.gd` checks every one, that no two are alike, and for words of advice.
- A reply must suit both answers of its mood: `_low` is the two lowest, `_mid` the middle one, `_high` the two best. For stress the best is calm.
- A question must still be one that its five answers answer. The question's own name is shown beside Alistair's.
- It knows only what the game already saves on the phone, and never repeats an answer or a note back.
- Time with others is asked last, so its lines may say so.
- It may be odd, but never puzzling: a line makes sense to someone who hears it once.
- Read it aloud beside one of Vesper's. If she could say it, it isn't Alistair's.

## When it comes
From 5 PM until midnight, the hours of Last Light, and whenever there's loot to bring. By day the camp is the knight's own, and the perch stands empty.
- **At the camp** it flies down once an evening: as the knight walks up to the fire the first time, or at 5 PM if the player is already there. On later visits that
  evening it's on its perch, also after the game was closed. A tap on it, or the Last Light button, starts the talk.
  Afterwards it stays, and a tap brings small talk. It leaves at midnight, though never in the middle of a talk, and one put off keeps it about until 5 AM or until
  it's finished.
- **Over the battle** it flies along behind the knight while Last Light waits. It calls out once as it joins him, and a tap on it goes to the camp, where the talk
  starts by itself. Once it has flown down to the camp it stays there for the evening, whether or not Last Light was done, and is only seen over the battle bringing
  loot. So it's never in both places.
- **With the loot:** at any hour it brings the sack of what the knight earned while away ([the sack](MENUS.md#pages)), every time there's one. It comes in low and wobbly under a
  sack nearly as big as itself, lets go, says something and flies home. The sack can be tapped as soon as it's let go. It has picked everything up off the road behind him, and finds it far
  heavier than a mouse.
  - Flying along with him already, it goes off for the sack first and comes back to him after. There's never a second owl.
  - What it says suits the hour: the night's loot (the first sack between 5 and 11 AM worth 3 hours or more) before it goes to bed, a sack by day that woke it up, the evening, the middle of the night.
  - A sack worth less than half an hour only gets a word called out, as does one brought with a menu open, where a line would cover it.
  - Before they've met at the camp it's too shy to say anything.
  - If the battle goes out of sight (the camp, the Shop, a full-height menu) while it still has the sack, that's called off, and it brings the sack once the battle is back. So it's never at the camp and in the battle at once.
  - If a boss or a Trial starts it lets go and leaves without a word, and the sack is there after the fight.

**The talk:** a hello, six questions with a reply to each, the note, and a goodnight that suits the answers. A tap finishes the line, another goes on. "Back" changes an
answer. The questions and the note are on a panel made of the [menus' kit](MENUS.md#pages), with its face in a socket as Vesper's is in her Favors; the hello,
the goodnight and small talk are in a bubble, like hers on the road.

**What it says hello about** (`scripts/systems/alistair.gd`):
1. Its name, the first time. What happened before they met is no news.
2. News, each told once: a new rank or land, and marks in evenings, day streak and tasks logged.
3. Holidays.
4. About half the time, something about the evening: how much was done, the weekday, snow, a cat, the hour, the land.
5. Else simply hello.

Lines it said lately stay away until the rest of their topic has been used, as with Vesper; both use `Talk`.

| Where | What |
|---|---|
| `scripts/systems/alistair.gd`, `alistair_lines.gd` | What it says and remembers; its lines |
| `scripts/systems/talk.gd` (`Talk`) | Shared with Vesper: picking a line, filling in words, holidays |
| `scripts/ui/fireside_talk.gd` (`FiresideTalk`) | The talk on screen |
| `scripts/ui/owl.gd` (`Owl`) | Alistair at the camp: flying in, landing, sitting, leaving |
| `scripts/battle/owl_escort.gd` (`OwlEscort`) | Alistair over the battle in the evening |
| `scripts/battle/owl_courier.gd` (`OwlCourier`) | Alistair bringing the loot (`Alistair.hand_over`; lines under `brought_...`, two rows at most) |

## The book
A new game has no Past pages: nothing in the top bar's menu hints at it. After three Last Lights, or once seven days have gone by since the first, Alistair brings the player a book it found by its tree and has been writing the days in
(`Alistair.brings_book`, `give_book`).
- **At the camp, whatever the hour,** the next time the player is there, since some never play in the evening. A red dot on Camp leads there. Last Light goes first if he came for it.
- It flies in with the book in its claws (or flies off for it first), drops it before its perch and says whose days are in it, and its own name first if they haven't met. Then Past pages opens, with every day since the start in it. A tap ends the
  flight, and the back button the words. The player has the book from its first word.
- **Nobody knows whose it was.** Alistair only wonders. It never counts the days or remarks on empty ones, and hers, [Vesper's ledger](VESPER.md#who-she-is), stays another book: the day's list.
- **Until then a task forgotten yesterday can't be added.** The user chose that over a switch for yesterday in the Ledger.
- **Older saves have Past pages as always,** and no scene, as the user wants it only for new games. So does a new game that meets a Ledger from before it began. Cheats can play the scene in any save.
- The book is Past pages' own picture from the menu.

## How it looks
**The masters are `tools/art/pixellab/owl/alistair.png`** (sitting, 40×40) **and `fly.png`** (flying, 48×48). When this table and a master disagree, the master is right.

| Part | Look |
|---|---|
| Pose | Sitting upright, turned a little to the left, toward the fire; flying to the right, the way the knight runs |
| Face | Wide round golden face, big round amber eyes with large pupils and a glint. A smooth brow: a V over the eyes makes it angry |
| Ears | Two long tufts, a little apart |
| Feathers | Warm brown, darker bars. `owl.py` brings the flying drawing's browns to the sitting one's |
| Cloak | Short, moss green, worn at the hem, a small bronze clasp |

It's drawn at the camp's own 3×, 40 pixels tall, and lit like the rest of the camp, only a little brighter so its face can be read at night. The perch is a weathered post
with one branch, bound with rope, and wears snow in winter.

**Movements:** *idle* (breathing, a blink), *tilt* (its head, as it asks), *happy* (eyes closed, feathers fluffed), *wings* (opening; backwards it's the end of a
landing) and *flap*.

**Its portrait** in the talk is its head from the sitting picture, at 3× (`FiresideTalk.FACE`), so it needs no drawing of its own.

## Its outfits
It dresses up on the same days as Vesper ([the days, and how it works](VESPER.md#her-outfits)), at the camp, in the talk and in flight. The green cloak stays on. Each is one thing, big enough
to read at 40 pixels, and has a story.

![Alistair every day, then dressed for New Year, Valentine's, Easter, Midsummer, Halloween, Thanksgiving and Christmas](screenshots/alistair-outfits.png)

| Occasion | What it wears | Its story |
|---|---|---|
| New Year | A pointed gold paper hat | Made from a wrapper it had been keeping |
| Valentine's | A big red ribbon in a bow | Vesper tied it |
| Easter | Half a blue eggshell for a hat | It was empty. It knocked first |
| Midsummer | A crown of daisies | It asked them along. A bee follows it |
| Halloween | A straw hat and a ruff of straw | It's the scarecrow its cloak came from. It asked |
| Thanksgiving | A wreath of autumn leaves round its neck | One for everything it's thankful for |
| Christmas | A red knitted hat with a pompom | From Vesper, who says it's a tea cosy |

## Drawing more of it
`tools/art/owl.py` builds `assets/sprites/owl/` from the saved frames, the same every time. New drawings come from PixelLab, described under `owl` in
`tools/art/images.json` ([how the art is made](ART_DIRECTION.md#how-the-art-is-made)).
- Both masters are **locked** by their SHA-256. Never delete or redraw them.
- **A new movement:** add it to `anims` (the picture it starts from, `perched` or `flying`; the motion; a multiple of 4 frames), run
  `python3 tools/art/pixellab.py owl`, then give it a row in `ROWS` (`owl.py` and `owl.gd`) and in `ANIMS` (`owl.gd`). Describe only the movement and say that its
  feet stay in place.
- **Another pose:** an edit of a master, never a fresh drawing from words, which gives another owl.
- **An outfit** is made [as Vesper's are](VESPER.md#a-new-outfit), but as two edits, of `perched` and of `flying`: try seeds for each (`--tries owl halloween/flying 1 2 3`), and pick the
  flying one to match the sitting one. The same words can give another hat in flight, so `change` and `seed` can be given for each picture. "On the very top of its head only" keeps a cap
  from becoming a hood. About 15 generations. Compare them with `python3 tools/art/owl.py --outfits out.png`. If it's a hat, add it to `FiresideTalk.HATS`, which gives it room in the talk.
- `perched` and `flying` are the masters with room around them for the wings (`pad_of`).
- Look at it with `tools/dev/screenshots.sh one OUT 110 4 quiet clock=2026-10-06T21 owl=mood` (the steps are in `tools/dev/screenshot.gd`), and at the
  landing with `/capture`.

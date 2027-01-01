# Menus

How every screen is built and why it reads well on a phone: the UI kit, pages, pop-ups, collection tiles, fonts and sizes. The mood and colors
are in [Art direction](ART_DIRECTION.md). Pieces are drawn by `tools/art/ui.py` and used through `UITheme` (`scripts/ui/ui_theme.gd`).

## The kit
Menus are iron fittings on a dark stone wall. They stay calm so the battle and the one main button stand
out: the character is in the materials and trim (stone, rivets, gold studs), not in extra frames. Everything is drawn at 1 art pixel = 3 screen pixels and cut as nine-patches,
so pieces stretch to any size without blurring.

![UI kit](screenshots/ui-kit.png)

| Piece | Look | Used for |
|---|---|---|
| `button` | Dark iron plate with a light top edge and small dull rivets | Every ordinary button |
| `accent` | Crimson plate with gold rivets and trim | The one main action on a screen: Open chest, + New task, Challenge (the boss), Begin Trial, Equip Best, an x30 summon and Again, once they can be paid for, dialog OK. `UITheme.slim_accent` is the compact form, for Challenge in the stage plate: slim padding, 22 px text and a 16 px icon |
| `panel` | Slate frame with an iron border and gold-riveted corner brackets | Plain framed panels |
| `dialog` | The stone wall in an iron frame with a gold stud in each corner | Every pop-up and menu, the title in a `band` across its top (`UITheme.frame_dialog`) |
| `stone` | Courses of dark dressed stone, faint enough to read over | The wall behind every page |
| `band` | An iron band with gold rivets along its lower edge | The top of every page and of the home pane |
| `page_tab`, `page_tab_on` | A small sunken plate; the open page's is raised with gold trim | Page tabs in the band; the sunken one also for pick lists and lesser actions (`QuietButton`). The raised one is also the answer picked in Last Light, and the pick among a few `button` plates (`UITheme.pick`: Growth's x1, x10 and x100, Skills' and Techniques' Farming and Bosses, the Techniques' paths, the Look page's groups and poses, and the stage he's in on the region map) |
| `socket` | An iron ring with a gold stud in each corner | Skill slots on the home pane, empty ones on the Skills page, and the icon in a detail pop-up |
| `overlay` | See-through, a thin iron edge with gold corner brackets | The stage plate over the battle |
| `lit` | Only light: bright gold trim and warmth fading in from the edges | Laid over any plate above by `Lamplight` |
| `inset` | A sunken slot | Text boxes and toggle rows |
| `tab`, `tab_selected` | Dark iron tabs with two rivets; the picked one turns crimson with a gold edge | The bottom tab bar: five full-width tabs, 96 px tall (55dp), a 64 px icon that rises a little over the bar, and a 22 px label |
| `bar_bg`, `bar_fill` | A dark groove and a light fill tinted in code | Progress bars (gold daily goal and favors, cyan summon levels, green skill copies, violet EXP) |
| `toggle_*`, `check_*`, `grabber` | A lever switch, a riveted check box (unused for now), a gold heater shield | Settings |

`UITheme.box(bg, border, ...)` draws the same kind of frame (ink outline, bevelled border, notched corners) in
any colors at run time, for tiles colored by grade. Results are cached.

## Pages
Pages leave room. Structure is drawn with space and tone rather than frames:
- A page starts with the iron band (`PageHeader`) holding its small page tabs, or its title, and at the right
  the expand button. The tabs' plates are drawn small, but each takes taps over the band's full height.
  They stay put while the page under them scrolls. A page holds five tabs at most: past four they get narrower, and a sixth would push the page off a phone's right edge (a test checks the width).
- List rows are slate slabs set in the wall, with a lit upper edge but no border (`UITheme.row`), tinted only to mean something
  (violet for the knight's level, gold for the next rank). Never put a frame inside a frame.
- Side margins are 20 px (`UITheme.PAGE_SIDE`), rows sit 8–14 px apart, tiles in a grid 18 px or more.
- A page's main buttons sit centered at the bottom at their own width, not stretched wall to wall.
- Icons that act on a row (edit, arrows) stand without a plate (`UITheme.flat_icon_button`).
- Only one button on a page is crimson at a time: the Ledger's New task is plain while the day's chest waits to be opened.
- Help text shows only when it has something to say, such as which slot to tap, or which rank opens the locked one just tapped.
- A button that would do nothing is dark, as Level all is with nothing to level, Merge All with nothing to merge, and Equip Best while he wears the best.
- No phone emoji: a small mark in a line of text is a pixel icon at 2× (the Ledger's flame and pin). What isn't open yet has the padlock (`lock`): stages and lands on the region map, a Form's slot.
- A pop-up dims what it opened from (`Scrim`). Its OK button is crimson only when it does something; one
  that just closes ("Done", "Close") is plain iron. The update button in Settings follows the same rule: plain while it only checks, crimson once
  there's an update to download, install or restart into.
- Controls over the battle are plain icons floating there, without a plate: Vesper's lantern at the bottom left, AUTO at the bottom right, both staying there as a menu slides open (gold and turning when on,
  grey and still when off), lasting buffs in a row at the top right (`BattleView.buffs`; a new one joins as a child, short skill buffs don't). They get an ink outline
  to read over every land (`UITheme.floating_icon`, the `FloatingButton` type). Only the stage has a see-through plate (`UITheme.overlay`). Keep them small: the battle is
  for the fight. Anything longer goes in a pop-up behind an icon, as Vesper's Favors do (`FavorsDialog`).
- **The sack** (`SpoilsButton`) stands in the middle of the open sky while something from his time away waits. It's the one large thing over the battle, as it's
  there only until it's tapped: the icon at 3×, a soft warm light behind it, "4h of loot" in gold ("(full)" once it holds all it can) and "Tap to collect".
  With a menu open the sky is low, so it's at 2× right under the stage plate, with one line of words and no light. A boss fight or a Trial hides it until it's over.
  - [Alistair brings it](ALISTAIR.md#when-it-comes), once the battle is on screen with no pop-up over it. It drops from its claws, bounces and clinks.
  - One tap collects: coins and EXP orbs burst out and fly to the Gold counter, which counts up as they land, and to the EXP bar, and the amounts stand large where the sack was for
    3 seconds (`SpoilsFlight`). No pop-up opens, before or after.
  - The space from 196 to 240 pixels under the top bar is a level-up's: the sack and the amounts stay clear of it.
- A new pop-up is laid out like the others: the picture in a `socket` with the first lines beside it, the details on a slate slab
  (`UITheme.row`, tinted gold when there's something to claim), then the buttons. No material of its own.
- **Last Light's talk** (`FiresideTalk`) is that same pop-up laid over the camp's grass, without dimming the camp: Back and Later in its band, Alistair's face in the
  socket, five `button` plates for the answers.
- **Someone speaking** outside a pop-up is a dark bubble with a thin gold edge: the name in gold, up to three rows of text, and their face beside it unless they're
  drawn there already (`Shopkeeper`, `VesperSays`, `OwlCourier`, `FiresideTalk`).
- To point at something, light it; never draw over it. Vesper's light (`Lamplight`, the `lit` piece) turns a plate's own trim to bright gold and warms
  its face, slowly brightening and dimming like a flame. It sits under the icon and scrolls with the control. It means "Vesper is showing you
  this": the tutorial's next tap. Her lantern has no plate, so when a favor can be claimed it lights the air round it instead, at the same pace (`FavorButton.halo`).
  Nothing else uses it. The soft light behind the sack is fainter and only says something's in it.

- A currency shows in one place at a time: Gold, Stars, Ingots and Scrolls are always in the top bar, so a page never repeats them. Hearts and
  Crystals show on the Training page that spends them (`CurrencyChip`).
- The top bar's four counters stand in two rows of two, which leaves the rank's crest its full 2× (`TopBar.CREST`) and the counters room for any amount. The two columns are even, so nothing moves while Gold counts up.
  The bar is 125 px tall, and over an open menu on a 16:9 phone that leaves the battle its least height (`BATTLE_HEIGHT` in `main.gd`): a taller bar would push the tab bar off the screen.

## The back button
Android's back button and edge swipe go back one step, whatever is on top first (`go_back` in `main.gd`):
1. A pop-up, pick list or the top bar's menu closes as if declined: the task editor cancels, a question is answered no.
2. The talk with Alistair does what its own Back does; where it has none, at the hello and the first question, it's "Later", so no answer is lost.
3. The Shop closes a pull's results, then goes to the camp.
4. Any other page, expanded or not, goes to the battle with no tab open.
5. From there it leaves the app, saving first.

While the on-screen keyboard is up, Android closes it itself and the game isn't told.

**Everything new that opens must close with it,** one step at a time, never losing what the player made or was paid:

| New thing | What it needs |
|---|---|
| A pop-up or pick list | Nothing in `go_back`, as long as it's a `Window` that takes `canceled` (or being hidden) as "no". Never make one that can only be answered yes |
| A tab | Nothing: it goes to the battle |
| A page inside another, as the Shop is in the camp | A step to the page it's in |
| Something that opens inside a page or over the battle without being a `Window`: results, a talk, a choice in steps, a full-screen scene | A step of its own, before the page's. It does what its own Back, Later or Done does |
| Something that must not be cut short, as a fight in a dungeon would be | A step that asks first, rather than one that does nothing |

Each gets its line in `tests/test_back.gd`.

## Collection tiles
The tiles of the Gear and Skills grids (`CollectionTile`) all read the same way: a frame in
the grade color (gear: a border of its own), the level in the top-right corner, a cyan **E** when equipped, a bar under the tile with the
copies toward the next level or merge (gold once only fusing is left), and the name below for skills. Tapping a
tile opens its details in a pop-up (`DetailDialog`): the name in the band, the icon in a socket, what it does, a copies bar,
and its actions (Equip, Level up or Enhance, Merge, Awaken, Fuse). The game behind it dims, and tapping
outside the pop-up closes it. The Gear grid has no names at all: one row of four tiles per grade with
a line between grades, locked items as dark silhouettes.

**Gear has a drawn border** (`UITheme.gear_border`) on its tiles, in its pop-up and among the Shop's results. The frame is the grade's [material](ART_DIRECTION.md#the-grades), calm and neutral; the grade's color is an accent on
it: a thin line, a point at each corner and the crest. It grows with the stars: ★1 is the bare frame, ★2 adds the corners, ★3 the crest (a skull, a halo, an eclipse), ★4 the rest of it (horns, wings, rays) and a foot.
The user turned down louder ones, with spikes or patterns all round or the frame itself in the grade's color. Ornaments reach past the tile, so tiles stand about 24 px apart at 3×, and it's drawn only at whole multiples.

## Rows learned level by level
Training's drills and the Techniques share one row (`UpgradeRow`): the picture at 2× in a dark frame edged in the group's color, the name with the level at its right,
what it gives now and next in green ("+12 → 13% ATK"), a bar of notches in the color, and a button that is only the price. A row that isn't open yet keeps its picture in the
dark and says what opens it. A group has one color, on its rows' edges, bars and faint tint: Body crystal cyan, Heart red, Steel blue, Ember orange, Oak green.

**Techniques** has the four Forms in a gold-tinted slab on top, with a Farming and Bosses switch, and the paths under it: one at a time behind three tabs on a phone, side by
side on a wide screen. A slot's pop-up (`FormPicker`) shows its row's three Forms; a tap picks one and closes it. Three paths side by side leave little room, so what a Technique does must stay as
short as "+4.8 → 5.2% crit chance".

## The Look page
Self › Look (`LookPanel`) shows what a tap would do rather than naming it. The knight stands at the left at 4×, against the stone wall, and never scrolls away. Beside him
are three groups, Keepsakes, Clothes and Face: one at a time behind tabs on a phone, side by side on a wide screen. Each choice is a slate slab with its name at the left and the pick's at the right.
- **What he wears** is a tile with him in it (`LookTile`, a collection tile): his whole figure at 2× for keepsakes and armors, his head at 3× for hair. Armor has its
  grade's color for a frame, and what's equipped has the cyan **E**.
- **A color** is a swatch of that color with its second shade along one edge (`Swatch`). A choice that isn't a color is a word on a dark plate.
- The tiles keep only the one frame he stands in of each sheet, and are first filled one a frame. A `HeroSprite` in each would hold every owned armor in memory.
- The pick has a gold edge, and nothing else does: what's only owned is grey-edged and lit. Three to a row, always.
- **The gold slab over the keepsakes** is only ever about the piece tapped last: its name, what earns it and how far along that is, or "Earned". With nothing on it says None. It never brings up another piece, such as the next one to earn.
- **A locked keepsake** stands in the dark with its progress under it. A tap doesn't put it on, it only shows it in the slab.
- When a piece hides his hair or cape, that slab says so.

## Picking one of a few
Up to five choices stand side by side as tiles (`ChoiceTile`) rather than in a pick list: an icon or not, the name, maybe a line under it. The picked one is warm with a gold edge. A pick list is for
more than that, or for a list that grows.
- **New task and Edit task** (`TaskEditor`) are three rows of them: the category under its currency's icon, the size with what it pays in that currency, and when the Ledger shows it. Each row's name is in gold
  at the left, and a few dim words about the pick stand at the right.

## Past pages
In a new game it isn't in the menu until [Alistair brings it](ALISTAIR.md#the-book).

The calendar (`JournalPanel`) is slate, and gold is what he earned: a day has five notches, one for each task toward its chest, and turns gold when they're all lit. The day on show has a bone-white
edge, today a cyan one. Days to come are only a number, unless a holiday marks them. Crimson stays out of it, as it's the main button's.
- **Holidays:** every day Vesper and Alistair dress for one has its border (`Wardrobe.theme`): fir and berries, a vine of sunflowers, a cobweb and pumpkins. So has April Fools', which is only a day. The
  holiday itself has a small picture beside its number too: a carved pumpkin, a fir, a painted egg. The border stands inside the day on show's edge and today's, and is faint on a day to come. A tap on any of these days names it above its log ("Christmas", "Around Christmas").
- The day under it is for reading. The quill brings out a red cross on each task; without it nothing can be taken out. "+ Add a task" opens the list of tasks, and a tap there adds one.

## The Promotion page
One card is about the next rank (`PromotionPanel`): the two crests, the Trial's monster in the land its Trial opens in (`TrialPicture`), what the rank gives, then the stage to reach and the level advised.
It doesn't say how the fight would go, what his own level is or what to work on: the user wants the menus free of such helpers.
- **The monster** is at 3× where it fits and 2× where it doesn't, and one too tall for that shows its head and shoulders. Until its stage is reached it's a dark shape.
- **The ranks under it** go on from there: those still to come, then the earned ones, the latest first. Begin Trial stays under the list.

## The promotion screen
A won Trial opens a screen of its own over everything (`PromotionScreen`), a beat after the monster falls. It's laid out as Slayer Legend's is: the game goes nearly black but stays visible,
"Congratulations!" and the rank's name above, the crest in the middle with light behind it, what it gives below, and "Tap to continue" low down. The first tap (or back) skips to the end, the next closes it;
a tap in its first half second does nothing, as it was meant for what's under it. It waits for an open pop-up to close.
- **The old crest burns away, then the new one makes an entrance of its own,** about what the rank's name means, and its particles go on for as long as the screen is open. The crest's own parts move
  (`crests/parts/`, drawn by [the forge](ART_DIRECTION.md#rank-crests)) and come together into the very crest the game shows, never a picture that only grows.
- **They grow with the ranks,** as the crests do: a plain shield and sparks for Squire, no rays before Griffonheart, and fire, lightning or a falling star at the top.

| Rank | Its entrance |
|---|---|
| Squire | A plain shield drops, two hammer blows put the chevron on it |
| Sellsword | Two swords clash, the buckler lands on them, coins fall |
| Vanguard | Three spears go up one by one, the red cloth is tied round them |
| Knight | Light falls on the shield, the sword comes down it, the shield takes wing |
| Griffonheart | It stoops out of the wind on folded wings and throws them open; feathers fall |
| Runeblade | Two crescents close on the falling sword, its runes light one by one |
| Oathsworn | A gold ring is drawn, the cross closes on it, a stone seals it |
| Nightwarden | Stars come out, the moon fills, a lantern is let down and lit; fireflies |
| Dawnbringer | The sun comes up, its rays break out |
| Champion | The laurel grows leaf by leaf, the stone is set, leaves rain down |
| Dragonsbane | Eyes open in the dark, the dragon rears up, the sword comes down on it |
| Stormcrown | Rain; lightning finds the helm, and the last bolt is the crown |
| Cinderborn | Embers gather into a coal, a pillar of fire, and the phoenix in it throws its wings open |
| Deathless | Two lights in the dark, a grave fire with the skull in it, and its crown comes down |
| Doomseer | Eyes blink in the dark, plates close into a diamond, the great eye opens, looks round and blinks |
| Voidbreaker | The dark cracks, a rift tears open, the pieces of the ring are dragged round it |
| Legend | A star falls, white wings take it up, and it's crowned |

- Crest, particles, fire and light share one grid of 6 screen pixels per art pixel. The fire, light and burning are shaders; the particles are drawn as whole pixels, as the weapons' are.
- The entrances are laid out for 720×1280. On a taller screen, what comes from past its edge starts farther out (`_from_afar`).
- Each entrance is data in `PromotionEntrances`, which says what every field does; `PromotionScreen` plays it. [`/new-promotion`](WORKFLOW.md#chat-shortcuts) makes or changes one. At most three flashes a second, and only soft ones close together.
- Settings › Cheats plays any of them, and so does the screenshot option `promoted=N`.

## The region map
A banner for each land (`RegionMap`, `LandBanner`), and under an open one its stages. An arrow at a banner's right says that a tap opens or closes it. A stage he can go to is only its number, the
one he's in stands on a gold plate, the next boss has crossed swords, and what's locked is dark with a padlock. To the front is the one crimson button.

## Red dots and held buttons
**Red dots** mark where something can be done: a ready chest, a drill to train, unspent level points, a
favor to claim, an open promotion trial, a gear merge or upgrade, a skill to level, fuse or slot, a Technique to buy or a Form to pick, the Shop's free pull, or enough for an x30 summon (on Camp and over the shop's door there), and Last Light while it waits (on Camp). They
sit on the bottom tabs, the sub-tabs and the tiles themselves, and come from `Alerts` (`scripts/systems/alerts.gd`).

**Upgrade buttons repeat when held** (Growth rows, Training, Techniques, Enhance, skill Level up), speeding up the longer
they're held (`UITheme.hold_repeat`).

## Font
**DotGothic16** (`assets/fonts`, SIL Open Font License) for all text, in a bold cut made by
`tools/art/bold_font.py` (the original's one-pixel dotted strokes look thin and grainy on a phone). The original gives every letter the same width, which
left holes around narrow ones ("sk i l l s"), so the bold cut gives each the width it's drawn at. Its
slightly Japanese pixel shapes suit the VRMMO mood. Headings are the same font, larger, in gold with an ink
outline; a blackletter display font was tried for them and was too hard to read on a phone.

## Words
- Say what a thing is or does in words that make sense the first time, without the rest of the game in mind: "Winning takes 40s, and you'd last 25s.", not
  "you need 40s, you'd last 25s".
- One space between words, and " · " between facts in a line. Never two spaces to set things apart.
- Numbers that change all the time and have something beside them keep room for the widest digits (`CurrencyChip`), since a 1 is narrow and a 4 is wide.

## Readability on a phone
The game is laid out on a 720 px wide canvas, which is about 1.75 px per dp on a
typical phone. So:
- Text is never smaller than 22 px (`UITheme.MIN_FONT`, about 12.5sp); body text is 24–26 px. Secondary text
  uses `DIM`, which still has 6:1 contrast on panels; a shade darker (`DIM.darkened(0.15)`) falls under the 4.5:1 that text needs there. Text over the battle or on tiles gets an ink outline.
- Lists scroll by dragging anywhere on them, buttons and tiles included; a drag never taps what it started
  on (`TouchScroll`).
- Anything tapped aims for 48dp (about 84 px) of touch area: the price buttons of Growth, Training and the Techniques, Stats' +1, the region map's stages and the switches and pick lists of Settings are 84 px tall, Challenge is a slim plate that takes taps over the stage plate's full height, a page's footer buttons
  56–60 px with space around them, task rows 84 px, with the check box taking taps over the row's full height, and the bottom tabs 96 px.
- Screens of any size get the same physical size of art and text (`ScreenFit`): the canvas is at least
  720 × 1280 and grows to about 280 canvas px per inch of glass when that adds at least 20% (`MIN_GAIN`),
  so a much bigger screen (a foldable opened up) gets more room instead of bigger pixels, while ordinary
  phones keep the plain stretch. Folding or unfolding re-fits at once. Settings › Cheats shows
  what the phone reports; screenshot option `device=` renders the screens in `ScreenFit.DEVICES`.
- The menus with the tab bar take a set share of the screen's height and the battle the rest, on any
  screen (`main.gd`: `HOME_SHARE` for the home pane, `MENU_SHARE` for an open tab): the road stays at the bottom of the battle and more sky shows above,
  under the stage plate. On a wide screen the six skill slots stand in one row.
  A wider battle shows more road behind the knight; enemies still walk in at the right edge.
- On a wide screen the menus add columns rather than stretch (`ReflowGrid`): task rows and Growth rows go two across, Training's two halves stand side by side,
  the Gear grades sit side by side and the skill collection widens. Pop-ups
  keep their phone width. The expand
  button in a page's header lets the menu take the battle's space too, leaving a one-line strip with the
  stage; the same button brings the battle back.
- [The camp](CAMP.md) is a picture, laid out for a phone and going on past it on other screens.
- The Shop has the camp's space too, so its header has no expand button. Its four banners fit without scrolling from a 16:9 phone up; from 1000 px wide
  Vesper stands beside them (`ShopPanel.WIDE`). The wares and a pull's results take the same room there (`WARES_WIDTH`), so she never moves or changes size.

## Changing the menus
1. For a new page or pop-up, a change to how a page works, or a page that feels off, look up the rules that apply with the `ui-ux-pro-max` skill. It finds usability problems; this document decides the look.
   Not needed for wording, colors, small fixes or art. A rule from it that the user approves is written down here.
2. Before a visible redesign goes in, show the user the page before and after, side by side, made in a copy of the project, and wait for their pick. A small fix they asked for goes straight in.
3. Use the pieces above before drawing a new one. A new piece goes in `ui.py` and in the table. A new page's icon follows
   [the menu icon look](ART_DIRECTION.md#the-menu-icon-look).
4. Take screenshots of the page on a phone and opened wide (`tools/dev/screenshots.sh one`, options `device=` and `expanded`), with a rich save (`rich`) and an empty one.
5. Check that text is at least 22 px, taps have room, and nothing is cut off with long names or big numbers.
6. Check that [the back button](#the-back-button) closes whatever is new, one step at a time, and add it to `tests/test_back.gd`.

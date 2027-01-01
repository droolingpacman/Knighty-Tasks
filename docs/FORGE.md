# The Forge

`tools/art/forge.py` draws pixel art in the game's look from code: free, offline, and the same every time. `/forge` is the recipe for using it; this is how it should draw, and what has been learned.
When to use it and when [PixelLab](ART_DIRECTION.md#with-pixellab): [Which tool first](ART_DIRECTION.md#which-tool-first). What's next for it: the [roadmap](ROADMAP.md#the-forge-put-it-to-work).

What it draws is kept in `tools/art/forged/` and is a **sample** until the user picks that very piece for the game. The fourteen [lands](ART_DIRECTION.md#biomes), the [rank crests](ART_DIRECTION.md#rank-crests) and the crests of the [gear borders](MENUS.md#collection-tiles) are in it, each drawn by a script of its own, and so are the Ledger's flame and pin, the menus' padlock and the holidays of Past pages; the rest wait. Some of them:

![Forged pieces](screenshots/forge.png)

## Three ways to draw
Choosing right matters more than anything after:
- **Sculpt** what has a clear build: tools, vessels, jewels, furniture, wood, stone, metal, machines, bones. `forge.py` takes simple solids, each of a material, and does the light, tones,
  seams, outline and grit.
- **Pencil** what's soft or alive: faces, bodies, wings, hands, fur, and icons that must be exact. `forge_draw.py`'s `Sheet` takes flat planes, each at one step of a material's tones, one
  layer to a body part. Sculpted, the same things come out as balloons and tubes, like a toy.
- **Draw over what's there** to better a picture the game has (`forge_tent.py`): lay the new parts on the old picture and leave its good parts alone, pixel for pixel. Redrawing them loses more than it gains.

**Good at** camp props, gear and tool icons, armor icons, wood, iron, gold, stone and bone. A **land** has a kit of its own (`forge_scene.py`): skies, peaks, cliffs, trees, woods, bricks, fire, lightning.
**Fair at** a creature or a suit of armor on the knight, at many times the work: a boss is some nine hundred lines of hand-placed
planes. **Leave to PixelLab** people's faces, foliage, and attacks and deaths of anything big.

## The rules it draws by
Good for any art made here. The name in brackets is what does it in the code.

**Light and color**
- Light from the upper left and a little in front. Undersides and folds go dark, and parts throw shadows on each other. It falls off over the whole piece, bright at the upper left and dark at the lower right,
  so that the piece is lit as one thing and not part by part.
- 5 to 7 hard tones to a material, no blur: shades lean cold or red, lights lean warm. White only as a small glint, and only on what's glossy.
- Clean patches of one tone beat soft in-between tones, though the library has far more colors than ours: blends added to match its numbers lost to the plain version in 11 icons of 12.
- A dark material's last tones come late and close together (`cast_iron`): in a big step, its light is a slab with a hard edge.
- All materials share their deepest shade, which holds a piece of many materials together.
- Browns and golds stay deep; cream is for the last tone only.
- What glows by itself (`vessel`'s `hot`) keeps its color: one light patch in the middle, and its light on the walls round it. Pale all over, it's milk.

**Lines, wear and detail**
- A near-black outline, filled at the corners so it reads heavy, and a dark seam wherever one part stands before another.
- Wear is placed, not sprinkled: a few nicks well apart, each a short dark stroke with light on its lower lip, and none on a part too small to carry it (a handle, a rim). Even speckle looks
  like a filter.
- Under about 8 pixels wide a thing is drawn by hand, pixel by pixel (`stamp`): a ladle, a sprig, the ends of logs. Sculpted, it's a blob.
- Lean or set down a thing that would hide another's outline: the anvil only read once its hammer stood beside it.
- Small things hang and stand before a wall in soot, dark but with its bricks just showing: against bare stone they're lost, and before plain black the wall is a hole.

**Wood and cloth**
- Wood runs from near-neutral darks through a rich brown to gold lights. Greyish all the way up, it goes muddy and parts melt together.
- Grain runs along a board. One that lies down has to say so (`lies="x"`), or it's grained across and turns to speckle. Its worn patches run along it too (`board`, a material's `streak`): round ones are blotches.
- Edges of wood and stone chip: a few notches of ink cut in from the outline, and ends split along the grain. The outline itself stays whole.
- No mark reads on a narrow, grainy board, so a sign has cracks along its grain and no writing.
- Hanging cloth is a wide strip with folds down its length and a torn hem (`cloth`), never a tube or a thin strap.

**Stone**
- Walls are cut stone with joints one pixel wide that never break, and light along the top of each stone (`masonry`). An arch is a ring of lighter wedges with a keystone (`arch`), and the wall round it stays plain, or neither reads.
- Walls that things stand before are of few, large, calm stones (`cut_stone`), and a worktop juts out well past them. Small worn stones behind pots are noise.
- Loose stones are few, large and flat-faced (`rock`): small round ones turn to rubble.
- What's carved (`carve`) is dark, with light on the lip below and right of it; a wide cut may show a lighter floor. It leans with the stone and its edges stay worn, and the face round it is calm and light (`stains` low).
- Moss is one mass over a top edge that hangs down a little (`overgrow`), not patches here and there.

**Fire and pots**
- Fire is one body of tongues, no two alike, red at the rim and pale at the core (`fire`): separate flames look like candles. It lights what's round it (`lamp`), or it looks pasted on.
- A fire under a pot lights only its belly, in a thin curve; in a hearth it stands forward, so the arch catches it too (`fire`'s `front`). Too strong, or with a straight top edge, it looks like rust.
- That fire stays low, with ink between its tongues. The user turned down tall flames that lick the pot, though a reviewer had picked them.
- A pot or pan tips its mouth toward the viewer so what's in it shows (`vessel`). Seen as it would really stand, it's a dark slit.

**A body drawn with the pencil**
- A few big planes that turn with the muscle, never a ball with a shine or a grid of them. Lines only where one thing overlaps another.
- One light over the whole of it, whatever each part is made of. A flame or a lamp warms only the edges that face it.
- Its joints show: shoulder, elbow, wrist, separate fingers with knuckles. A limb without them looks stuck on.
- Skin breaks up a little where two tones meet (`Sheet.grit`, about 0.55); at 1 it looks like dithering.
- Legs and feet carry it: about as long as the trunk, and wide enough to stand on.

**An armor's or a skill's icon**
- An armor is a round shoulder on each side, well clear of a narrow chest, with one tall thing growing from it (antlers, ice). Shoulders that merge with the chest make a lump, and a rim across the middle of one makes an eye.
- A skill's frame shows only the inner 26×26 px, so the piece is made to fit that (`fit` 22 to 25), and looked at in its frame.
- Blood hides a point: a hook with a red tip was taken for a lipstick.
- Lightning is hand-placed, beside the thing and never across it: white against pale metal, it breaks both.

**A rank's crest** (`forge_crests.py`; the user's picks first, then what blind reviewers agreed on)
- **A shape of its own beats a face or a shield.** Left alone, every crest drifts into a helm that faces us with pointy bits at its sides, and reviewers like each one: the user turned that whole set down. Ask what thing the rank's name is
  (a lantern in a moon, a phoenix, a ring in pieces, an eye in a horned diamond), and give it an outline no other crest has. Of 18, a third at most are faces.
- Closed, rounded outlines beat loose ones: Champion's wreath was better whole than as separate leaves.
- **What the user likes keeps its outline.** Better it inside only, and show that beside the old one: a test that the two have the same alpha is one line.
- One subject that a stranger names at 1x. It fills at least half the width, and all else frames it. A head seen from the side on a shield came last.
- Where it is a face, it's a mask: a near-black socket under a slanted brow with a slit of light in it (`socket`). Dots and squares look startled, a closed line looks asleep. Nostrils and a full grid of teeth turn it into a cartoon.
- One brightest spot on the middle line, a cut stone or the eyes. A blank bright disc there is a hole.
- What stands before something differs from it in brightness, not only in color. The first Dawnbringer was gold on gold, and its face was mud.
- Big planes in light, middle and shade inside each plate (`shade`), not only a lit edge round it.
- Bone and metal lean toward the halo's color. A tan skull in a green glow looked pasted in, and the same skull in green bone (`cold_bone`) won.
- Wings, horns and rays are few, longest at the top, and grow from behind the subject (`wing`, `rays`). Small even ones make a cog, a comb or fuzz.
- The edge light stays on edges that face up. The halo's color drawn round every plate looked like wire, and lost each time.
- The halo starts at Griffonheart and reaches further with rank. Low ranks are plain: iron, wood and leather, no gold hilts or red grips on a sellsword.
- Look at the whole set at once. Neighbors differ in halo color (Doomseer's is bluer than Deathless's), and no two share a build: Knight took the green winged shield, so Vanguard is three spears.
- Weapons are whole: a blade, a guard, a grip, a shaft that comes out on the other side. Cut off by a shield, they're scraps.
- Small cracks, scratches and teeth turn to noise at 2x: two long gouges beat many short ones, and a skull won without its cracks.

**A land**
- Every glow, haze and sky steps from tone to tone in clean bands, with only a little dither where two meet (`SOFT`). Much of it looks like a net, and makes bark, moss and cloud look blurred and smeared.
- Bark, rock and cloud are drawn as what they are, never as soft noise: plates with cracks between them (`trunk`), broken faces (`cliff`, `broken`), banks with a flat foot and a heaped top (`clouds`), round heaps that run into one another (`billows`, whose `blend` is small: a hard crease between two makes stones of them, and too much makes a smear).
- Everything stands on something. A trunk widens into roots, crystals and spears come up through rock or snow, and grass grows over the foot of whatever has been there long. What's seen from the road stands side-on with its feet on one line: a prop
  turned at an angle looks pasted on.
- What repeats far off (books on a wall) comes in sets of nearly one color and height, with a passage here and there for the eye to rest on. Each in a color of its own is confetti.
- A building is lit from one side: its tower throws shade on what's behind it, its eaves on the wall, and its windows are set deep.
- Things are square or they've fallen flat. A picture slid sideways to lean looks broken, so a toppled bookcase is turned a full quarter and lies on the floor.
- Nothing is cut off straight at an edge: shelf mushrooms are round at both ends, and stand on the face of the trunk as well as its sides (`bracket`).
- Smoke rises from the whole of what burns, spreads and leans with the wind. A mountain runs out from its top in gullies, and spreads at its foot.
- A lamp's light lies behind the post that holds it, so the post stands dark on it. A landmark far off keeps a color of its own at its top, a roof or a sail, or it melts into the hills.
- A landmark shows whole, down to the ground, in a tone of its own, with nothing before its door and the mist thinner round it. A pole or a bolt has open sky behind it.
- What runs over flat ground (lava, a stream, a road) wanders and widens toward the viewer. Straight, it looks like a beam of light, and in steps, like a stair.
- Rubble is a few heaps of large, flat-faced rocks where a slope runs out, each with a dark edge. Many small blocks look like bushes, and round ones like potatoes: they're sharp-cornered (`block`), of another stone than the slope, and the lava lights the side that faces it.
- Snow on a steep, smooth peak runs down in tongues (`massif`'s `drip`), or it ends in a straight line.
- Leaves are round and of one size. Stretched into sprays, to tell one tree from another, they looked smeared, and bigger or smaller ones were no better.
- Neighboring crags each have a grain of their own (`massif`'s `folds`): the same slant on all of them is wallpaper.
- An arch leads somewhere (`passage`): the thickness of its wall, a floor, and a stair, shelves or a barred window at the end. Plain black is a hole, and a plain patch of light a tombstone.
- A roof meets a tower in one straight seam, with a narrow, even strip of shade.
- Few things in front, with room between them, and what matters stands against open sky or a much lighter hill.
- What should move is left out of the still layers and drawn as a piece of its own, in frames (`flying_book`).
- What's far takes on the color of the air. The higher contrast is kept for the fighters: only they have a black outline, so a forged piece loses its own when it's set in (`Layer.put`).
- Repeated things differ in what they are, not only in their seed: each floating island carries something else, each house has its own width, door and mark, and peaks come in uneven groups. Trees stand old
  beside young, some near one another and some far apart: three of a size at even gaps look like an orchard.
- Each treetop has an outline of its own (`treetop`: a few masses run together under one light), but stays full and heavy on a straight, sturdy trunk with short boughs. The user turned down separate pads of leaves on long,
  bending boughs, though reviewers had picked them every time.
- A thick tree is one piece, roots to boughs (`oak`). A trunk laid over boughs drawn apart jumps sideways where they meet. A mountain has several summits on one skyline (`massif`), never one triangle; on a narrow crag its crests hardly wander (`stray`), or its sides break up into blotches.
- Where a mountain meets a plain, its slopes run out into it and break up into scree. A straight line there cuts it off, a smooth fade is a smear, round lobes are a curtain's hem, and little peaks in front of it look like tents.
- What stands far belongs to the far layer whole: the layers scroll at their own speeds, so a chain hung in the near one comes off its island, and an arch in the sky slides off the columns that should hold it.
- Each land has a landmark no other land has, in its own shape and material, not one building with another roof or color. The user turned down a round stone tower used in six of them, so the kit has none; only the Ashen Keep has a castle.
- What hangs or spans is tied at both ends to something drawn, a broken bridge too. One that stops in the air looks like a mistake.
- The brightest spot is up in the sky, not at the fighters' height, and a pale enemy needs a darker land behind it (the Frostpass).
- Look at it with the knight and an enemy in it (`forge_lands.py --preview`), and across the seam where it repeats. The sky's top row is all one color, since it fills the screen above on a tall phone (`Layer.even`), and the
  top of every layer sinks into it (`lost`): smoke, a trunk or a vault that runs on to the edge would end there in a straight line.

## Is it better?
- **The user decides,** and doesn't always agree with reviewers: show every changed piece beside the old one, and put the old one back when it's preferred.
- **Reviewers who don't know which is new** come before that. `--pairs` puts each piece as it was last kept beside the new one, left or right by chance. What wins is kept exactly as they saw it: any later change, however
  small, is compared again. Reviewers lean toward one side: a close win counts once it holds with the sides swapped.
- **Tell reviewers what the user likes and has turned down,** in the user's words. Without it they reward what's tidy and alike, and five of the user's favorites were lost that way for a round.
- **Several ideas for one thing** go in a row with `--choice OUT SEED NAME,NAME`, lettered and shuffled, the turned-down one among them. Give the second reviewer another seed. Draw three ideas that differ in kind before bettering any: the
  first idea bettered seldom beats a new one.
- **`--check` measures** a piece against the library (dark enough, enough contrast, not too bare, no stray pixels and so on). One fault is common in the library itself, three are rare. The icons drawn in code before
  PixelLab have three to six each. Numbers closer to the library's don't mean it looks better, and it can't tell whether a thing is recognizable or handsome.

**Where it stands,** out of 10 by blind reviewers: its icons about 7.5 beside the library's 6, its camp props about 7 to 7.5 beside 6 for the ones in the game, its signpost 7 to PixelLab's 7.5. They can still often tell which are
the forge's: cleaner and more regular than the rest. Its fourteen lands were each preferred to the game's old ones, about 7.5 to 4, and after several more rounds the user made them the only ones.

**What the user has settled**

| Piece | Liked | Not liked |
|---|---|---|
| Gravestone | The worn, leaning cross, on dark stone (`gravestone`) and pale (`gravestone_pale`) | A cross with straight edges |
| Cooking spit | The kettle as it is | A thin hoop from the chain to the rim, with the far rim in shade; reviewers had preferred it |
| Straw dummy | Black stitches | |
| Gear border crests | The pencil's, for nine grades, small enough to stay clear of the item (`gear_crests.py`) | The pencil's bent plate for Rusted: the plain one with two bolts reads better |
| Signpost | PixelLab's finish of it, `candidates/forged/sign_101.png`: the guide for the forge's wood, light and chipped edges | The forge's own, also with its grain made calmer |
| Cauldron | The pot in `cast_iron`, over its first, low fire | Tall flames licking the pot, and their hotter light on it |
| Stove | Large calm stones, a worktop that juts out, and a warm arch (`hearth_stone`) | An arch as grey as the wall |
| Antlered, Rimeguard and the Wreckers' Coast | All three, kept for [later](ROADMAP.md#the-wreckers-coast-a-new-land) | |
| The knight's tent | The same tent grown cozy (`cozy_tent`) | A flag on top; another tent in its place |
| Rank crests | The halo and the cut stones of Slayer Legend's Mithril, Orichalcum and Blue Abyss. Doomseer's eye in a diamond that's neither shield nor face, Stormcrown, Champion's round wreath, Squire's one chevron and Sellsword's buckler, all with the outlines of their first drafts; Deathless under a crown; Cinderborn's phoenix, over a coal on fire; Runeblade's sword between two crescents; Duskwolf, a wolf's helm, kept for [a later rank](ROADMAP.md#six-more-ranks-and-the-stages-to-hold-them) | Later versions of those five, though reviewers preferred them: Doomseer and Stormcrown as helms with jagged sides, loose laurel leaves. A set that's nearly all faces and shields. The first Knight (a helm with a plume), Dawnbringer (an all-gold mask), Deathless (a boxy skull) and Griffonheart (a beak with no face). Banneret, its name and its flag, and for its place a stag's head (Staglord), a raised gauntlet (Ironhand) and a castle gate (Gatekeeper) |
| Lands | All fourteen, now the game's; the Hollow Cathedral from the start | Blurred bark and clouds; a wagon that seems pasted on; mushrooms cut off straight; slanted bookcases; the same castle, door or red X again and again; a crowded foreground; a flat-topped volcano with a thin plume; trees whose trunks shift sideways, or that stand evenly spaced; treetops all of one shape; bendy trunks and spindly boughs |
| Bosses | | A bell for a boss; a sculpted face, which looks like a toy |

## What building it taught
**About drawing**
- Pixels placed one by one, with no model behind them, came out flat; the old hand-drawn icons all fail `--check`. Building the thing first and letting rules light it is what closed most of the gap.
- **The best teacher is one good picture of the same thing.** PixelLab finished the forge's signpost without moving its outline by a pixel, so the two could be laid over each other, and wood, light over the whole piece, chipped edges and
  shared shadows all came from that one comparison. The walls came from the stone of the camp's shop. Look at a picture and write the rule down; never train on it.
- Fix the tool, not the piece: a fault seen in one piece (cloth like a pipe, stones like rubble, flames like candles) was usually in all of them, and the new shape helped every one.
- When touching up doesn't help, change the way it's drawn. The demon only worked once he was drawn in layers instead of sculpted, the knight's tent once it was drawn over the old one instead of made new.
- A piece is judged at the size it's seen. What looks like texture enlarged is often noise on a phone.

**About working**
- One number (a glow, a tone) is settled fastest by drawing four to six values side by side in one picture and picking by eye.
- Change one thing at a time. A new cloth lost the signpost its review though its boards were better, and only the reviewer's reasons told which was which.
- After a change to `forge.py`, see which files in `forged/` changed: a stronger glow meant for one fire also altered the lantern and the tent.
- Whoever drew a piece likes it too much. Twice the version called the best yet was the one the user sent back.
- Reviewers find what's unclear, broken or pasted on. They're poor judges of taste, and their remarks on what already won aren't orders: following one ("the edges are ragged") spoiled the gravestone.
- **Two reviewers, each with the sides swapped.** When they split, it isn't better yet. The foot of Emberhold's volcano took four ideas (little peaks, a fade, round lobes, scree), and only the one that won both ways stayed. Once they
  split over details everywhere, stop: the user playing it finds more than another round.
- **A land is judged in the game, moving, on a screen as wide as a phone's.** The Kingswood's trees seemed to shift, and redrawing them couldn't cure it alone: half the fault was in how the game drew the pixels (`even_pixels.gdshader`).
- Mending one thing can spoil its neighbor, so after each change look at the whole land and at its seam, not only at what changed.
- A big change goes in behind a switch in Cheats first, so the user can play both. Once they pick, the old one goes whole: its script, its files, the switch, and its setting into `RETIRED_SETTINGS`.
- Small steps, shown often. Two or three changed pieces a round are easy to compare, and easy to take back.

## From the forge to PixelLab
PixelLab is best at finishing a picture that's already right, so a forged piece makes a better start than words: the shape, pose and colors are settled for free, and the generation goes on the finish.
1. Forge the piece until its shape and colors are what's wanted, and keep it (`forge.py NAME`). It must be one picture, at least 32 px each way.
2. `python3 tools/art/pixellab.py --refine NAME SEED SEED [--words "a war bell"]`: 1 generation a seed. The tries go to `candidates/forged/`, and side by side after the forge's own in `NAME_tries.png`. It stops if too few generations are left.
3. Show the user that picture, the forge's own included, and let them choose. Shape and place hold to the pixel; the light gets stronger, edges get splits and chips, and colors come out warmer than they went in, whatever the
   words say. So forge a piece a shade colder and greyer if its color matters. In the one tried so far the user liked it as it came, warm wood and all.
4. A PixelLab pick is copied to its place in `tools/art/pixellab/<folder>/`, and its image in `images.json` gets `"edit_of": "forged/NAME"`, the seed, the words, and `REFINE` from `pixellab.py` as its `"style"`: without that a redraw would leave the words out. The script that makes that kind of art then picks it up as any other.

**Not for training:** PixelLab's [terms](https://www.pixellab.ai/termsofservice) forbid training a model on its pictures without its written leave, so nothing here learns from them.

## Files

| In `tools/art/` | What it is |
|---|---|
| `forge.py` | The materials, the shapes, and how a piece is lit and inked. All its commands are listed at its top (also needs numpy) |
| `forge_draw.py` | The pencil |
| `forge_tools.py` | The commands: drawing, boards, pairs, measuring |
| `forge_pieces.py` | Icons, two armors, three skills, the Ledger's flame and pin, the padlock, small things and a mimic, and the list of every piece (`PIECES`) |
| `forge_holidays.py` | The eleven holidays at 14×14, for their days in [Past pages](MENUS.md#past-pages) (`day_...`) |
| `forge_camp.py` | A tent and the camp's props |
| `forge_tent.py` | The knight's own tent grown cozy |
| `forge_land.py` | A land kept for later, the Wreckers' Coast: its five layers, and the whole of it in one picture. Older than the kit, and drawn without it |
| `forge_scene.py` | The kit for lands: their sizes, a layer that wraps, and what's painted in one |
| `forge_lands.py` | The game's fourteen lands, five layers each (`land_...`), and the library's flying book, written to `assets/sprites/world/`. `--preview OUT.png` shows each with a fight in it, `OUT.gif` the library with its books on the wing |
| `forge_crests.py` | The rank crests' own kit (`Crest`: beveled plates that mirror, planes, wings, rays, sockets, stones, a halo) and the game's 18 crests (`crest_...`), which `crests.py` puts in the game. `forge_crests.py OUT.png` shows them beside those in the game now |
| `forge_starfallen.py` | A grade of armor past Wyrmforged, and its sword |
| `forge_demon.py` | A greater demon |
| `forged/` | What they draw, never edited by hand |

---
name: forge
description: Draw new pixel art in the game's look for free, by sculpting or drawing it in code. Use first, before PixelLab, when art needs a new icon, prop, item or simple creature, when an idea should be tried out before PixelLab finishes it, or to better a picture the game already has.
---
The forge (`tools/art/forge.py`) does the light, tones, seams, outline and grit. Your work is the **sculpture**: what the thing is, its silhouette, its parts and their materials.

Read [The Forge](../../../docs/FORGE.md) first: its rules, what to sculpt, what to draw with the pencil, what the user has liked and turned down, and what to leave to PixelLab. If the request is on that last list, say so,
and offer the nearest thing with a clear build (a helmet for a person), or [PixelLab](../../../docs/ART_DIRECTION.md#which-tool-first).

**What it draws is a sample until the user picks that very piece:** until then it stays out of `assets/` and of the scripts that write there.

1. **Look.** `python3 tools/art/forge.py --materials OUT` and `--show OUT`, and the library art it will stand beside. Read `forge_pieces.py` for a piece built like yours, and the helpers' docstrings in `forge.py`.
   *Done when* you can say in one line what it is, its silhouette, its two or three materials and its one bright spot.
2. **Make it,** in one of four ways.
   **Sculpt it** as a function in `forge_pieces.py` (the camp's in `forge_camp.py`), listed in `PIECES` or `CAMP`. Units are free, since a piece is scaled to fill its frame; about 30 across keeps one unit near one pixel of an icon.
   - Silhouette first: it must be known by its outline alone at 32 px. One object, tilted (`turn(z=...)`, `yaw`, `pitch`) rather than flat on, unless it's an emblem.
   - Parts under 2 units wide vanish. Hand-place small things that matter with `stamp`, and exaggerate the rest: thicker handles, bigger rivets, three teeth instead of eight.
   - Break bare areas over about 8 px with a band, a crack or a stain: `carve(tube(...).size(1, 1, 30))` cuts a line.
   - Neighboring parts differ in material or in brightness (`tone`), or they melt together.
   - Use what's there: `fire`, `cloth`, `rock`, `masonry`, `arch`, `vessel` (it bubbles with `"bubble"`, glows with `hot`), `overgrow` for moss, `carve`. A board or beam that lies down gets `lies="x"` (or `"z"`), so its grain runs along it.
   - A skill's icon shows only its inner 26×26 px: give it `fit` 22 to 25 and look at it in its frame (`skill_icons.tile`).
   - `kind` is the library it's held against (`icons`, `props`, `creatures`); scenery and creatures stand on the `ground`; creatures face left.
   - Rope, banners and other thin things: draw them over the finished picture with the pencil, as `forge_camp.py`'s `tent` does. A piece that comes as a picture goes in `DRAWN` with its kind.
   - Moving: take `frame=0`, add it to `FRAMES`, and hold the camera with `spot`. Pose the parts per frame: wind up, strike, settle.

   **Draw it** with `forge_draw.py`'s `Sheet`, for anything soft or alive; `forge_demon.py` is the example. One `Sheet` to a body part, each inked with `outlined` and laid over the last. In each: the whole
   shape in a dark tone, the big planes a step lighter, a few small lights, then `line` only at overlaps. Draw the hard parts (face, hands) first and alone, at the size they'll have, since they decide whether the rest is worth doing.

   **Build a rank's crest** from plates with `forge_crests.py`'s `Crest`, by [its rules](../../../docs/FORGE.md#the-rules-it-draws-by). Write three ideas that differ in kind and in outline (at most one a face or a shield) as functions in its `VERSIONS`, look at them with
   `--show`, then `--choice OUT SEED crest_A,crest_B,crest_C` for two reviewers with a seed each, told what the user
   likes and has turned down. Ask for a score, what each reads as with no title, and the best one's worst fault with a fix. What both pick goes in `CRESTS`,
   what they split on goes to the user, and a crest the user already likes is only changed if the user says so.

   **Paint a land** in five layers with `forge_scene.py`'s `Layer`, as `forge_lands.py` does ([its rules](../../../docs/FORGE.md#the-rules-it-draws-by)), and look at each with the knight in it (`forge_lands.py --preview OUT.png`).
   - `--check` can't measure one. In step 4, stack the old and the new picture, one above the other, for two subagents, the second with the two swapped. What doesn't win both ways gets another idea or goes back.
   - Then see it in the game, still and moving: `/screenshots` and `/capture` with `stage=N`.

   **Draw over it,** when the game has the thing already and it should get better; `forge_tent.py` is the example. Start from the old picture, lay the new parts on it, and leave its good parts as they are.
3. **Look at it, then change the sculpture.** `--show OUT NAME`, read the picture, name the worst thing about it, fix that, and look again. Expect three or four rounds. When a shape won't read, change
   the object or its angle rather than its details. A last stray pixel can be set with `dot(x, y, ...)`.
   *Done when* you'd know it at phone size with no caption.
4. **Hold it against the library.** `--check NAME` until it says `fits`; then `--board OUT NAME ...`, which shuffles it in with the library's, and look for the odd one out. Then ask a fresh subagent that sees only that picture:
   - **A whole set:** say two artists drew the board, ask who drew which and why, and for the five weakest with a fix for each. What it names as the difference is what to work on; a trait all the forged ones share belongs in `forge.py`, not in one piece.
   - **One piece:** set it among five to seven of the library's and ask for a ranking, which one was made another way (a percentage for each) and why. When a part is named twice, redraw it whole rather than touch it up.
   - **A change** to a kept piece or to `forge.py`: `--pairs OUT`, before the new one is kept. Ask which of each pair is better, without telling it which is new. Keep what wins exactly as it was seen: after any later change, however small, compare again.
5. **Show the user.** For something new, the board and two or three versions of anything that matters. For a change, `--before OUT`, also before it's kept. Tell them what the reviewers said, the bad with the good. They have the last word: what they turn
   down goes back to how it was, from git, and what they settle goes in the [table](../../../docs/FORGE.md#is-it-better).
6. **Keep it as a sample.** `python3 tools/art/forge.py NAME` writes `tools/art/forged/NAME.png` (frames in a row), and `check.py` keeps it in step. If `docs/FORGE.md` shows it, run `--screenshot` too. To show how it would look in the game, try it in a throwaway copy of the
   project and send the picture.
7. **Right but plain?** If the user wants it richer than the forge gets it, let PixelLab finish it: [From the forge to PixelLab](../../../docs/FORGE.md#from-the-forge-to-pixellab). Tell them what it costs and what's left (`pixellab.py --left`) first.
8. **Once the user picks it for the game:** have the script that makes that kind of art read it from `forged/` in place of PixelLab's drawing (`icons.py`, `skill_icons.py`, `camp.py`...), then follow
   [Before it goes in](../../../docs/ART_DIRECTION.md#before-it-goes-in).

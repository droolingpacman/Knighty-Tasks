---
name: briefing
description: Make a briefing, a page about the project in the game's look, told by Vesper, to send to someone by text. Use when asked for a write-up, progress report or explainer of the project or of how it's made, or to change or update an earlier one.
---
A briefing is one page in `tools/briefing/pages/`, built into a PDF to text and a web page. The newest page there is the model: read it before writing.

1. **Settle who it's for and what it covers.** Take both from the request. If it doesn't say, a progress report covers what's new since the newest briefing (the date in its footer). Ask only when the reader or the topic is unclear.
   *Done when* you can name the reader, the span of time and the sections.
2. **Gather the facts.** `git fetch --unshallow origin`, then `python3 tools/briefing/facts.py [--since DATE_OR_COMMIT]` for the figures. What was built, asked for and turned down is in the commit bodies
   (`git log --format='%h %ad %s%n%b'`) and the roadmap's "Recently done". Look for one change to follow from request to result, and for pictures from before and after: git has every old screenshot and sprite.
   *Done when* every number and claim you plan to make has a commit, a file or a command behind it.
3. **Write the page.** A progress report or a new topic is a new file, copied from the newest page. A correction to a briefing just sent is an edit of its own file. Follow [the writing rules](#writing). How to put in pictures is at the top of `tools/briefing/build.py`; give a screenshot its commit
   (`COMMIT:PATH`), so the page still builds the same when the picture in `docs/` changes. The date of the figures goes in the footer.
4. **Build it and look.** `python3 tools/briefing/build.py <name> --out <scratchpad folder>` stops if the PDF isn't one page or something is wider than the screen. Read both `_sheet_` pictures.
   *Done when* you have read every line of them for odd wording, ragged captions and cut-off pictures.
5. **Send it.** The PDF with SendUserFile. If you can create artifacts, the `.html` as well: a new briefing is a new artifact, a correction a new version of its own. Say that the web page is private until the user shares it.
6. **Commit the page** with whatever changed in the style or the scripts. The PDF and the web page stay out of git.

## Writing
The reader wants to learn how it was done, so being clear and exact comes before the game's mood. The look carries the mood.
- **Call things what they are:** session, commit, push, branch, context window, subagent, the real file names. Headings name their topic ("How the .md files work").
- **Say how it works,** with a real example or a few lines from the real file. Mark what an excerpt leaves out with `...`.
- **One word, one meaning.** "Skills" are both Claude's and the knight's here, so say "Claude skills" and "combat skills" wherever both could be meant.
- **Vesper speaks in the bubbles,** one or two short sentences in [her voice](../../../docs/VESPER.md#how-she-talks) that still tell the reader something. The text between them is plain.
- **A caption** is a gold label (when, or what) and one plain line that makes sense without the picture beside it. Captions side by side are about as long.
- **The person behind the project is "the owner",** they. The page is public in git: no names, private links or personal details, and task names only from the docs' screenshots.
- Say what went wrong too, and what changed because of it.

## The look
`tools/briefing/style.css` is the [menu kit](../../../docs/MENUS.md#the-kit) at a phone's width. Use its pieces, as the newest page does, before adding one:

| Piece | For |
|---|---|
| `.scene` with `.ves` | Vesper at her counter, first and last (`happy`) |
| `.band` | A section's title with a menu icon |
| `.talk` | Her face in a socket and a bubble |
| `.row` | A slab of text, the usual container |
| `.stats`, `.pair`, `figure` | Four figures; two pictures side by side; a picture and its caption |
| `ol.st`, `ul.road` | Numbered steps; a timeline (`li.q` for a quiet day) |
| `.plate`, `.stem`, `.shelf` | A file at the top of a tree and what hangs under it |
| `pre`, `.scroll`, `.btn` | An excerpt; words to copy (with `#copy`); a link |

It stays one tall page because phones show a PDF's pages side by side, to swipe between.

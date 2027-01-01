# Development workflow

This page covers how Knightly Tasks is developed and released: who does what in a work session, what the
chat shortcuts do, and how builds reach the phone. It also has a quick reference for which session or
chat to use.

Development is done with Claude Code in cloud sessions. Each session gets a fresh copy of the repository
and its own `claude/...` branch. `CLAUDE.md` is the briefing every session reads first, and
[ROADMAP.md](ROADMAP.md) is the shared to-do list that carries work from one session to the next.

## Starting a session

1. Start a new Claude Code session on this repository.
2. Give it one roadmap item, for example:
   > Read the roadmap and start on "Tasks rework".
3. The session works on its own, and asks short multiple-choice questions when a choice is yours
   (style, direction, scope).
4. Every push publishes to the **test** channel, so you can try the work on the phone right away.

One feature per session works best. Start a new session when a feature is done, or when a chat gets long
and starts to lose track. Nothing is lost, because finished work is in git and unfinished work is written
to the roadmap.

## Ideas and bugs

Anything that comes up mid-chat goes into [ROADMAP.md](ROADMAP.md):

- **Ideas**: features or tweaks for later.
- **Bugs**: anything broken, with where it was seen.
- **Next up**: the ordered list sessions work from. Reorder it to change priorities.
- **Check on the phone**: what's built and waits for your verdict. Say what you found and it gets fixed, or say it's fine and it comes off the list.

A small fix can be done on the spot. Anything bigger is written down so a later session picks it up.
Before a session ends, it ticks off what's done and notes anything half-finished.

## Chat shortcuts

Type these in a Claude Code chat on this repository.

| Shortcut | What it does |
| --- | --- |
| `/design` | Settles a feature with you before it's built: says back what you want, offers two or three ways it could go, asks the rest a few questions at a time, and writes down what you picked as steps for later sessions. Name an idea or a roadmap item. |
| `/screenshots` | Takes screenshots of the game to check UI or art changes, or refreshes the screenshots in the docs. |
| `/capture` | Records a few seconds of play as a GIF, plus a sheet of its frames, to check animation and effects or to show a change in motion. |
| `/new-grade` | Adds a gear grade: four weapons, an armor, a ring and an amulet, their art, odds and pacing. Also the place to start for a single new armor or weapon. |
| `/new-promotion` | Gives a rank its entrance on the promotion screen, or changes one: the crest drawn in parts, its story, its particles and sounds, and GIFs to show you. |
| `/forge` | Draws a new icon, prop or simple creature in the game's look, or betters one the game has, free and without PixelLab: name what you want and it shows you a few to pick from. [New art starts here](ART_DIRECTION.md#which-tool-first); PixelLab can finish what it draws. |
| `/save-change` | A checklist for any change to what the game saves, so old saves and rolled-back updates keep working. |
| `/retro` | After a feature: reviews the session and suggests changes to CLAUDE.md, the helpers, the shortcuts or the tests. |
| `/art-batch` | Draws many small pictures at once with PixelLab, up to 64 for the price of 10, and says when that beats one at a time. |
| `/skill-table` | Prints every skill's damage worth against its grade's budget. Use after changing a skill's numbers or adding one. |
| `/sim-year` | Runs the year-long pacing simulation on a few seeds and reports when ranks, gear grades and lands are reached. Use it after balance changes. |
| `/briefing` | Makes a page about the project to send to someone: a progress report or an explainer in the game's look, told by Vesper, as a PDF and a web page. Say who it's for and what it should cover. |
| `/project-map` | Updates the project map, a private web page in the game's look: how the game works, the documents, the folders, how it has been built day by day, the roadmap, and the way to the phone. |
| `/ship` | Publishes the current work to **stable**: runs the tests, has the reviewer check the changes, checks CI, updates `main`, confirms the new stable build and updates the roadmap. It only runs when you type it. |

Built-in commands that help:

| Command | What it does |
| --- | --- |
| `/compact` | Shrinks a long chat into a summary so the session can keep going. |
| `/clear` | Starts over in the same session with an empty chat. |

## Skills from other projects

Sessions also load skills written elsewhere, kept as copies in `.claude/skills/` so every cloud session has
them. `skills-lock.json` records where each came from; `npx skills update` refreshes them (read the changes
before committing).

Two are on in every session. Turn one off for the rest of a session with "stop ponytail" or "stop caveman", or set how far
ponytail goes with `/ponytail lite` or `/ponytail ultra` (caveman has one level here).

| Always on | What it does |
| --- | --- |
| `ponytail` | The smallest change that does the whole job: reuse what the game has before writing anything new, and say what was left out |
| `caveman` | Short chat replies, answer first. Docs, commits, the game's words and questions to you stay in full sentences |

The rest load when the work calls for them:

| Skill | Used for |
| --- | --- |
| `game-feel` | Screen shake, hit-stop, squash and other juice on hits and effects |
| `game-ui-ux`, `godot-ui-control` | Layout that holds at phone sizes, containers, themes |
| `ui-ux-pro-max` | A searchable set of general interface rules: touch targets, contrast, forms, navigation, motion. It has nothing for Godot, and the game's own look in [Menus](MENUS.md) wins over its styles, palettes and fonts. [When to use it](MENUS.md#changing-the-menus) |
| `save-systems` | General save patterns behind `/save-change` |
| `godot-gdscript` | Typed GDScript, and a check that every script compiles |
| `systematic-debugging` | Finding a bug's root cause before fixing it |
| `test-driven-development` | Writing the failing test first |
| `verification-before-completion` | Running the checks before calling work done |
| `retro`, `writing-for-agents` | `/retro`, and how to write CLAUDE.md and skills |

## Helpers

Sessions can hand side jobs to helpers. Each one runs in its own context, so the main chat stays short.

| Helper | Job |
| --- | --- |
| `reviewer` | A read-only check of everything that would go to stable. `/ship` uses it, or ask for "a review". |
| `balance-tester` | The long year-simulation runs behind `/sim-year`. |

Sessions also use general helpers on their own for research, art drawn in parallel, and other noisy jobs.

## Channels and updates

| Channel | Comes from | Who it's for |
| --- | --- | --- |
| **Test** | Every push to a `claude/...` branch | Trying work in progress on the phone. |
| **Stable** | `main`, updated with `/ship` | Builds that are ready to keep. |

- Switch between them on the phone in **Settings › Updates**. How packs, APK updates and the crash
  rollback work is in [Updates](DESIGN.md#updates).
- Builds and downloads are on the [Releases](https://github.com/droolingpacman/Knighty-Tasks/releases)
  page. Each build's progress is on the [Actions](https://github.com/droolingpacman/Knighty-Tasks/actions) tab,
  or from a session: `gh api "repos/droolingpacman/Knighty-Tasks/actions/runs?branch=<branch>&per_page=1"`.
- Cloud sessions can download release assets, but not CI artifacts.
- For testing on the phone, **Settings › Developer › Developer mode** shows a **Cheats** menu (`Cheats` in
  `scripts/systems/cheats.gd`): **Unlock all gear**, **Unlock all skills**, **Unlock all stages** (every stage up to the
  last named area, 32-10; skipped stages pay no first-clear reward and rank trials open), **Fight ...** (the monster of any
  promotion Trial, picked with the arrows, in a fight that promotes nobody; it is sized to the knight, so better gear does not make it easier), **Outfits** (Vesper and Alistair dressed for any holiday, until the game closes), **Bring the book** ([Alistair's scene](ALISTAIR.md#the-book), at the camp), **All skill slots** (a switch: all six at any rank, back to the rank's own when off), **Cat every stage** (a cat by the road), and **Reset to a fresh install** (after a confirm: deletes the save and the journal and
  restarts at the first run, with an empty Ledger; keeps the update channel, developer mode and the
  downloaded update pack). Cheats change the save for real.

## Where things live

| Path | What's there |
| --- | --- |
| `CLAUDE.md` | The session briefing: the always-on rules, and where to find everything else. |
| `docs/ROADMAP.md` | Next up, what to check on the phone, planned, later, ideas, bugs, recently done. |
| `docs/DESIGN.md`, `GEAR_AND_CUSTOMIZATION.md`, `SKILLS_AND_PROMOTIONS.md` | How the game's systems work. |
| `docs/ARRIVALS.md` | The plan for systems that stay hidden until they matter (not built yet). |
| `docs/ART_DIRECTION.md`, `FORGE.md`, `KNIGHT.md`, `WEAPONS.md`, `VESPER.md`, `ALISTAIR.md`, `SHADE.md`, `CAMP.md`, `MENUS.md` | How everything looks, and the recipes for adding more. |
| `.claude/skills/` | The chat shortcuts and skills above. |
| `skills-lock.json` | Where each skill from another project came from. |
| `.claude/agents/` | The helpers above. |
| `tools/` | Scripts that draw the art, make the sound, take screenshots and captures, and build the briefings and the project map. |

# Roadmap

What's next, in order. Each item should fit in one working session and says when it's done. Unsorted
thoughts go under **Ideas**, problems under **Bugs**. The design behind each system is in the other docs.

## Next up

### 1. Enemies and bosses per land
Today every land uses the same two enemies (ghoul, wraith; `tools/art/enemies.py`), tinted to fit
(`Biomes.LIST[i].tint`), and bosses are a scaled, reddened regular enemy.
- Draw 2 regular enemies and 1 boss for each of the 8 lands, in the same style (64×64 frames, 4-frame walk
  or float, facing left; bosses larger). Examples: Blightwood rot-stag and spore-hag; Mire drowned knight;
  Frostfang frost wight; Bone Wastes ash ghoul and bone colossus; Emberhold cinder golem; Cathedral hollow
  priest; Abyss void stalker.
- `Biomes.LIST` names each land's enemy kinds and boss; combat and the battle view use them.
- The lands' art is independent, so it can be drawn by parallel subagents, one land each.
- **Done when** a screenshot of each land (`screenshots.sh one … stage=N`) shows its own enemies and boss,
  tests cover the new enemy data, and ART_DIRECTION lists them.

### 2. More lands (8 → about 14)
The year sim reaches chapter ~28, so with 8 lands each one lasts a month or more late in the year. Aim for a
new land every 2–3 weeks.
- Add about 6 biomes in `tools/art/biomes.py` (same five layers; keep the contrast rule) with motes and tint,
  then re-spread the `from` chapters in `scripts/systems/biomes.gd` using the year sim.
- Candidate lands: Plague Quarter, Sunken Library, Crystal Hollows, Stormspire Peaks, Iron Foundry,
  the Sky Bastion.
- **Done when** each new land has a preview and an in-game screenshot, the year sim shows a new land about
  every 2–3 weeks, and the ART_DIRECTION biome table is updated.

### 3. Companions
The last "depth" feature: a pet or squire that fights beside the knight and grows from logged tasks.
- Needs design choices from the user first (what kind, what it does, how it levels, which resource).
- **Done when** the design is in a doc, the companion shows in battle, and the year sim still paces to ~1 year.

### 4. Smart Today list: the rest
- Time-of-day sorting ("Let the dogs out" first in the morning), learned from when tasks get checked.
- Export the journal to a file (today it's clipboard copy/restore).
- **Done when** both are in, with tests.

### 5. Home-screen widget
Check off tasks without opening the app. Needs native Android work in `native/android-notify`, so it ships
as a new APK (raise `base` in `build.json`).

## Later
- More animation: hero hit and death frames, enemy attack frames, boss special attacks.
- A release build signed with a private key, and a store listing.

## Ideas
(Unsorted. Add freely; they get sorted into the list above from time to time.)
- An expand button (⤢) that lets the menu panel cover the battle view, for room on short screens.
- Collection tiles: skill names under the skill icons; gear tiles with the copy count as a progress bar
  under the tile and the enhance level in the corner.
- Red-dot badges on the bottom tabs and the Journal button when something is waiting (chest ready, a
  promotion trial open, enough copies to level a skill).
- Hold to repeat on upgrade buttons (Growth, Enhance, Level up), as most idle games do.
- Draw pixel icons for the symbols the body font lacks (✎ ✕ ⚔ ⛏ ⚜ ✓) so they match the menus instead of
  coming from the phone's system font.

## Bugs
(None known.)

## Recently done
- Readability pass: a bold cut of the body font, 22 px minimum text, brighter secondary text, taller
  buttons and task rows, a full-width bottom tab bar with pixel icons (Today, Hero, Gear, Skills, Summon),
  and the Journal and Settings as icon buttons in the top bar. Pages scroll when they don't fit.
- Hero growth rows with stat icons and a before → after preview of the real stat, and the stats as a
  two-column list.
- Development workflow: a short CLAUDE.md, WORKFLOW.md, chat shortcuts, review and balance helpers,
  screenshot tooling in `tools/dev`.
- In-app updates with Stable/Test channels; game-pack updates without reinstalling, with rollback.
- Medieval menu kit, readable fonts, 8 lands with ambient particles and tinted enemies.
- Sound and music; daily reminders; streak outfits.
- Late gear grades with awakening; skill fusion; skills, Techniques and promotions with a 1-year pace.

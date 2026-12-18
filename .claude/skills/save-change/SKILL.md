---
name: save-change
description: Checklist for any change to what the game saves. Use when adding, renaming or removing a field in PlayerState or Journal, changing a saved value's shape or meaning, renaming an id that saves store (skills, techniques, outfits, gear items, banners, settings), or touching to_dict/from_dict, save_game/load_game or the save paths.
---
Players keep their saves across every update, and a crashed update pack rolls back to the APK's older
build, which then loads the newer save. Work through each step; a step that doesn't apply gets one line
saying why.

1. **List what changes.** Every key in `PlayerState.to_dict()` (`scripts/state/player_state.gd`,
   `user://save.json`) or `Journal.to_dict()` (`scripts/systems/journal.gd`, `user://journal.json`) that is
   added, renamed, removed or reshaped, and every stored id renamed. The journal is real-life history:
   the change there must lose nothing.
2. **Keep save keys and ids stable.** Rename the variable, not the key (`hero_exp` is saved as `"exp"`).
   Renaming a stored id is a data change: `from_dict` drops skill, technique, skill-slot and outfit ids
   it doesn't know, so old saves would lose them. Map old ids to new in `from_dict` instead.
3. **Load old saves.** `from_dict` reads each key with `d.get(key, default)`, so a missing key must give
   the same result as a new game, and the default goes in `new_game()` or the field's initial value too
   (the reset cheat's test compares against `new_game()`). JSON loads every number as a float: wrap
   with `int()` or `_merge_ints`. Clamp values a broken or hand-edited save could push out of range.
   When a key's shape or meaning changes, raise `VERSION` and convert older shapes in `from_dict`,
   keyed on `d.get("version", 1)`; keep every conversion.
4. **Survive a rollback.** The older build drops keys it doesn't know when it next saves (open bug in
   ROADMAP: `from_dict` could keep unknown keys and write them back). Until that's fixed, a new field
   must be safe to lose: losing it may cost progress but must never let a reward pay twice or break
   loading. Say in the commit what a rollback would lose.
5. **Test it** in the system's test file (`tests/test_*.gd`):
   - round trip: `PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))` keeps the value;
   - an old save: a dict without the new key, or with the old key or id, loads as intended;
   - a broken value is clamped, if the field can break something.
6. **Update the docs.** The key list in DESIGN.md (Data model) and the system's own doc.
7. **APK or pack.** Save changes ship in a game pack. Raise `base` in `build.json` only if `boot.gd`,
   the autoload list or `native/` changed too.

For general patterns (atomic writes, backups, migration chains), see the `save-systems` skill. Note that
`save_game()` writes `save.json` in place, while `save_journal()` writes a temp file and renames it.

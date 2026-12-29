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
   Renaming a stored id is a data change. `from_dict` sets aside (`unknown`, step 4) skill, technique, skill-slot and
   `outfits_seen` ids it doesn't know, and keys of the fixed dicts it doesn't already have (currencies,
   growth, training, equipped, attributes, appearance, settings, summons). Gear `items` ids and
   `appearance["outfit"]` are kept unchecked, so a renamed one stays in the save pointing at nothing.
   Map old ids to new in `from_dict` either way.
3. **Load old saves.** `from_dict` reads each key with `d.get(key, default)`, so a missing key must give
   the same result as a new game. `from_dict` starts from `PlayerState.new()`, so the default is the
   field's initial value; `new_game()` only adds the starting kit on top. In the journal, read each
   task's fields with `.get(key, default)` too: older entries won't have a new field. JSON loads every number as a float: wrap
   with `int()` or `_merge_ints`. Clamp values a broken or hand-edited save could push out of range, but
   a value above this build's own limit (a newer build may allow more) goes in `over_limit` so it's
   written back. Never change an existing key's shape or meaning: after a rollback the older build
   rewrites it in the old shape, stamped with the newer `version`, so a conversion keyed on `version`
   would skip it. Add a new key instead, filled from the old one in `from_dict` while it's missing, and
   raise `VERSION` only as a record.
4. **Survive a rollback.** The older build keeps keys and ids it doesn't know in `unknown` and writes them
   back, with the newer `version` (builds from the save-rollback fix on; earlier APKs still drop them). It
   still can't change them: the newer build gets back the values it left, older than whatever the older
   build did meanwhile. So a new field must stay right when it's frozen while other values move on, and
   must never let a reward pay twice. When a migration reads a key only to convert it, add it to
   `RETIRED_KEYS`, and when it maps an old id, erase it from `unknown`, or it's kept and written back.
   Say in the commit what a rollback would do to the change.
5. **Test it** in the system's test file (`tests/test_*.gd`):
   - round trip: `PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))` keeps the value;
   - an old save: a dict without the new key, or with the old key or id, loads as intended;
   - a broken value is clamped, if the field can break something. Values of the wrong type are already dropped by
     `SaveFile.without_damage`, using `to_dict()` of a new state as the pattern, so a field must keep one type.
   - saves from older builds: `tests/saves/*.json` must load whole. When the save grows, add one: `{"save": to_dict(),
     "journal": to_dict()}` with every key filled in, named by date and what's new. Never edit an old one.
6. **Update the docs.** The key list in DESIGN.md (Data model) and the system's own doc.
7. **APK or pack.** Save changes ship in a game pack. Raise the base (`tools/raise_base.gd`) only if the change
   also touches something the APK holds ([Updates](../../../docs/DESIGN.md#updates) lists what).

For general patterns (atomic writes, backups, migration chains), see the `save-systems` skill. Both files
go through `SaveFile` (temp file, rename, backup at each good start); never write them another way.

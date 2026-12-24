---
name: capture
description: Record a few seconds of the game as an animated GIF plus a frame-by-frame contact sheet. Use to check motion a still screenshot can't show (animations, skill effects, hit-stop and shake, enemy attacks, walk-ins, flying rewards, transitions), or to show the user a change in motion.
---
Run `tools/dev/screenshots.sh capture <out.gif> <frames> <seconds> <tab> [options]`.

- `frames` is when recording starts (60 = one second in, after the battle settles); `seconds`
  is how long. Tabs and options are the same as `/screenshots` (listed at the top of
  `tools/dev/screenshot.gd`); add `crop=battle` for battle work. `FPS=30` before the command
  raises the frame rate from 20 (it must divide 60, at most 30). A capture holds at most 999 frames.
- It writes the GIF and `<out>_sheet.png`, a grid of up to 24 evenly spaced frames, each
  labelled with its frame number and time. Read the sheet: the Read tool shows only one frame
  of a GIF. Describe what happens across the frames, and check timing against the labels.
- The game clock is fixed at 60 fps, so frame times are game time, not wall time. Fights are
  random, so two runs differ: set up what must be on screen with options (`stage=`, `boss`,
  `trial`, `cat=`, `skilled`), and record long enough for it to happen. For skill effects,
  `cast=ID,ID,...` equips those skills against two dummies and takes them off cooldown every 1.5 s
  (record from frame 100); add `once` for a single cast, to see what follows it.
- For a late land, `stage=N` alone leaves the knight too weak to fight. Add `even` for a fair fight, and leave out
  `allgear`: its ring makes one critical hit kill anything.
- Captures you only check yourself go in the scratchpad. To show the user, send the GIF with
  SendUserFile.

If $ARGUMENTS is given, record that capture.

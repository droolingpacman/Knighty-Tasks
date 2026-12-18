#!/usr/bin/env bash
# Screenshots of the game for docs and checks. Needs Godot 4.8 (GODOT, or godot on PATH)
# and xvfb-run. Run from anywhere:
#   tools/dev/screenshots.sh docs            refresh the README/docs screenshots
#   tools/dev/screenshots.sh one OUT FRAMES TAB [options]   one shot (options: tools/dev/screenshot.gd)
#   tools/dev/screenshots.sh capture OUT.gif FRAMES SECONDS TAB [options]
#       a GIF of SECONDS of play starting at frame FRAMES, plus OUT_sheet.png (a grid of its
#       frames). The clock is fixed at 60 fps so frames are evenly spaced in game time; FPS
#       (default 20) sets the GIF's frame rate. Needs Python 3 + Pillow.
# Each shot starts from a fresh save (the local save files are deleted first).
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-godot}
USERDATA="$HOME/.local/share/godot/app_userdata/Knightly Tasks"

shot() {
  rm -f "$USERDATA/save.json" "$USERDATA/journal.json"
  timeout "${SHOT_TIMEOUT:-90}" xvfb-run -a -s "-screen 0 720x1280x24" "$GODOT" --audio-driver Dummy \
    --path . --rendering-driver opengl3 --resolution 720x1280 ${GODOT_FLAGS:-} \
    --script res://tools/dev/screenshot.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|Parse Error" || true
}

capture() {
  local out=$1 start=$2 seconds=$3 tab=$4
  shift 4
  local fps=${FPS:-20}
  local every=$((60 / fps))
  local count
  count=$(python3 -c "print(max(1, round($seconds * $fps)))")
  local tmp
  tmp=$(mktemp -d)
  GODOT_FLAGS="--fixed-fps 60" SHOT_TIMEOUT=$((90 + count)) \
    shot "$tmp/f.png" "$start" "$tab" burst="$count" every="$every" "$@"
  if ! ls "$tmp"/f_*.png >/dev/null 2>&1; then
    echo "capture: no frames were written" >&2
    rm -rf "$tmp"
    exit 1
  fi
  python3 tools/dev/gif.py "$out" "$((60 / every))" "$tmp"/f_*.png
  rm -rf "$tmp"
}

case "${1:-docs}" in
  one)
    shift
    shot "$@"
    ;;
  capture)
    shift
    [ $# -ge 4 ] || { echo "usage: $0 capture OUT.gif FRAMES SECONDS TAB [options]" >&2; exit 1; }
    capture "$@"
    ;;
  docs)
    D=docs/screenshots
    shot $D/today.png 40 0 rich history
    shot $D/journal.png 40 0 rich history journal
    shot $D/gear.png 40 2 rich skilled
    shot $D/skills.png 40 3 rich skilled
    shot $D/summon.png 40 4 rich skilled
    shot $D/settings.png 40 0 rich settings
    shot $D/level.png 40 1 rich skilled level=34 errand=11 sub=1
    shot $D/promotion.png 40 1 rich skilled level=56 sub=2
    shot $D/outfits.png 40 1 rich history outfit=ashen_hood sub=3
    shot $D/trial.png 90 1 rich skilled trial crop=top
    shot $D/region_map.png 40 0 stage=62 best=75 map
    shot $D/battle.png 60 0 crop=battle
    echo "Updated $D"
    ;;
  *)
    echo "usage: $0 [docs | one OUT FRAMES TAB options... | capture OUT.gif FRAMES SECONDS TAB options...]" >&2
    exit 1
    ;;
esac

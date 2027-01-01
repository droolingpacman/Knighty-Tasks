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
  rm -f "$USERDATA"/save.json* "$USERDATA"/journal.json* # with their backups, or those load instead
  timeout "${SHOT_TIMEOUT:-90}" xvfb-run -a -s "-screen 0 1280x1400x24" "$GODOT" --audio-driver Dummy \
    --path . --rendering-driver opengl3 --resolution 720x1280 ${GODOT_FLAGS:-} \
    --script res://tools/dev/screenshot.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|Parse Error" || true
}

capture() {
  local out=$1 start=$2 seconds=$3 tab=$4
  shift 4
  local fps=${FPS:-20}
  case "$fps" in
    1|2|3|4|5|6|10|12|15|20|30) ;;
    *) echo "capture: FPS must divide 60 and be at most 30 (got $fps)" >&2; exit 1 ;;
  esac
  local every=$((60 / fps))
  local count
  count=$(python3 -c "print(min(999, max(1, round(float('$seconds') * $fps))))")
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  GODOT_FLAGS="--fixed-fps 60" SHOT_TIMEOUT=$((90 + count)) \
    shot "$tmp/f.png" "$start" "$tab" burst="$count" every="$every" fixed "$@"
  local got
  got=$(find "$tmp" -name 'f_*.png' | wc -l)
  if [ "$got" -eq 0 ]; then
    echo "capture: no frames were written" >&2
    exit 1
  fi
  [ "$got" -lt "$count" ] && echo "capture: only $got of $count frames were written" >&2
  python3 tools/dev/gif.py "$out" "$fps" "$tmp"/f_*.png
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
    DAY=clock=2026-10-06T14 # a plain afternoon: no holiday clothes, no owl
    shot $D/home.png 300 5 rich skilled history $DAY
    shot $D/ledger.png 300 0 quiet rich history $DAY
    shot $D/journal.png 40 0 quiet rich history journal $DAY
    shot $D/gear.png 300 2 quiet rich skilled $DAY
    shot $D/skills.png 300 3 quiet rich skilled $DAY
    shot $D/techniques.png 300 3 quiet rich skilled rank=6 learned=12 forms=follow_through,echo,breaker sub=1 $DAY
    shot $D/training.png 300 1 quiet rich skilled trained=34 sub=1 $DAY
    shot $D/shop.png 300 6 quiet rich skilled device=phone_20x9 clock=2026-10-06T21
    shot $D/camp.png 300 4 quiet rich skilled armor=9 clock=2026-10-06T21 campcat=sleep
    shot $D/settings.png 40 0 quiet rich tasks settings $DAY
    shot $D/level.png 300 1 quiet rich skilled level=34 favor=11 sub=2 $DAY
    shot $D/promotion.png 300 1 quiet rich skilled level=56 sub=3 $DAY
    shot $D/outfits.png 300 1 quiet rich history outfit=ashen_hood sub=4 $DAY
    shot $D/trial.png 130 5 quiet rich skilled stage=206 trial=13 $DAY
    shot $D/region_map.png 40 0 quiet tasks stage=62 best=75 map $DAY
    shot $D/battle.png 60 0 quiet crop=battle $DAY
    echo "Updated $D"
    ;;
  *)
    echo "usage: $0 [docs | one OUT FRAMES TAB options... | capture OUT.gif FRAMES SECONDS TAB options...]" >&2
    exit 1
    ;;
esac

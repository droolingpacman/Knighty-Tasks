#!/usr/bin/env bash
# Screenshots of the game for docs and checks. Needs Godot 4.8 (GODOT, or godot on PATH)
# and xvfb-run. Run from anywhere:
#   tools/dev/screenshots.sh docs            refresh the README/docs screenshots
#   tools/dev/screenshots.sh one OUT FRAMES TAB [options]   one shot (options: tools/dev/screenshot.gd)
# Each shot starts from a fresh save (the local save files are deleted first).
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-godot}
USERDATA="$HOME/.local/share/godot/app_userdata/Knightly Tasks"

shot() {
  rm -f "$USERDATA/save.json" "$USERDATA/journal.json"
  timeout 90 xvfb-run -a -s "-screen 0 720x1280x24" "$GODOT" --audio-driver Dummy --path . \
    --rendering-driver opengl3 --resolution 720x1280 --script res://tools/dev/screenshot.gd -- "$@" \
    2>&1 | grep -E "SCRIPT ERROR|Parse Error" || true
}

case "${1:-docs}" in
  one)
    shift
    shot "$@"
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
    shot /tmp/kt_trial.png 90 1 rich skilled trial
    python3 -c "from PIL import Image; Image.open('/tmp/kt_trial.png').convert('RGB').crop((0,0,720,548)).save('$D/trial.png')"
    shot $D/region_map.png 40 0 stage=62 best=75 map
    shot /tmp/kt_battle.png 60 0
    python3 -c "from PIL import Image; Image.open('/tmp/kt_battle.png').convert('RGB').crop((0,88,720,548)).save('$D/battle.png')"
    echo "Updated $D"
    ;;
  *)
    echo "usage: $0 [docs | one OUT FRAMES TAB options...]" >&2
    exit 1
    ;;
esac

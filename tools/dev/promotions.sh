#!/usr/bin/env bash
# Captures of the promotion screen, four ranks at a time: tools/dev/promotions.sh OUTDIR RANK...
# Writes <rank>.gif and <rank>_sheet.png for each. To check the motion: FPS=6 FROM=1.5 LENGTH=4 (the sheet then holds every frame,
# and its times count from FROM). Without them, the whole entrance at 20 fps, to show the user.
set -euo pipefail
[ $# -ge 2 ] || { echo "usage: $0 OUTDIR RANK..." >&2; exit 1; }
mkdir -p "$1"
out=$(cd "$1" && pwd)
shift
cd "$(dirname "$0")/../.."
start=$(python3 -c "print(58 + round(float('${FROM:-0}') * 60))") # the screen opens at frame 58
homes=$(mktemp -d) # one each: every shot starts by deleting the save it finds
trap 'rm -rf "$homes"' EXIT
export out start homes
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'mkdir "$homes/{}" && HOME="$homes/{}" tools/dev/screenshots.sh capture "$out/{}.gif" \
  "$start" "${LENGTH:-8}" 5 rich skilled stage=$(({} * 16)) rank=$(({} - 1)) level=$(({} * 17)) quiet promoted={} clock=2026-10-06T14'

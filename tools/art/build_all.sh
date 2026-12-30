#!/usr/bin/env bash
# Regenerates every sprite from its script, a few at a time. Run from anywhere. check.py tells whether that changes anything.
set -euo pipefail
cd "$(dirname "$0")"
printf '%s\n' player.py characters.py forge_lands.py cats.py chest.py shop.py crests.py icons.py \
  gear_icons.py gear_frames.py day_borders.py skill_icons.py technique_icons.py nav_icons.py fx.py skill_fx.py ui.py camp.py owl.py boss_bars.py app_icon.py | xargs -P 4 -n 1 python3

#!/usr/bin/env bash
# Regenerates every sprite from its script. Run from anywhere.
set -euo pipefail
cd "$(dirname "$0")"
for script in characters.py weapons.py armor.py heads.py world.py cats.py chest.py shop.py crests.py icons.py gear_icons.py skill_icons.py nav_icons.py fx.py skill_fx.py ui.py; do
  python3 "$script"
done

#!/bin/bash
# Build both benches first. Expects unmodified flat .sg dumps beside the .sms fixtures.
# Call from the 0.7 lab, e.g. bash tools/sgcheck.sh Exerion Monaco
set -eu
src=$PWD
tag=sg-$(date +%s)-$$
mkdir -p "$HOME/eversys08/ref/$tag"
export SCRIPT='100+8:1,150+8:1,210+8:1,260+8:2,290+75:R,320+10:1,380+110:L,420+12:1'
export LAST=550 SHOTS=every/50 SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
for game in "$@"; do
  [[ "$game" =~ ^[A-Za-z0-9_-]+$ ]] || exit 2
  dest=$HOME/eversys08/ref/$tag/$game
  mkdir "$dest"
  if [ -e "private/roms/$game.sms" ]; then
    python3 tools/sg.py "private/roms/$game.sg" "$dest/check.smg"
    cmp "$dest/check.smg" "private/roms/$game.sms"
  else
    python3 tools/sg.py "private/roms/$game.sg" "private/roms/$game.sms"
  fi
  ref="$src/private/roms/$game.sg"
  # MAME 0.264 mistakes some 8 KiB linear carts for xterminator.
  if [ "$(stat -c %s "$ref")" -eq 8192 ]; then
    head -c 16384 "private/roms/$game.sms" >"$dest/padded.sg"
    ref="$dest/padded.sg"
  fi
  (cd "$dest"; timeout 60 mame sg1000 -cart "$ref" -video soft -window -sound none -skip_gameinfo -nothrottle -autoboot_delay 0 -autoboot_script "$src/sim/ref.lua" -snapshot_directory "$dest" -snapsize 0x0 -noreadconfig >ref.log 2>&1)
  for std in 0 1; do
    PAL=$std TAG="$tag-$std" LIMIT=1000 bash tools/try.sh "$game" 3 3 "$LAST" "$SCRIPT" "$SHOTS"
  done
done

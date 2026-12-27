#!/bin/bash
# Independent PAL SMS, with the user's BIOS v1.3.
set -eu
src=$PWD
d=$HOME/eversys08/ref/$1
mkdir "$d"; cd "$d"
export SCRIPT="$2" SHOTS=every/50 LAST=2200
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
timeout 60 mame sms1pal -bios bios13 -rompath "$src/private/bios" -cart "$src/private/roms/sonic2.sms" -video soft -window -sound none -skip_gameinfo -nothrottle -autoboot_delay 0 -autoboot_script "$src/sim/ref.lua" -snapshot_directory "$d" -snapsize 0x0 -noreadconfig >ref.log 2>&1
tail -3 ref.log

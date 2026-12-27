# ref.sh name frames script shots : the same game on MAME's Mark III, for comparison
src=$PWD; d=$HOME/eversys07/ref; mkdir -p $d/$1; cd $d/$1; rm -f *.png
SCRIPT="$3" SHOTS="$4" LAST=$2 SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy nice -n 15 timeout ${LIMIT:-100} mame ${MACH:-sg1000m3} -rompath $HOME/eversys/bios -cart $src/private/roms/$1.sms -video soft -window -sound none -skip_gameinfo -nothrottle -autoboot_delay 0 -autoboot_script $src/sim/ref.lua -snapshot_directory $d/$1 -snapsize 0x0 -noreadconfig 2>&1 | grep -v "^Warning\|audio\|^$" | tail -5

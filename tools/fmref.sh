# fmref.sh name seconds : MAME's Mark III with its FM unit plays the same program; sound to build/fm/name-mame.wav
d=$HOME/eversys07/fmref-$1; mkdir -p $d build/fm; src=$PWD; cd $d
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 100 mame sg1000m3 -rompath $HOME/eversys07/bios -sgexp fm -cart $src/private/roms/$1.sms -video none -sound none -samplerate ${RATE:-49716} -seconds_to_run $2 -nothrottle -skip_gameinfo -noreadconfig -wavwrite $src/build/fm/$1-mame.wav 2>&1 | tail -2

# cosim.sh tag game frames every from script : launcher and FPGA code together
set -e
src=$PWD; b=$HOME/eversys07; d=$b/co-$1;
if [ "$1" = build ]; then cp -r rtl sim $b/; cd $b; sed 's/T80s #(\.[^;]*)) cpu(/T80s cpu(/' rtl/sms_machine.sv >sms_machine.sv; cp rtl/top.sv top_sim.sv; cp rtl/fm_tables.svh .
 sed -i 's/if (button\[2:1\]==2.b01) hold_reset<=0;/if (hold_reset==0) hold_reset<=2000;/' top_sim.sv
 nice verilator -cc -O3 --x-assign fast --noassert -CFLAGS "-O3 -march=native" -DEVERBOY_SE -DEVERBOY_STARTUP_RESET -DEVERBOY_BROWSER -Wno-fatal -Wno-lint -Wno-style --top-module board sim/board.sv top_sim.sv sms_machine.sv rtl/legacy.sv rtl/sms_vdp.sv rtl/fm_sound.sv rtl/sms_sync.sv rtl/gg_rom.sv rtl/gg_mapper.sv rtl/everboy_audio.sv rtl/file_link.sv rtl/core/jt89*.v T80s.v --exe $b/sim/cosim.cpp --Mdir objco --build -j 4 >vco.log 2>&1 || { grep -m9 -A3 -i error vco.log; exit 1; }; echo built; exit; fi
[[ "$1" =~ ^[A-Za-z0-9_-]+$ ]] || exit 2
if [ -e "$d" ]; then echo "Use a fresh run tag: $1" >&2; exit 2; fi
 mkdir -p $d; cd $d; python3 -c "
a=open('$src/${APP:-build/app.md}','rb').read()+open('$src/private/roms/$2.sms','rb').read(); open('cart.bin','wb').write(a.ljust(0x400000,b'\\xff'))"
mkfifo req rsp; [ -n "$OPTS" ] && cp "$OPTS" options.dat; nice -n 12 ../objco/Vboard req rsp >co.log 2>&1 & c=$!
REQ=$d/req RSP=$d/rsp FRAMES=$3 EVERY=$4 FROM=$5 SCRIPT="$6" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy nice -n 12 timeout ${LIMIT:-600} mame ${MD:-genesis} -cart cart.bin -video soft -window -sound none -skip_gameinfo -nothrottle -autoboot_delay 0 -autoboot_script $src/sim/play.lua -snapshot_directory $d -noreadconfig >mame.log 2>&1 || true
sleep .5; kill $c 2>/dev/null || true; grep -E "SCROLL|CRASH|GAME|MODE|ERROR|DISPLAY|COLOURS" mame.log; cat co.log
mkdir -p $src/build/co; mkdir -p $src/build/co/$1; cp *.png $src/build/co/$1/ 2>/dev/null || true
grep -q "GAME STARTS" mame.log && grep -q "SCROLL closest" mame.log || exit 3
if grep -Eq 'CRASH|ERROR|SCRIPT ERROR' mame.log; then exit 4; fi

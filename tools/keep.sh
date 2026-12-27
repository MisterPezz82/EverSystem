# keep.sh : does EverSystem remember its settings? Runs with a stand-in for the EverDrive's controller (sim/mcu.h)
export LIMIT=1500; mkdir -p build; f=$HOME/eversys07/keep.dat; rm -f $f; o() { cp $HOME/eversys07/co-$1/options.dat $f 2>/dev/null; xxd $f; }
c() { bash tools/cosim.sh "$@" 2>&1 | grep -E "MCU|GAME|ERROR|CRASH|COLOURS sent|each sync"; }
echo "1 first start, no file: boost on, FM off, Japan"; c keep1 sonic 260 4 20 "40+8:C,70+5:B,85+5:U,100+5:A,130+5:S"; o keep1
echo "2 next start, nothing pressed. Then the menu: black border"; OPTS=$f c keep2 sonic 330 4 20 "40+6:S,190+6:ABS,205+4:U,215+4:U,225+4:U,235+4:B,250+6:S"; o keep2
echo "3 third start, only looking at the menu"; OPTS=$f c keep3 sonic 260 4 20 "40+6:S,190+6:ABS,230+6:S"

#!/bin/bash
# Full MAME/FPGA tests, launched from the 0.7 lab. Each tag is unique.
set -eu
stamp=${1:-$(date +%s)}
root=build/check-$stamp
mkdir "$root"
unset MD
export LIMIT=2000
XF=-DPAL_CPU_TEST bash tools/host.sh
cp build/app.md "$root/diagnostic.md"
XF=-DREAL_DMA bash tools/host.sh
cp build/app.md "$root/slow.md"
bash tools/host.sh
cp build/app.md "$root/app.md"
bash tools/cosim.sh build
jobs07=()
run() {
 local id=$stamp-$1-$2-$3
 (if [ "$1" = 50 ]; then export MD=megadriv; fi
 APP=$root/$3.md bash tools/cosim.sh "$id" "$2" "$4" 15 30 "40+6:S,155+8:B,224+8:B,285+8:B,332+200:R,395+15:B"
 ) >"$root/$id.log" 2>&1 &
 jobs07+=($!)
}
for hz in 50 60; do
 run $hz sonic2 app 510
 run $hz sonic app 510
 run $hz dime app 420
 run $hz sgborder app 230
 run $hz f16 app 250
done
run 50 sonic2r slow 470
run 50 sonic2 diagnostic 280
rc=0
for j in "${jobs07[@]}"; do wait "$j" || rc=1; done
python3 tools/check07.py "$stamp" > "$root/summary.csv" || exit 2
exit "$rc"

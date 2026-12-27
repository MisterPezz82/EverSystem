#!/bin/bash
# Run after tools/core.sh and tools/cosim.sh build. Use marked SG fixtures.
set -eu
stamp=road$(date +%s)-$$
mkdir -p "build/$stamp"
export LIMIT=1800
XF=-DREAL_DMA bash tools/host.sh
cp build/app.md build/slow.md
bash tools/host.sh
script="100+8:1,150+8:1,210+8:1,260+8:2,290+75:R,320+10:1,380+110:L,420+12:1,550+1450:1"
for game in Monaco CSO; do
 for hz in 50 60; do
   tag=$stamp-$game-$hz
   (unset MD; export PAL=0
    if [ "$hz" = 50 ]; then export MD=megadriv PAL=1; fi
    TAG=$tag bash tools/try.sh "$game" 3 3 760 "$script" every/50
    python3 - "$HOME/eversys08/out/$game$tag.csv" <<'PY'
import csv,sys
rows=list(csv.DictReader(open(sys.argv[1])))
assert int(rows[-1]['frame'])==760
sizes=[int(r['bytes']) for r in rows if int(r['frame'])>=300 and int(r['display'])]
print('Visible frames, peak bytes, frames above 3652 bytes',len(sizes),max(sizes),sum(x>3652 for x in sizes))
PY
    APP=build/slow.md bash tools/cosim.sh "$tag" "$game" 860 30 90 "40+6:S,120+8:B,170+8:B,230+8:B,255+580:B,320+40:R"
   ) >"build/$stamp/$game$hz.log" 2>&1 &
   jobs08+=($!)
 done
done
status=0
for job in "${jobs08[@]}"; do wait "$job" || status=1; done
exit "$status"

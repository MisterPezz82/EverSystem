"""Independent post-run check of co-simulation logs for one regression set."""
from pathlib import Path
import sys, re, csv
tag=sys.argv[1]
root=Path.home()/'eversys08'
jobs={f'{hz}-{g}-app':n for hz in (50,60) for g,n in
      [('sonic',510),('sonic2',510),('dime',420),('sgborder',230),('f16',250)]}
jobs.update({'50-sonic2r-slow':470,'50-sonic2-diagnostic':280})
if '--extra' in sys.argv:
    jobs.update(dict(Monaco=190,Exerion=190,LodeRunner=190,ChampionTennis=190,
                     menu=210,recall=145,bars50=92,bars60=92))
writer=csv.writer(sys.stdout,lineterminator='\n')
writer.writerow(['Run','Last frame','Palette snapshots','CPU copies checked','Minimum source line','Maximum source line','Result'])
for name,last in jobs.items():
    d=root/('co-'+tag+'-'+name)
    log=(d/'mame.log').read_text()
    co=(d/'co.log').read_text()
    n=[int(i) for i in re.findall(r'^F (\d+) ',log,re.M)]
    assert n and n[-1]==last and 'SCROLL closest' in log,name
    assert 'CRASH' not in log and 'ERROR' not in log and 'GAME STARTS' in log,name
    assert 'work RAM writes cut short 0' in co,name
    if name=='menu': assert 'MCU wrote 16 bytes' in co
    if name=='recall': assert 'MCU read 16' in co
    lines=[int(v) for v in re.findall(r'^PALETTE \d+ (\d+)',log,re.M)]
    copied=log.count('CPUCRAM ')
    if name.endswith('diagnostic'):assert copied==len(lines)>0
    writer.writerow([name,last,len(lines),copied,min(lines,default=''),max(lines,default=''),'PASS'])

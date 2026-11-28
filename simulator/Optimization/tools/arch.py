# arch.py <report.txt>  -> WR per archetype (main-deck color) and per legend color code (Decks/<CODE>/) + worst matchups
import sys,os,re,glob; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from deck import read,K
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../Decks')
arch={}
for p in glob.glob(D+'/*/*.txt'):
    name,leg,main=read(p)
    cols={}
    for k in leg: cols[K[k]['color']]=cols.get(K[k]['color'],0)+1
    for k,q in main.items(): cols[K[k]['color']]=cols.get(K[k]['color'],0)+q*0  # legends define archetype
    main_c={}
    for k,q in main.items(): main_c[K[k]['color']]=main_c.get(K[k]['color'],0)+q
    dom=max(main_c,key=main_c.get)
    a={'Blue':'Blue control/netrunner','Green':'Green','Red':'Red aggro','Yellow':'Yellow'}[dom]
    tag=os.path.basename(os.path.dirname(p))
    arch[name]=(a,tag)
rows=[]
for l in open(sys.argv[1]):
    m=re.match(r'\s+vs (.+?)\s+([\d.]+)%\s+±([\d.]+)%\s+\((\d+) parties',l)
    if m: rows.append((m.group(1),float(m.group(2)),int(m.group(4))))
agg={}
for n,w,g in rows:
    a=arch.get(n,('?',''))[0]; agg.setdefault(a,[]).append(w)
for a,v in sorted(agg.items()): print(f'{a:26} {sum(v)/len(v):5.1f}%  ({len(v)} decks)')
codes={}
for n,w,g in rows: codes.setdefault(arch.get(n,('?','?'))[1],[]).append(w)
print('codes:',', '.join(f'{c} {sum(v)/len(v):.0f}% ({len(v)})' for c,v in sorted(codes.items())))
print('worst:',', '.join(f'{n} [{arch.get(n,("?","?"))[1]}] {w:.0f}%' for n,w,g in sorted(rows,key=lambda r:r[1])[:8]))

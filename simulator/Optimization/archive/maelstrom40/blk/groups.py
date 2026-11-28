# groups.py report.txt [report2 ...] -> WR by archetype and by opponent blocker profile
import sys,os,re,glob
T=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../tools'); sys.path.insert(0,T)
from deck import read,K
G=os.path.join(T,'../../Gauntlet')
B=[k for k in K if '{Blocker}' in (K[k]['rulesText'] or '') and K[k]['kind']!='Legend' and not k.startswith('valentino')]
info={}
for p in glob.glob(G+'/*.txt')+glob.glob(G+'/community/*.txt')+glob.glob(G+'/recent/*.txt'):
    name,leg,main=read(p)
    mc={}
    for k,q in main.items(): mc[K[k]['color']]=mc.get(K[k]['color'],0)+q
    dom=max(mc,key=mc.get)
    nb=sum(q for k,q in main.items() if k in B)
    info[name]=dict(arch={'Blue':'Blue','Green':'Green','Red':'Red','Yellow':'Yellow'}[dom],
        neg=main.get('augmented-negotiators',0)>0, nb=nb, ylw=any(k in main for k in ('secondhand-bombus','mandibular-upgrade','augmented-negotiators')))
def load(f):
    rows={}
    for l in open(f):
        m=re.match(r'\s+vs (.+?)\s+([\d.]+)%\s+±([\d.]+)%\s+\((\d+) parties',l)
        if m: rows[m.group(1)]=float(m.group(2))
    g=re.search(r'win rate global : ([\d.]+)%\s+±([\d.]+)%',open(f).read())
    return rows,g.groups() if g else ('?','?')
def avg(v): return sum(v)/len(v) if v else float('nan')
cats=[('all',lambda i:True),('Blue',lambda i:i['arch']=='Blue'),('Green',lambda i:i['arch']=='Green'),('Red',lambda i:i['arch']=='Red'),('Yellow',lambda i:i['arch']=='Yellow'),
 ('Negotiators',lambda i:i['neg']),('Y-blockers(Neg/Bomb/Mand)',lambda i:i['ylw']),('blockers>=6',lambda i:i['nb']>=6),('blockers<=2',lambda i:i['nb']<=2)]
print(f"{'report':28} {'global':>12} "+' '.join(f'{c[:11]:>11}' for c,_ in cats))
for f in sys.argv[1:]:
    rows,g=load(f)
    miss=[n for n in rows if n not in info]
    cells=[]
    for c,fn in cats:
        v=[w for n,w in rows.items() if n in info and fn(info[n])]
        cells.append(f'{avg(v):5.1f}({len(v):2})')
    print(f"{os.path.basename(f)[:28]:28} {g[0]:>6}±{g[1]:<5}"+' '.join(f'{c:>11}' for c in cells)+(f' MISSING {miss}' if miss else ''))

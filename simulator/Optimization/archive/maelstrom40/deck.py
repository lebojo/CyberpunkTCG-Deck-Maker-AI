import json,sys,re,os
ROOT=os.path.dirname(os.path.abspath(__file__))
c=json.load(open(os.path.join(ROOT,'../../Sources/SimCore/Resources/cards.json')))['cards']
K={x['key']:x for x in c}
def full(k):
    x=K[k]; return x['name']+(' — '+x['subname'] if x['subname'] else '')
BYNAME={full(k).lower():k for k in K}
def read(path):
    leg=[];main={};name=None;sec=None
    for l in open(path):
        l=l.strip()
        if l.startswith('# Name:'): name=l[7:].strip()
        elif l.startswith('# Legends'): sec='L'
        elif l.startswith('# Main'): sec='M'
        else:
            m=re.match(r'(\d+)x \S+ (.+)$',l)
            if m:
                k=BYNAME[m.group(2).lower()]
                if sec=='L': leg.append(k)
                else: main[k]=main.get(k,0)+int(m.group(1))
    return name,leg,main
def check(leg,main):
    ram={}
    for k in leg: ram[K[k]['color']]=ram.get(K[k]['color'],0)+K[k]['ram']
    err=[]
    if len(leg)!=3 or any(K[k]['kind']!='Legend' for k in leg): err.append('legends')
    t=sum(main.values())
    if not 40<=t<=50: err.append(f'{t} cards')
    for k,q in main.items():
        x=K[k]
        if x['kind']=='Legend': err.append(f'{k} is legend')
        if q>3: err.append(f'{x["name"]} x{q}')
        if x['ram']>ram.get(x['color'],0): err.append(f'{x["name"]} RAM')
    return err
def write(path,name,leg,main):
    err=check(leg,main)
    if err: sys.exit('ILLEGAL: '+', '.join(err))
    with open(path,'w') as f:
        f.write(f'# Name: {name}\n\n# Legends\n'+''.join(f'1x {K[k]["printNumber"]} {full(k)}\n' for k in leg)+'\n# Main Deck\n')
        for k in sorted(main,key=full):
            f.write(f'{main[k]}x {K[k]["printNumber"]} {full(k)}\n')
def find(s):
    if s in K: return s
    hits=[k for k in K if k.startswith(s)]
    if len(hits)!=1: sys.exit(f'ambiguous/unknown {s}: {hits}')
    return hits[0]
# usage: deck.py base.txt out.txt "Name" -cyberpsychosis:2 +the-heist:2 L:royce=adam-smasher
if __name__=='__main__':
    base,out,name=sys.argv[1:4]
    _,leg,main=read(base)
    for op in sys.argv[4:]:
        if op.startswith('L:'):
            a,b=op[2:].split('='); leg[leg.index(find(a))]=find(b); continue
        n,q=op[1:].rsplit(':',1); k=find(n); q=int(q)
        main[k]=main.get(k,0)+(q if op[0]=='+' else -q)
        if main[k]<0: sys.exit('negative '+k)
    main={k:v for k,v in main.items() if v>0}
    write(out,name,leg,main); print('ok',sum(main.values()))

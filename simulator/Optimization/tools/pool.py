# pool.py <legend-key-prefix> x3  -> RAM per color and every legal main-deck card (key, kind, color, ram, cost, power, text)
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from deck import K,find
leg=[find(a) for a in sys.argv[1:]]; ram={}
for k in leg: ram[K[k]['color']]=ram.get(K[k]['color'],0)+K[k]['ram']
print('Legends',leg,'RAM',ram)
for x in sorted(K.values(),key=lambda x:(x['color'],x['cost'] or 0)):
    if x['kind']!='Legend' and x.get('legality')=='legal' and (x['ram'] or 0)<=ram.get(x['color'],0):
        print(f"{x['key'][:44]:44} {x['kind'][:4]} {x['color'][:3]} r{x['ram']} c{x['cost']} p{x['power']} {'tags='+','.join(x['classifications']) if x['classifications'] else ''} | {x['rulesText'].replace(chr(10),' ')[:200]}")

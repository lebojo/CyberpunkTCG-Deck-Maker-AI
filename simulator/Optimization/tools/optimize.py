# optimize.py <deck.txt> [--rounds N] [--field N] [--out file.txt]
# Automatic deck improvement with the current AI:
#  1. checkup of the base deck (DeckSim --improve --json) -> weak cards, anti-combos
#  2. candidates: swap 2 copies of a weak card for a popular card of the deck's colors, swap two weak cards for a
#     pair that players often build together (chunk), add copies of strong cards, swap a Legend
#  3. successive halving on a fixed random field (paired seeds), then confirmation on the full gauntlet
#  4. every evaluated list goes into Optimization/history.jsonl with the AI version, so it is never retried
import argparse, hashlib, itertools, json, os, random, re, subprocess, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from deck import K, read, check, write, full

TOOLS = os.path.dirname(os.path.abspath(__file__))
SIM = os.path.abspath(os.path.join(TOOLS, '../..'))
HISTORY = os.path.join(SIM, 'Optimization/history.jsonl')
DECKSIM = os.path.join(SIM, '.build/release/DeckSim')
STAGES = [(10, 101, 24), (20, 202, 8), (40, 303, 3)]
CONFIRM_GAMES = 20
ACCEPT_MARGIN = 0.01


def ai_version():
    h = hashlib.sha1()
    for path in ['Sources/SimCore/Resources/value_net.json', 'Sources/SimCore/AI/Search/Search.swift', 'Sources/SimCore/AI/Policy/AITweaks.swift']:
        h.update(open(os.path.join(SIM, path), 'rb').read())
    return h.hexdigest()[:10]


def deck_hash(leg, main):
    text = '|'.join(sorted(leg)) + '#' + ','.join(f'{k}:{q}' for k, q in sorted(main.items()))
    return hashlib.sha1(text.encode()).hexdigest()[:12]


def load_history():
    if not os.path.exists(HISTORY): return []
    return [json.loads(line) for line in open(HISTORY) if line.strip()]


def remember(entry):
    with open(HISTORY, 'a') as f: f.write(json.dumps(entry, ensure_ascii=False) + '\n')


def gauntlet_paths(exclude):
    out = subprocess.run([os.path.join(TOOLS, 'gauntlet.sh'), exclude], capture_output=True, text=True, check=True).stdout
    return [p for p in out.split('\n') if p]


def run_decksim(args):
    result = subprocess.run([DECKSIM] + args + ['--no-live'], capture_output=True, text=True, cwd=SIM)
    if result.returncode != 0: sys.exit(result.stdout + result.stderr)
    return result.stdout


def gauntlet(path, field, games, seed):
    out = run_decksim([path] + field + ['--gauntlet', '--games', str(games), '--seed', str(seed)])
    m = re.search(r'win rate global : ([\d.]+)%', out)
    return float(m.group(1)) / 100


def checkup(path, field, json_path):
    run_decksim([path] + field + ['--improve', '--json', json_path])
    return json.load(open(json_path))


def legal_pool(leg):
    ram = {}
    for k in leg: ram[K[k]['color']] = ram.get(K[k]['color'], 0) + K[k]['ram']
    return {k for k, x in K.items() if x['kind'] != 'Legend' and x.get('legality') == 'legal' and (x['ram'] or 0) <= ram.get(x['color'], 0)}


def field_lists():
    lists = []
    for path in gauntlet_paths(''):
        try: lists.append(read(path))
        except Exception: pass
    return lists


def popularity(leg, lists):
    pool = legal_pool(leg)
    colors = {K[k]['color'] for k in leg}
    cards, pairs, legends = {}, {}, {}
    for _, other_leg, other_main in lists:
        if not colors & {K[k]['color'] for k in other_leg}: continue
        keys = sorted(k for k in other_main if k in pool)
        for k in keys: cards[k] = cards.get(k, 0) + 1
        for a, b in itertools.combinations(keys, 2): pairs[(a, b)] = pairs.get((a, b), 0) + 1
        for k in other_leg:
            if K[k]['color'] in colors: legends[k] = legends.get(k, 0) + 1
    return cards, pairs, legends


def candidates(leg, main, report, lists, tried):
    cards, pairs, legends = popularity(leg, lists)
    rows = {c['key']: c for c in report['cards']}
    weak = sorted(rows, key=lambda k: (rows[k].get('delta') if rows[k].get('delta') is not None else 0) - 0.1 * (rows[k].get('stuckRate') or 0))
    for combo in report.get('antiCombos', [])[:3]:
        for k in (combo['firstKey'], combo['secondKey']):
            if k not in weak[:6]: weak.append(k)
    weak = weak[:7]
    strong = [k for k in sorted(rows, key=lambda k: -(rows[k].get('delta') or 0)) if main.get(k, 0) < 3][:3]
    adds = [k for k in sorted(cards, key=lambda k: -cards[k]) if k not in main][:8]
    chunks = [p for p in sorted(pairs, key=lambda p: -pairs[p]) if p[0] not in main and p[1] not in main and pairs[p] >= 3][:5]
    moves = []
    for cut in weak[:5]:
        for add in adds[:6] + strong:
            n = min(2, main.get(cut, 0), 3 - main.get(add, 0))
            if n > 0 and cut != add: moves.append((f'-{n} {cut} +{n} {add}', {cut: -n, add: n}, None))
    for (a, b), (x, y) in itertools.product(itertools.combinations(weak[:4], 2), chunks):
        na, nb = min(2, main.get(a, 0)), min(2, main.get(b, 0))
        moves.append((f'-{na} {a} -{nb} {b} +{na} {x} +{nb} {y}', {a: -na, b: -nb, x: na, y: nb}, None))
    for slot, old in enumerate(leg):
        options = [k for k in sorted(legends, key=lambda k: -legends[k]) if k not in leg and K[k]['color'] == K[old]['color']][:2]
        for new in options: moves.append((f'Légende {old} -> {new}', {}, (slot, new)))
    result, seen = [], set()
    for label, delta, legend_swap in moves:
        new_leg = list(leg)
        if legend_swap: new_leg[legend_swap[0]] = legend_swap[1]
        new_main = dict(main)
        for k, q in delta.items(): new_main[k] = new_main.get(k, 0) + q
        new_main = {k: q for k, q in new_main.items() if q > 0}
        if check(new_leg, new_main): continue
        h = deck_hash(new_leg, new_main)
        if h in tried or h in seen: continue
        seen.add(h)
        result.append((label, new_leg, new_main, h))
    random.Random(7).shuffle(result)
    singles = [c for c in result if c[0].count('+') == 1 and not c[0].startswith('Légende')]
    others = [c for c in result if c not in singles]
    return (singles[:14] + others[:10])[:STAGES[0][2]]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('deck')
    parser.add_argument('--rounds', type=int, default=3)
    parser.add_argument('--field', type=int, default=60)
    parser.add_argument('--out')
    args = parser.parse_args()
    if not os.path.exists(DECKSIM): sys.exit('compiler DeckSim : swift build -c release --product DeckSim')
    base_path = os.path.abspath(args.deck)
    name, leg, main = read(base_path)
    out_path = os.path.abspath(args.out or base_path.replace('.txt', '_opt.txt'))
    work = os.path.join(SIM, 'Optimization/optimize', os.path.basename(base_path).replace('.txt', ''))
    os.makedirs(work, exist_ok=True)
    ai = ai_version()
    full_field = gauntlet_paths(base_path)
    field = sorted(random.Random(42).sample(full_field, min(args.field, len(full_field))))
    lists = field_lists()
    history = load_history()
    tried = {e['hash'] for e in history if e['ai'] == ai}
    print(f'IA {ai} · {len(tried)} listes déjà testées avec cette IA · champ {len(field)} / {len(full_field)} decks', flush=True)
    for round_index in range(args.rounds):
        base_file = os.path.join(work, f'base{round_index}.txt')
        write(base_file, name, leg, main)
        base_h = deck_hash(leg, main)
        print(f'\n== Tour {round_index + 1} : bilan de la base', flush=True)
        report_path = os.path.join(work, f'checkup-{base_h}-{ai}.json')
        fresh = not os.path.exists(report_path)
        report = checkup(base_file, full_field, report_path) if fresh else json.load(open(report_path))
        base_score = report['score']
        if fresh: remember({'hash': base_h, 'ai': ai, 'deck': name, 'change': 'base', 'stage': 'full', 'games': report['games'], 'score': base_score, 'date': time.strftime('%Y-%m-%d')})
        tried.add(base_h)
        pool = candidates(leg, main, report, lists, tried)
        print(f'base {base_score:.1%} · {len(pool)} pistes nouvelles', flush=True)
        if not pool: print('plus aucune piste nouvelle : plafond'); break
        files = {}
        for label, new_leg, new_main, h in pool:
            path = os.path.join(work, f'{h}.txt')
            write(path, name, new_leg, new_main)
            files[h] = path
        alive = pool
        scores = {}
        for stage, (games, seed, keep) in enumerate(STAGES):
            base_stage = gauntlet(base_file, field, games, seed)
            for label, _, _, h in alive:
                score = gauntlet(files[h], field, games, seed) - base_stage
                scores[h] = scores.get(h, 0) + score * games
                remember({'hash': h, 'ai': ai, 'deck': name, 'change': label, 'base': base_h, 'stage': stage, 'games': games * len(field), 'delta': score, 'date': time.strftime('%Y-%m-%d')})
                tried.add(h)
                print(f'  [{stage}] {score * 100:+5.1f}  {label}', flush=True)
            alive = sorted(alive, key=lambda c: -scores[c[3]])[:STAGES[stage + 1][2] if stage + 1 < len(STAGES) else 1]
        label, new_leg, new_main, h = alive[0]
        print(f'\nconfirmation sur le gauntlet complet : {label}', flush=True)
        confirm = gauntlet(files[h], full_field, CONFIRM_GAMES, 404)
        base_confirm = gauntlet(base_file, full_field, CONFIRM_GAMES, 404)
        gain = confirm - base_confirm
        remember({'hash': h, 'ai': ai, 'deck': name, 'change': label, 'base': base_h, 'stage': 'confirm', 'games': CONFIRM_GAMES * len(full_field), 'delta': gain, 'date': time.strftime('%Y-%m-%d')})
        print(f'  {confirm:.1%} contre {base_confirm:.1%} pour la base ({gain * 100:+.1f})', flush=True)
        if gain <= ACCEPT_MARGIN:
            print('aucune piste ne bat la base de façon sûre : on garde la base')
            continue
        leg, main = new_leg, new_main
        write(out_path, name, leg, main)
        print(f'nouvelle base écrite dans {out_path}', flush=True)


if __name__ == '__main__':
    main()

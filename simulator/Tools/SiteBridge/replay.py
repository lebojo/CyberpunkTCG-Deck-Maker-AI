import argparse, collections, gzip, json, os, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
SIM = os.path.dirname(os.path.dirname(HERE))
BRIDGE = os.path.join(SIM, ".build/release/SiteBridge")

options = argparse.ArgumentParser(description="Rejoue les requêtes enregistrées par le relais (requests.jsonl.gz) avec le SiteBridge actuel")
options.add_argument("logs", help="dossier de journaux contenant requests.jsonl.gz")
options.add_argument("--match", help="ne rejouer qu'une partie (préfixe d'identifiant)")
options.add_argument("--set", action="append", default=[], help="remplace un réglage de la requête, ex. quickReactions=true ou tweaks=standard")
options.add_argument("--limit", type=int, default=0, help="nombre maximal de requêtes rejouées")
options.add_argument("--quiet", action="store_true", help="n'afficher que les divergences")
args = options.parse_args()


def parse(value):
    try:
        return json.loads(value)
    except ValueError:
        return value


def key(answer):
    action = (answer or {}).get("action") or {}
    payload = {k: v for k, v in (action.get("payload") or {}).items() if k not in ("paymentCardIds",)}
    return action.get("type"), json.dumps(payload, sort_keys=True)


overrides = dict((item.split("=", 1)[0], parse(item.split("=", 1)[1])) for item in args.set)
tally = collections.Counter()
with gzip.open(os.path.join(args.logs, "requests.jsonl.gz"), "rt") as records:
    for line in records:
        record = json.loads(line)
        if args.match and not (record.get("match") or "").startswith(args.match):
            continue
        request = {**record["request"], **overrides}
        run = subprocess.run([BRIDGE], input=json.dumps(request).encode(), capture_output=True, cwd=SIM, timeout=120)
        try:
            answer = json.loads(run.stdout.decode().strip().splitlines()[-1])
        except (ValueError, IndexError):
            answer = {"action": None, "reason": "erreur SiteBridge : " + run.stderr.decode()[-300:]}
        same = key(answer) == key(record["answer"])
        tally["identiques" if same else "différentes"] += 1
        if not same or not args.quiet:
            game = (request.get("state") or {}).get("game") or {}
            before = (record["answer"].get("action") or {}).get("type")
            after = (answer.get("action") or {}).get("type")
            print(f"{'=' if same else '≠'} {(record.get('match') or '')[:8]} T{game.get('turnNumber')} {game.get('turnStep')} : {before} → {after} | {answer.get('reason', '')[:140]}")
        if args.limit and sum(tally.values()) >= args.limit:
            break
print(dict(tally))

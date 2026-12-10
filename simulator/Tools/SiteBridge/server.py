import argparse, gzip, http.server, json, os, random, subprocess, threading, time

HERE = os.path.dirname(os.path.abspath(__file__))
SIM = os.path.dirname(os.path.dirname(HERE))
BRIDGE = os.path.join(SIM, ".build/release/SiteBridge")
ORIGIN = "https://cyberpunk-tcg-sim.online"

options = argparse.ArgumentParser(description="Relais local entre cyberpunk-tcg-sim.online et SiteBridge")
options.add_argument("--deck", default="Decks/YYR/Maelstrom_Gear_Final.txt", help="deck joué, relatif au dossier simulator")
options.add_argument("--depth", type=int, default=3, help="profondeur de l'IA (1 à 6)")
options.add_argument("--tweaks", default="standard", help="réglages de l'IA (standard = réseau appris + plan du tour ; fights,board = ancienne IA)")
options.add_argument("--quick-reactions", action="store_true", help="jouer réellement les Quick en réaction (expérimental : sans cette option, l'IA note seulement le Quick qu'elle aurait joué)")
options.add_argument("--no-states", action="store_true", help="ne pas enregistrer l'état de chaque requête dans requests.jsonl.gz")
options.add_argument("--logs", default=os.path.join(HERE, "logs"), help="dossier des journaux")
args = options.parse_args()
args.logs = os.path.abspath(args.logs)
os.makedirs(args.logs, exist_ok=True)
LOG = os.path.join(args.logs, "decisions.jsonl")
GAMES = os.path.join(args.logs, "games.jsonl")
STATES = os.path.join(args.logs, "requests.jsonl.gz")
STUCK = os.path.join(args.logs, "stuck.jsonl")
WRITE = threading.Lock()
CONFIG = {"deck": args.deck, "depth": args.depth, "tweaks": args.tweaks}
if args.quick_reactions: CONFIG["quickReactions"] = True
RELAY = """<!doctype html><meta charset="utf-8"><title>Relais IA SimCore</title>
<body style="font:13px system-ui;background:#0b1220;color:#cfefff;padding:12px">
<b>Relais IA SimCore</b> : laisser cette fenêtre ouverte pendant la partie.<pre id="log"></pre>
<script>
const log = document.getElementById('log');
const line = t => { log.textContent = (t + '\\n' + log.textContent).slice(0, 4000); };
window.addEventListener('message', async ev => {
  if (ev.origin !== '""" + ORIGIN + """' || !ev.data || !ev.data.relayId) return;
  try {
    const r = await fetch(ev.data.path || '/decide', {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(ev.data.body)});
    const answer = await r.json();
    line((answer.action ? answer.action.type : '-') + ' | ' + (answer.reason || ''));
    ev.source.postMessage({relayId: ev.data.relayId, answer}, ev.origin);
  } catch (e) {
    ev.source.postMessage({relayId: ev.data.relayId, error: String(e)}, ev.origin);
  }
});
if (window.opener) window.opener.postMessage({relayReady: true}, '""" + ORIGIN + """');
line('prêt');
</script>"""


class Handler(http.server.BaseHTTPRequestHandler):
    def cors(self):
        self.send_header("Access-Control-Allow-Origin", ORIGIN)
        self.send_header("Access-Control-Allow-Methods", "POST, GET, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.send_header("Access-Control-Allow-Private-Network", "true")

    def reply(self, code, body):
        data = json.dumps(body).encode()
        self.send_response(code)
        self.cors()
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_OPTIONS(self):
        self.send_response(204)
        self.cors()
        self.end_headers()

    def do_GET(self):
        if self.path.startswith("/relay"):
            page = RELAY.encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(page)))
            self.end_headers()
            self.wfile.write(page)
            return
        self.reply(200, {"ok": True, "config": CONFIG})

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or b"{}")
        if self.path == "/gamelog":
            with open(GAMES, "a") as games:
                games.write(json.dumps({"t": time.time(), **body}) + "\n")
            return self.reply(200, {"saved": True})
        if self.path == "/report":
            report = subprocess.run(["python3", os.path.join(HERE, "ladder.py"), GAMES], capture_output=True, text=True)
            path = os.path.join(args.logs, "report.txt")
            with open(path, "w") as out:
                out.write(f"Deck : {CONFIG['deck']} — profondeur {CONFIG['depth']}\n\n" + report.stdout + report.stderr)
            return self.reply(200, {"report": path})
        if self.path == "/stuck":
            with WRITE, open(STUCK, "a") as stuck:
                stuck.write(json.dumps({"t": time.time(), **body}) + "\n")
            print(f"Blocage signalé ({body.get('kind')}) : partie {body.get('matchId')}", flush=True)
            return self.reply(200, {"saved": True})
        if self.path == "/config":
            CONFIG.update({k: v for k, v in body.items() if k in ("deck", "depth", "tweaks", "opponentDeck", "quickReactions")})
            return self.reply(200, CONFIG)
        request = {"state": body.get("state"), "memo": body.get("memo"), "seed": random.getrandbits(63), **CONFIG}
        started = time.time()
        run = subprocess.run([BRIDGE], input=json.dumps(request).encode(), capture_output=True, cwd=SIM, timeout=120)
        try:
            answer = json.loads(run.stdout.decode().strip().splitlines()[-1])
        except Exception:
            answer = {"action": None, "reason": "erreur SiteBridge: " + run.stderr.decode()[-400:]}
        answer["ms"] = int((time.time() - started) * 1000)
        pending = (((body.get("state") or {}).get("controls") or {}).get("pending") or {})
        if not args.no_states:
            with WRITE, gzip.open(STATES, "at") as states:
                states.write(json.dumps({"t": started, "match": body.get("matchId"), "watchdog": bool(body.get("watchdog")), "request": request, "answer": answer}) + "\n")
        with WRITE, open(LOG, "a") as log:
            log.write(json.dumps({"t": started, "match": body.get("matchId"), "turn": ((body.get("state") or {}).get("game") or {}).get("turnNumber"), "step": (body.get("state") or {}).get("game", {}).get("turnStep"),
                                  "pending": ((body.get("state") or {}).get("controls") or {}).get("pending", {}) and body["state"]["controls"]["pending"].get("type"),
                                  "options": [a.get("label") or a.get("type") for a in ((((body.get("state") or {}).get("controls") or {}).get("pending") or {}).get("actions") or [])],
                                  "prompt": ((((body.get("state") or {}).get("controls") or {}).get("pending") or {}).get("prompt") or "")[:200],
                                  "actions": [{k: a.get(k) for k in ("type", "label", "payload")} for a in pending.get("actions") or []],
                                  "required": ((body.get("state") or {}).get("controls") or {}).get("requiredAttacker"),
                                  "watchdog": bool(body.get("watchdog")),
                                  "answer": answer}) + "\n")
        self.reply(200, answer)

    def log_message(self, *args):
        pass


print(f"Relais prêt sur http://127.0.0.1:8765 — deck {CONFIG['deck']}, profondeur {CONFIG['depth']}", flush=True)
http.server.ThreadingHTTPServer(("127.0.0.1", 8765), Handler).serve_forever()

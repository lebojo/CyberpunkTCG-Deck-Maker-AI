import collections, glob, json, os, re, sys

SIM = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
GAMES = ARGS[0] if ARGS else os.path.join(os.path.dirname(os.path.abspath(__file__)), "logs", "games.jsonl")
MODES = {"network"} if "--all" not in sys.argv else None


def norm(name):
    return re.sub(r"[^a-z0-9]", "", (name or "").lower())


def load_decks():
    decks = {}
    for path in glob.glob(SIM + "/Decks/**/*.txt", recursive=True):
        cards = collections.Counter()
        for line in open(path, encoding="utf-8"):
            m = re.match(r"\s*(\d+)x\s+\S+\s+(.+)", line)
            if m:
                cards[norm(m.group(2))] += int(m.group(1))
        if cards:
            decks[path] = cards
    return decks


def opponent_cards(game):
    final = game["final"]
    me = final["self"]["playerId"]
    opp = next(v for k, v in final["players"].items() if k != me)
    seen = {}
    def take(card):
        if card and card.get("name") and card.get("id"):
            seen[card["id"]] = card["name"]
        for sub in (card or {}).get("attachments") or []:
            take(sub)
    for zone in ("trash", "field", "legends", "eddies", "hand"):
        for card in opp.get(zone) or []:
            take(card)
    return opp, collections.Counter(norm(n) for n in seen.values()), seen


def best_match(revealed, decks):
    total = sum(revealed.values()) or 1
    scored = []
    for path, cards in decks.items():
        hit = sum(min(n, cards.get(k, 0)) for k, n in revealed.items())
        scored.append((hit / total, -sum(cards.values()), path))
    scored.sort(reverse=True)
    return scored[0][0], scored[0][2]


def our_plays(game):
    me = game["me"]
    plays = collections.Counter()
    for line in game["log"]:
        m = re.match(r"(?:T\d+ )?" + re.escape(me) + r" (played|sold|equipped) (.+?)( by| into| to|\.)", line)
        if m:
            plays[(m.group(1), m.group(2))] += 1
    return plays


def main():
    decks = load_decks()
    games = [json.loads(l) for l in open(GAMES)]
    games = [g for g in games if MODES is None or g.get("mode") in MODES]
    print(f"{len(games)} parties ({'toutes' if MODES is None else 'partie rapide'})")
    archetypes = collections.Counter()
    wins = collections.Counter()
    card_stats = collections.defaultdict(lambda: [0, 0])
    for g in games:
        opp, revealed, names = opponent_cards(g)
        score, path = best_match(revealed, decks)
        label = path.split("/Decks/")[-1] if score >= 0.6 else "inconnu"
        archetypes[label] += 1
        wins[label] += g["won"]
        print(f"{'V' if g['won'] else 'D'} t{g['turns']:>2} {str(g['gigs']):>8} {g['opponent'][:18]:<18} deck «{(opp.get('deckName') or '?')[:28]}» {sum(revealed.values()):>2} cartes vues -> {label} ({score:.0%})")
        if label == "inconnu":
            print("    vues :", ", ".join(sorted(set(names.values()))))
        for (verb, card), n in our_plays(g).items():
            card_stats[(verb, card)][0 if g["won"] else 1] += n
    print("\nArchétypes croisés :")
    for label, n in archetypes.most_common():
        print(f"  {n:>3} parties, {wins[label]}/{n} victoires  {label}")
    print("\nNos cartes (victoires / défaites) :")
    for (verb, card), (w, l) in sorted(card_stats.items(), key=lambda x: -sum(x[1])):
        print(f"  {verb:<8} {card[:45]:<45} {w:>3} / {l:<3}")
    with open(os.path.join(os.path.dirname(GAMES), "ladder.weights"), "w") as out:
        for label, n in archetypes.items():
            if label != "inconnu":
                out.write(f"{n}\t{SIM}/Decks/{label}\n")


main()

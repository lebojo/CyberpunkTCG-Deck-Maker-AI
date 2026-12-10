import argparse
import json
import math
import os
import time

import numpy as np
import torch
import torch.nn as nn

DENSE = 157
SLOTS = 160
BAGS = 5


def row_dtype():
    return np.dtype([
        ("game", "<u4"), ("label", "<f4"), ("deck", "<u2"), ("rdeck", "<u2"), ("heuristic", "<f4"),
        ("dense", "<f4", (DENSE,)), ("cards", "<u2", (SLOTS,)),
    ])


def parse_source(text):
    path, _, keep = text.partition(":")
    return path, float(keep) if keep else 1.0


def load(sources, seed, game_offset, width):
    rng = np.random.default_rng(seed)
    files = []
    for path, keep in sources:
        data = np.memmap(path, dtype=row_dtype(), mode="r")
        mask = np.ones(len(data), dtype=bool)
        if keep < 1:
            games = np.unique(data["game"])
            chosen = rng.choice(games, size=int(len(games) * keep), replace=False)
            mask = np.isin(data["game"], chosen)
        files.append((path, data, mask))
    count = sum(int(mask.sum()) for _, _, mask in files)
    columns = {
        "game": np.empty(count, dtype=np.uint32), "label": np.empty(count, dtype=np.float32),
        "deck": np.empty(count, dtype=np.uint16), "rdeck": np.empty(count, dtype=np.uint16),
        "heuristic": np.empty(count, dtype=np.float32),
        "dense": np.empty((count, DENSE), dtype=np.float32), "cards": np.empty((count, SLOTS), dtype=np.int16),
    }
    at = 0
    for index, (path, data, mask) in enumerate(files):
        rows = np.flatnonzero(mask)
        for start in range(0, len(rows), 250_000):
            part = np.asarray(data[rows[start:start + 250_000]])
            end = at + len(part)
            columns["game"][at:end] = part["game"] + np.uint32(index * game_offset)
            for key in ("label", "deck", "rdeck", "heuristic"):
                columns[key][at:end] = part[key]
            columns["dense"][at:end] = part["dense"]
            cards = part["cards"]
            columns["cards"][at:end] = np.where(cards == 65535, width, cards).astype(np.int16)
            at = end
        print(f"{path} : {len(rows)} positions", flush=True)
    return columns


class ValueNet(nn.Module):
    def __init__(self, inputs, hidden, dropout):
        super().__init__()
        layers = []
        width = inputs
        for size in hidden:
            layers += [nn.Linear(width, size), nn.ReLU()]
            if dropout > 0:
                layers.append(nn.Dropout(dropout))
            width = size
        layers.append(nn.Linear(width, 1))
        self.net = nn.Sequential(*layers)

    def forward(self, x):
        return self.net(x).squeeze(-1)


class Exported(nn.Module):
    def __init__(self, path):
        super().__init__()
        spec = json.load(open(path))
        self.layers = nn.ModuleList()
        for layer in spec["layers"]:
            linear = nn.Linear(layer["inputs"], layer["outputs"])
            weights = np.array(layer["weights"], dtype=np.float32).reshape(layer["inputs"], layer["outputs"]).T
            linear.weight.data = torch.tensor(weights)
            linear.bias.data = torch.tensor(np.array(layer["bias"], dtype=np.float32))
            self.layers.append(linear)

    def forward(self, x):
        for index, layer in enumerate(self.layers):
            x = layer(x)
            if index < len(self.layers) - 1:
                x = torch.relu(x)
        return x.squeeze(-1)


def logloss(p, y):
    p = np.clip(p, 1e-6, 1 - 1e-6)
    return float(-np.mean(y * np.log(p) + (1 - y) * np.log(1 - p)))


def accuracy(p, y):
    decided = y != 0.5
    return float(np.mean((p[decided] > 0.5) == (y[decided] > 0.5)))


def calibration(p, y, bins=10):
    edges = np.linspace(0, 1, bins + 1)
    out = []
    for low, high in zip(edges[:-1], edges[1:]):
        m = (p >= low) & (p < high if high < 1 else p <= high)
        if m.sum() > 0:
            out.append({"bin": f"{low:.1f}-{high:.1f}", "n": int(m.sum()), "predicted": float(p[m].mean()), "observed": float(y[m].mean())})
    return out


def fit_heuristic(train_h, train_y, val_h):
    x = torch.tensor(np.clip(train_h, -5000, 5000) / 300.0, dtype=torch.float32)
    y = torch.tensor(train_y, dtype=torch.float32)
    a = torch.zeros(1, requires_grad=True)
    b = torch.zeros(1, requires_grad=True)
    opt = torch.optim.LBFGS([a, b], max_iter=200)

    def closure():
        opt.zero_grad()
        loss = nn.functional.binary_cross_entropy_with_logits(a * x + b, y)
        loss.backward()
        return loss

    opt.step(closure)
    xv = torch.tensor(np.clip(val_h, -5000, 5000) / 300.0, dtype=torch.float32)
    return torch.sigmoid(a * xv + b).detach().numpy()


def lambda_returns(games, labels, predictions, lam):
    targets = labels.copy()
    order = np.arange(len(games))
    start = 0
    while start < len(games):
        end = start
        while end < len(games) and games[end] == games[start]:
            end += 1
        for s in range(2):
            rows = order[start + s:end:2]
            following = labels[rows[-1]] if len(rows) else 0
            for row in rows[::-1]:
                targets[row] = following
                following = (1 - lam) * predictions[row] + lam * following
        start = end
    return targets


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", nargs="+", required=True)
    parser.add_argument("--cards-json", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--hidden", default="128,64")
    parser.add_argument("--epochs", type=int, default=12)
    parser.add_argument("--batch", type=int, default=2048)
    parser.add_argument("--lr", type=float, default=2e-3)
    parser.add_argument("--weight-decay", type=float, default=1e-4)
    parser.add_argument("--val-fraction", type=float, default=0.1)
    parser.add_argument("--exclude-decks", default="")
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--dropout", type=float, default=0.0)
    parser.add_argument("--drop-bags", default="")
    parser.add_argument("--teacher", default="")
    parser.add_argument("--lam", type=float, default=0.8)
    parser.add_argument("--mix", type=float, default=0.0)
    parser.add_argument("--late-weight", type=float, default=0.0)
    parser.add_argument("--eval-data", nargs="*", default=[])
    parser.add_argument("--init", default="", help="réseau JSON de départ (affinage, ex. Sources/SimCore/Resources/value_net.json)")
    args = parser.parse_args()

    torch.manual_seed(args.seed)
    keys = [card["key"] for card in json.load(open(args.cards_json))["cards"]]
    card_total = len(keys)
    width = BAGS * card_total
    data = load([parse_source(s) for s in args.data], args.seed, 1 << 24, width)
    if args.exclude_decks:
        excluded = np.array([int(x) for x in args.exclude_decks.split(",")])
        keep = ~np.isin(data["deck"], excluded) & ~np.isin(data["rdeck"], excluded)
        data = {key: value[keep] for key, value in data.items()}
    count = len(data["game"])
    games = np.unique(data["game"])
    rng = np.random.default_rng(args.seed)
    val_games = rng.choice(games, size=int(len(games) * args.val_fraction), replace=False)
    is_val = np.isin(data["game"], val_games)
    print(f"positions {count} (train {int((~is_val).sum())}, validation {int(is_val.sum())}), parties {len(games)} (validation {len(val_games)})")
    print(f"résultats : victoires {np.mean(data['label'] == 1):.3f}, défaites {np.mean(data['label'] == 0):.3f}, nuls {np.mean(data['label'] == 0.5):.3f}")

    device = torch.device("mps" if torch.backends.mps.is_available() else "cpu")
    inputs = DENSE
    total = np.zeros(inputs)
    squares = np.zeros(inputs)
    train_rows = 0
    for start in range(0, count, 500_000):
        block = data["dense"][start:start + 500_000][~is_val[start:start + 500_000]].astype(np.float64)
        total += block.sum(axis=0)
        squares += (block ** 2).sum(axis=0)
        train_rows += len(block)
    mean = (total / train_rows).astype(np.float32)
    std = np.sqrt(np.maximum(squares / train_rows - (total / train_rows) ** 2, 0)).astype(np.float32)
    std[std < 1e-6] = 1.0
    raw = torch.from_numpy(data["dense"])
    x_cards = torch.from_numpy(data["cards"])
    labels = data["label"].astype(np.float32)
    x_mean = torch.tensor(mean).to(device)
    x_std = torch.tensor(std).to(device)

    def features(indices, normalize=True):
        dense = raw[indices].to(device)
        if normalize:
            dense = (dense - x_mean) / x_std
        slots = x_cards[indices].to(device).long()
        counts = torch.zeros(len(indices), width + 1, device=device)
        counts.scatter_add_(1, slots, torch.ones_like(slots, dtype=torch.float32))
        return torch.cat([dense, counts[:, :width]], dim=1)

    targets = labels.copy()
    if args.teacher and args.mix > 0:
        teacher = Exported(args.teacher).to(device).eval()
        predictions = np.empty(count, dtype=np.float32)
        with torch.no_grad():
            for start in range(0, count, 32768):
                idx = np.arange(start, min(count, start + 32768))
                predictions[idx] = torch.sigmoid(teacher(features(idx, normalize=False))).cpu().numpy()
        returns = lambda_returns(data["game"], labels, predictions, args.lam)
        targets = (1 - args.mix) * labels + args.mix * returns
        print(f"cibles : mélange {args.mix} de λ-retours (λ={args.lam}) du professeur {args.teacher} ; perte du professeur {logloss(predictions[is_val], labels[is_val]):.4f}")
    y = torch.tensor(targets)
    turns_all = data["dense"][:, 0]
    weights = torch.tensor((1 + args.late_weight * np.clip(turns_all, 0, 16) / 14).astype(np.float32))

    train_idx = np.where(~is_val)[0]
    val_idx = np.where(is_val)[0]

    hidden = [int(h) for h in args.hidden.split(",") if h]
    model = ValueNet(inputs + width, hidden, args.dropout).to(device)
    if args.init:
        spec = json.load(open(args.init))
        linears = [m for m in model.net if isinstance(m, nn.Linear)]
        assert len(linears) == len(spec["layers"])
        for index, (linear, layer) in enumerate(zip(linears, spec["layers"])):
            w = np.array(layer["weights"], dtype=np.float64).reshape(layer["inputs"], layer["outputs"]).T.copy()
            b = np.array(layer["bias"], dtype=np.float64)
            if index == 0:
                b = b + (w[:, :inputs] * mean[None, :]).sum(axis=1)
                w[:, :inputs] = w[:, :inputs] * std[None, :]
            linear.weight.data = torch.tensor(w, dtype=torch.float32).to(device)
            linear.bias.data = torch.tensor(b, dtype=torch.float32).to(device)
        print(f"initialisé depuis {args.init}", flush=True)
    opt = torch.optim.AdamW(model.parameters(), lr=args.lr, weight_decay=args.weight_decay)
    steps = args.epochs * math.ceil(len(train_idx) / args.batch)
    sched = torch.optim.lr_scheduler.OneCycleLR(opt, max_lr=args.lr, total_steps=steps)

    def predict(indices):
        model.eval()
        out = []
        with torch.no_grad():
            for start in range(0, len(indices), 32768):
                out.append(torch.sigmoid(model(features(indices[start:start + 32768]))).cpu().numpy())
        model.train()
        return np.concatenate(out)

    history = []
    best = (float("inf"), None)
    if args.init:
        pv0 = predict(val_idx)
        print(f"départ : perte validation {logloss(pv0, labels[val_idx]):.4f}, précision {accuracy(pv0, labels[val_idx]):.4f}", flush=True)
        best = (logloss(pv0, labels[val_idx]), {k: v.detach().cpu().clone() for k, v in model.state_dict().items()})
    for epoch in range(args.epochs):
        began = time.time()
        perm = np.random.default_rng(args.seed + epoch).permutation(train_idx)
        total = 0.0
        for start in range(0, len(perm), args.batch):
            idx = perm[start:start + args.batch]
            logits = model(features(idx))
            per = nn.functional.binary_cross_entropy_with_logits(logits, y[idx].to(device), reduction="none")
            w = weights[idx].to(device)
            loss = (per * w).sum() / w.sum()
            opt.zero_grad()
            loss.backward()
            opt.step()
            sched.step()
            total += loss.item() * len(idx)
        pv = predict(val_idx)
        val_loss = logloss(pv, labels[val_idx])
        val_acc = accuracy(pv, labels[val_idx])
        history.append({"epoch": epoch + 1, "train_loss": total / len(perm), "val_loss": val_loss, "val_acc": val_acc})
        print(f"époque {epoch + 1:2d} : perte train {total / len(perm):.4f}, perte validation {val_loss:.4f}, précision validation {val_acc:.4f} ({time.time() - began:.0f} s)", flush=True)
        if val_loss < best[0]:
            best = (val_loss, {k: v.detach().cpu().clone() for k, v in model.state_dict().items()})
    model.load_state_dict(best[1])

    pv = predict(val_idx)
    yv = labels[val_idx]
    base = np.full_like(yv, labels[train_idx].mean())
    heur = fit_heuristic(data["heuristic"][train_idx], labels[train_idx], data["heuristic"][val_idx])
    turns = data["dense"][val_idx, 0]
    report = {
        "positions": int(count), "games": int(len(games)), "validation_games": int(len(val_games)),
        "args": vars(args),
        "history": history,
        "validation": {
            "model": {"logloss": logloss(pv, yv), "accuracy": accuracy(pv, yv)},
            "constant": {"logloss": logloss(base, yv), "accuracy": accuracy(base, yv)},
            "heuristic_calibrated": {"logloss": logloss(heur, yv), "accuracy": accuracy(heur, yv)},
        },
        "calibration": calibration(pv, yv),
        "by_turn": [],
    }
    for low, high in [(0, 4), (4, 8), (8, 12), (12, 14), (14, 16), (16, 99)]:
        m = (turns >= low) & (turns < high)
        if m.sum() > 100:
            report["by_turn"].append({"turns": f"{low}-{high - 1}", "n": int(m.sum()),
                                      "model_acc": accuracy(pv[m], yv[m]), "heuristic_acc": accuracy(heur[m], yv[m]),
                                      "model_loss": logloss(pv[m], yv[m]), "heuristic_loss": logloss(heur[m], yv[m])})
    for path in args.eval_data:
        extra = np.fromfile(path, dtype=row_dtype())
        extra_full = extra["dense"].astype(np.float32)
        extra_cards = extra["cards"].astype(np.int64)
        extra_cards[extra_cards == 65535] = width
        model.eval()
        out = []
        with torch.no_grad():
            for start in range(0, len(extra), 32768):
                dense = (torch.tensor(extra_full[start:start + 32768]).to(device) - x_mean) / x_std
                slots = torch.tensor(extra_cards[start:start + 32768]).to(device)
                counts = torch.zeros(len(slots), width + 1, device=device)
                counts.scatter_add_(1, slots, torch.ones_like(slots, dtype=torch.float32))
                out.append(torch.sigmoid(model(torch.cat([dense, counts[:, :width]], dim=1))).cpu().numpy())
        pe = np.concatenate(out)
        ye = extra["label"].astype(np.float32)
        te = extra["dense"][:, 0]
        entry = {"logloss": logloss(pe, ye), "accuracy": accuracy(pe, ye), "positions": int(len(extra)),
                 "late_logloss": logloss(pe[te >= 11], ye[te >= 11]), "late_accuracy": accuracy(pe[te >= 11], ye[te >= 11])}
        report["validation"][os.path.basename(path)] = entry
    print(json.dumps(report["validation"], indent=1))
    for entry in report["by_turn"]:
        print(entry)

    state = [m for m in model.net if isinstance(m, nn.Linear)]
    dropped = [int(b) for b in args.drop_bags.split(",") if b]
    layers = []
    for index, layer in enumerate(state):
        w = layer.weight.detach().cpu().numpy().astype(np.float64)
        b = layer.bias.detach().cpu().numpy().astype(np.float64)
        if index == 0:
            wd = w[:, :inputs] / std[None, :]
            b = b - (w[:, :inputs] * (mean / std)[None, :]).sum(axis=1)
            wc = w[:, inputs:].copy()
            for bag in dropped:
                wc[:, bag * card_total:(bag + 1) * card_total] = 0
            w = np.concatenate([wd, wc], axis=1)
        layers.append({"inputs": int(w.shape[1]), "outputs": int(w.shape[0]),
                       "weights": [round(float(v), 6) for v in w.T.reshape(-1)],
                       "bias": [round(float(v), 6) for v in b]})
    export = {"denseCount": DENSE, "bagCount": BAGS, "cardKeys": keys, "layers": layers}
    with open(args.out, "w") as handle:
        json.dump(export, handle, separators=(",", ":"))
    with open(os.path.splitext(args.out)[0] + ".report.json", "w") as handle:
        json.dump(report, handle, indent=1)
    exported = Exported(args.out).to(device).eval()
    with torch.no_grad():
        check = torch.sigmoid(exported(features(val_idx[:2048], normalize=False))).cpu().numpy()
    print(f"contrôle de l'export : écart max {float(np.abs(check - pv[:2048]).max()):.2e}")


if __name__ == "__main__":
    main()

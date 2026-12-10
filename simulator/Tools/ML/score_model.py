import argparse
import json
import sys
from pathlib import Path

import numpy as np
import torch

sys.path.insert(0, str(Path(__file__).resolve().parent))
from train_value import DENSE, Exported, accuracy, calibration, logloss, row_dtype


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", required=True)
    parser.add_argument("--models", nargs="+", required=True)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()
    rows = np.fromfile(args.data, dtype=row_dtype())
    dense = rows["dense"].astype(np.float32)
    labels = rows["label"].astype(np.float32)
    turns = dense[:, 0]
    results = {}
    for path in args.models:
        model = Exported(path).eval()
        width = model.layers[0].in_features - DENSE
        cards = rows["cards"].astype(np.int64)
        cards[cards == 65535] = width
        out = []
        with torch.no_grad():
            for start in range(0, len(rows), 32768):
                slots = torch.tensor(cards[start:start + 32768])
                counts = torch.zeros(len(slots), width + 1)
                counts.scatter_add_(1, slots, torch.ones_like(slots, dtype=torch.float32))
                x = torch.cat([torch.tensor(dense[start:start + 32768]), counts[:, :width]], dim=1)
                out.append(torch.sigmoid(model(x)).numpy())
        p = np.concatenate(out)
        entry = {"logloss": round(logloss(p, labels), 4), "accuracy": round(accuracy(p, labels), 4)}
        for low, high in [(0, 4), (4, 8), (8, 11), (11, 13), (13, 15), (15, 99)]:
            m = (turns >= low) & (turns < high)
            if m.sum() > 50:
                entry[f"t{low}-{high - 1}"] = (round(logloss(p[m], labels[m]), 4), round(accuracy(p[m], labels[m]), 4), int(m.sum()))
        entry["calibration"] = calibration(p, labels)
        results[Path(path).name] = entry
        if not args.json:
            print(Path(path).name, {k: v for k, v in entry.items() if k != "calibration"})
    if args.json:
        print(json.dumps(results, indent=1))


if __name__ == "__main__":
    main()

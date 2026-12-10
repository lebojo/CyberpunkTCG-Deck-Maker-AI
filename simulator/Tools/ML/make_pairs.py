import random
import sys
from pathlib import Path

data = Path(sys.argv[1])
ours = sys.argv[2]


def read(name):
    return [line.strip() for line in open(data / name) if line.strip()]


def write(name, pairs):
    (data / name).write_text("".join(f"{a}\t{b}\n" for a, b in pairs))


opp = read("opp_decks.txt")
blk = read("blk_decks.txt")
hold = read("holdout_decks.txt")
train = read("train_decks.txt")
rng = random.Random(11)
write("pairs_mirror.tsv", [(d, d) for d in [ours] + opp])
write("pairs_opp.tsv", [(ours, d) for d in opp])
write("pairs_blk.tsv", [(ours, d) for d in blk])
holdout_pairs = [(a, b) for i, a in enumerate(hold) for b in hold[i + 1:]]
rng.shuffle(holdout_pairs)
write("pairs_holdout.tsv", holdout_pairs[:100])
write("pairs_train.tsv", [tuple(rng.sample(train, 2)) for _ in range(100)])

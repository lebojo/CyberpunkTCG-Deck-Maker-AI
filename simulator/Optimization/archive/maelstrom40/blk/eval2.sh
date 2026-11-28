#!/bin/sh
# eval2.sh <deck.txt> <games> <seed> [workers] -> same as eval.sh but for AI v2: report in blk/out2/, results in blk/results2.tsv
DECK=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
G=$2; S=$3; W=${4:-3}
cd "$(dirname "$0")/../../.."
OUT=Optimization/maelstrom40/blk/out2/$(basename "$1" .txt)-$G-s$S.txt
T0=$(date +%s)
.build/release/DeckSim "$DECK" Gauntlet/*.txt Gauntlet/community/*.txt Gauntlet/recent/*.txt --gauntlet --card-stats --games "$G" --seed "$S" --workers "$W" --no-live > "$OUT" 2>&1
printf "%s\t%s\ts%s\t%s\t%ss\n" "$(basename "$1" .txt)" "$G" "$S" "$(grep -E 'win rate global' "$OUT")" "$(($(date +%s)-T0))" >> Optimization/maelstrom40/blk/results2.tsv
grep -E "win rate global" "$OUT" || tail -3 "$OUT"

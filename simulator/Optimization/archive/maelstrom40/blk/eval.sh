#!/bin/sh
# eval.sh <deck.txt> <games> <seed> [workers] -> full gauntlet (Gauntlet/*.txt + community + recent), report in blk/out/<deck>-<games>-s<seed>.txt
DECK=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
G=$2; S=$3; W=${4:-2}
cd "$(dirname "$0")/../../.."
OUT=Optimization/maelstrom40/blk/out/$(basename "$1" .txt)-$G-s$S.txt
.build/release/DeckSim "$DECK" Gauntlet/*.txt Gauntlet/community/*.txt Gauntlet/recent/*.txt --gauntlet --card-stats --games "$G" --seed "$S" --workers "$W" --no-live > "$OUT" 2>&1
printf "%s\t%s\ts%s\t%s\n" "$(basename "$1" .txt)" "$G" "$S" "$(grep -E 'win rate global' "$OUT")" >> Optimization/maelstrom40/blk/results.tsv
grep -E "win rate global" "$OUT" || tail -3 "$OUT"

#!/bin/sh
# eval.sh deck.txt [games per opponent] -> global WR, full report in out/
DECK=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
cd "$(dirname "$0")/../.."
G=${2:-200}
OUT=Optimization/maelstrom40/out/$(basename "$1" .txt)-$G.txt
.build/release/DeckSim "$DECK" Gauntlet/*.txt Gauntlet/community/*.txt --gauntlet --card-stats --games "$G" --seed 42 --no-live > "$OUT" 2>&1
grep -E "win rate global" "$OUT"

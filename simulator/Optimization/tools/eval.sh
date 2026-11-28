#!/bin/sh
# eval.sh <deck.txt> <games per opponent> <out dir>  -> gauntlet vs Decks/ (minus finals, see gauntlet.sh), prints global WR; full report (matchups + card stats) in <out dir>/<deck>-<games>.txt
DECK=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
G=${2:-100}
mkdir -p "$3"; OUTDIR=$(cd "$3" && pwd)
cd "$(dirname "$0")/../.."
OUT=$OUTDIR/$(basename "$1" .txt)-$G.txt
.build/release/DeckSim "$DECK" $(Optimization/tools/gauntlet.sh "$DECK") --gauntlet --card-stats --games "$G" --seed 42 --no-live > "$OUT" 2>&1
grep -E "win rate global" "$OUT" || tail -3 "$OUT"

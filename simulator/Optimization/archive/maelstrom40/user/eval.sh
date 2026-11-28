#!/bin/sh
# eval.sh <deck.txt> <games/opp> <seed> [workers] -> appends to user/results.tsv; report in user/out/<deck>-<games>-s<seed>.txt
U=$(cd "$(dirname "$0")" && pwd)
DECK=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
G=$2; S=$3; W=${4:-5}
N=$(basename "$1" .txt)
OUT=$U/out/$N-$G-s$S.txt
cd "$U/../../.."
.build/release/DeckSim "$DECK" Gauntlet/*.txt Gauntlet/community/*.txt Gauntlet/recent/*.txt --gauntlet --card-stats --block-lookahead on --games "$G" --seed "$S" --workers "$W" --no-live > "$OUT" 2>&1
wr=$(grep -E "win rate global" "$OUT" | awk '{print $5, $6}')
printf "%s\t%s\t%s\t%s\n" "$N" "$G" "$S" "$wr" >> "$U/results.tsv"
echo "$N $G s$S $wr"

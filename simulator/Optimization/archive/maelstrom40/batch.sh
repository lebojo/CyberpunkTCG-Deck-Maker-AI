#!/bin/sh
# batch.sh BASE GAMES "name|ops" ...   -> results appended to results.tsv
cd "$(dirname "$0")"
BASE=$1; G=$2; shift 2
for spec in "$@"; do
  n=${spec%%|*}; ops=${spec#*|}
  python3 deck.py "$BASE" v/$n.txt "M40 $n" $ops >/dev/null || { echo "$n ILLEGAL"; continue; }
  wr=$(./eval.sh v/$n.txt $G | grep "win rate global" | awk '{print $5, $6}')
  per=""
  printf "%s\t%s\t%s\t%s\t%s\n" "$n" "$G" "$wr" "$per" "$ops" | tee -a results.tsv
done

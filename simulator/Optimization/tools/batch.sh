#!/bin/sh
# batch.sh <project dir> <base deck> <games> "name|ops" ...
# ops (deck.py): -card-key-prefix:N  +card-key-prefix:N  L:old-legend-prefix=new-legend-prefix   (empty ops = copy of base)
# Writes <project>/v/<name>.txt, report in <project>/out/, appends a line to <project>/results.tsv
T=$(cd "$(dirname "$0")" && pwd)
P=$1; BASE=$2; G=$3; shift 3
mkdir -p "$P/v" "$P/out"
for spec in "$@"; do
  n=${spec%%|*}; ops=${spec#*|}
  python3 "$T/deck.py" "$BASE" "$P/v/$n.txt" "$(basename "$P") $n" $ops >/dev/null || { echo "$n ILLEGAL ($ops)"; continue; }
  wr=$("$T/eval.sh" "$P/v/$n.txt" "$G" "$P/out" | awk '/win rate global/{print $5, $6}')
  printf "%s\t%s\t%s\t%s\n" "$n" "$G" "$wr" "$ops" | tee -a "$P/results.tsv"
done

#!/bin/bash
# mk.sh <base> "name ops..." ... -> user/v/<name>.txt, ops logged in user/variants.tsv
U=$(cd "$(dirname "$0")" && pwd); T=$U/../../tools
B=$1; shift
for s in "$@"; do set -- $s; n=$1; shift
  if python3 "$T/deck.py" "$U/v/$B.txt" "$U/v/$n.txt" "user $n" "$@" >/dev/null; then printf "%s\t%s\t%s\n" "$n" "$B" "$*" >> "$U/variants.tsv"; echo "$n ok"; else echo "$n ILLEGAL $*"; fi
done

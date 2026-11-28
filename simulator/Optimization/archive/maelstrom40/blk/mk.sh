#!/bin/sh
# mk.sh <base> <name> ops...  -> v/<name>.txt
cd "$(dirname "$0")"
B=$1; N=$2; shift 2
python3 ../../tools/deck.py "$B" v/$N.txt "M40 blk $N" "$@"

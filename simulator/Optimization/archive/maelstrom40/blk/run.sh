#!/bin/sh
# run.sh <games> <seed> name... -> runs eval sequentially
cd "$(dirname "$0")"
G=$1; S=$2; shift 2
for n in "$@"; do ./eval.sh v/$n.txt $G $S 10 | sed "s/^/$n $G s$S: /"; done

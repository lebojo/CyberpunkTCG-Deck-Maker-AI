#!/bin/sh
# run2.sh <games> <seed> <workers> name... -> runs eval2 sequentially
cd "$(dirname "$0")"
G=$1; S=$2; W=$3; shift 3
for n in "$@"; do ./eval3.sh v/$n.txt $G $S $W | sed "s/^/$n $G s$S: /"; done

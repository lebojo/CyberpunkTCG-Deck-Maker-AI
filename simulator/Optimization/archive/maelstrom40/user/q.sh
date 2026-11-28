#!/bin/sh
# q.sh <games> <seed> <parallel> <workers> deck... -> runs eval.sh on each deck, <parallel> at a time
G=$1; S=$2; P=$3; W=$4; shift 4
U=$(cd "$(dirname "$0")" && pwd)
printf "%s\n" "$@" | xargs -P "$P" -I{} "$U/eval.sh" {} "$G" "$S" "$W"

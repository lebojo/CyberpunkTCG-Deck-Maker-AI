#!/bin/zsh
set -e
data=${1:?dossier des paires}
tweaks=${2:-standard}
tweaksb=${3:-fights,board}
games=${4:-1600}
sets=${SETS:-mirror opp blk tour holdout}
seeds=${SEEDS:-101 202}
depth=${DEPTH:-5}
depthb=${DEPTH_B:-$depth}
bin=${VALUE_DATA:-$(dirname $0)/../../.build/release/ValueData}
for set in ${=sets}; do
  for seed in ${=seeds}; do
    print -n "$set graine $seed : "
    $bin arena --pairs $data/pairs_$set.tsv --games $games --seed $seed --depth $depth --depth-b $depthb --tweaks $tweaks --tweaks-b $tweaksb
  done
done

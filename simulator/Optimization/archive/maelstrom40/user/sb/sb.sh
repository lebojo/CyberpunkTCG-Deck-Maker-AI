#!/bin/bash
# sb.sh <deck.txt> <games> <seed> <set> [workers] ; set = blue|other -> sb/out/<deck>-<set>-<games>-s<seed>.txt, appends sb/results.tsv
S=$(cd "$(dirname "$0")" && pwd)
DECK=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
G=$2; SEED=$3; SET=$4; W=${5:-4}
N=$(basename "$1" .txt)
cd "$S/../../../.."
case $SET in
 blue) O="Gauntlet/Meta2_Alt_Hanako_Jackie_BBG.txt Gauntlet/community/C01_Hanako_Control.txt Gauntlet/recent/R21_BBG_Alt.txt Gauntlet/Own_Netrunner_Blue.txt Gauntlet/community/C32_Mono_Blue_Control.txt";;
 other) O="Gauntlet/Own_Green_Panam.txt Gauntlet/community/C06_Panam_Panam_Panam.txt Gauntlet/community/C17_Force_Playing_Sasha.txt Gauntlet/community/C16_Chrome_Armageddon_Sapiens_modded.txt Gauntlet/Meta1_DumDum_RiverWard_Royce_RYY.txt Gauntlet/Meta3_Goro_Saburo_Yorinobu_GGR.txt";;
esac
OUT=$S/out/$N-$SET-$G-s$SEED.txt
.build/release/DeckSim "$DECK" $O --gauntlet --block-lookahead on --games "$G" --seed "$SEED" --workers "$W" --no-live > "$OUT" 2>&1
r=$(grep -E "^  vs |win rate global" "$OUT" | sed -E 's/^  vs (.{0,14}).* ([0-9.]+%) .*/\1=\2/; s/.*win rate global : ([0-9.]+%).*/ALL=\1/' | tr '\n' ' ')
printf "%s\t%s\t%s\t%s\t%s\n" "$N" "$SET" "$G" "$SEED" "$r" >> "$S/results.tsv"; echo "$N $SET $r"

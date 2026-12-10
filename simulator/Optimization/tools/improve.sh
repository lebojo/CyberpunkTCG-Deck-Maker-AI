#!/bin/sh
# improve.sh deck.txt [DeckSim options]  -> bilan du deck contre tout le gauntlet (Decks/ sans les decks finaux)
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
DECK=$(cd "$(dirname "$1")" && pwd)/$(basename "$1"); shift
cd "$ROOT" && swift run -c release DeckSim "$DECK" $(Optimization/tools/gauntlet.sh "$DECK") --improve "$@"

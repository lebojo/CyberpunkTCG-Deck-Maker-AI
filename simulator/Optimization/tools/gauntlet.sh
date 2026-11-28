#!/bin/sh
# gauntlet.sh [deck.txt]  -> paths of the gauntlet opponents: every Decks/<CODE>/*.txt except "# Source: final" decks and the tested deck
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
SELF=""
[ -n "$1" ] && SELF=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
for f in "$ROOT"/Decks/*/*.txt; do
  [ "$f" = "$SELF" ] && continue
  grep -q '^# Source: final' "$f" && continue
  echo "$f"
done

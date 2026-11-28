# BEST (ze4) vs the current meta (2026-11-17)

Source: netdeck.gg public Standard decks, `sort=recent` (40) + `sort=popular` (40; the API sorts this by card count, `views` doesn't exist). Main `deck` zone only (sideboard dropped). 3 duplicates of Gauntlet/community decks skipped, so 74 decks remain, all legal. They were in `Gauntlet/recent/R01..R74` (now `../../Decks/<CODE>/R01…R74_*.txt`, `# Source: recent`).

## Result (300 games/opponent, seed 42, --workers 5)
**Global: 87.6% ± 0.4%** (old gauntlet: 83.4%). Report: `../archive/maelstrom40/out/recent/BEST-recent-300.txt`.

| Archetype | WR | Decks |
|---|---|---|
| Blue control/netrunner | 84.1% | 15 |
| Green | 86.6% | 13 |
| Red aggro | 89.7% | 16 |
| Yellow | 88.7% | 30 |

## Worst matchups (for the sideboard guide)
| Deck | Legends | WR |
|---|---|---|
| R19 New Deck (YR mirror) | Kerry Axe / Viktor Sit Down / Adam Smasher Ender | 70.3% |
| R21 BBG Alt | Alt Cunningham / Hanako Daughter / Jackie Pour One Out | 72.3% |
| R28 Why are you Green? (GR) | Dexter Off the Grid / Padre / Jackie Mama's Favorite | 72.3% |
| R01 BBG Ver 1.3 | Alt / Hanako / Jackie | 73.0% |
| R72 bbg hybrid | Alt / Hanako / Jackie | 74.0% |
| R29 Control | Alt / Hanako / Jackie | 75.3% |
| R46 Riders on the Storm (V2) (GR) | Hanako / Panam Nomad Cavalry / Adam Smasher | 76.7% |
| R30 BBG Control Alt "Canc" | Alt / Hanako / Jackie | 77.3% |
| R10 Mono Green | Hanako / Panam Nomad Cavalry / Goro | 77.7% |
| R38 R+G Assault | | 79.7% |

The main threat is the BBG Alt/Hanako/Jackie control shell. It's 5 of the 10 worst decks and the most common archetype in recent lists. After that come Green/Red Panam/Padre decks and the Kerry/Viktor/Smasher Yellow-Red mirror.

## Decision
No archetype is below 65% (the worst single deck is 70%), so the tweak step wasn't triggered and BEST.txt is unchanged.

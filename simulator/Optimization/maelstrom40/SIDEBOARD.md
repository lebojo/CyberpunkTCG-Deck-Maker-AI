# Maelstrom Gear Rush (BEST, ze4): sideboard

## Sideboard size: 7 cards
No official rule could be found. The netdeck.gg public decks (120 most-liked standard decks, read-only) show it clearly: 77 have a non-empty sideboard, and 74 of them hold exactly **7 cards** (2 have 6, 1 has 3). 7 is assumed.

## Sideboard (7)
- 3x Chrome Fang (Red, RAM 1, cost 5, power 6: rival Units can't steal Gigs above their power until your next turn)
- 2x Kerry Eurodyne — The Last Rockerboy (Red, RAM 1, cost 4, power 5, ROCKER)
- 2x Over the Edge (Red, RAM 2, defeat a Unit with power ≤ a friendly d20)

All are legal with Viktor Sit Down / Kerry Axe / Johnny RR (RAM Yellow 4, Red 2). Every post-sideboard deck passes `check` and stays at 40 cards (../archive/maelstrom40/sb/F_*.txt).

## Guide (direct duels, 1000 games, seed 42; ±2.9 pts at 95 %)
| Opponent | In | Out | Before → After |
|---|---|---|---|
| **Blue/BBG control** (Own_Netrunner_Blue, C01 Hanako Control, recent BBG Alt/Hanako/Jackie R21/R01/R72) | +3 Chrome Fang, +2 Kerry LR | −2 Kiroshi Optics, −1 Royce, −2 Swordwise Huscle | NB 57.1 → 60.6 ; C01 70.4 → 73.2 ; R21 71.8 → **77.3** ; R01 72.1 → 73.6 ; R72 73.5 → 76.6 (average +3.3) |
| **Sasha / MaxTac** (C17 Force Playing Sasha) | +2 Kerry LR, +2 Over the Edge | −2 All is Lost, −2 Kiroshi | 61.4 → 64.7 (+3.3, borderline) |
| **Red/Green aggro with big Units** (C06 Panam×3, C16 Chrome Armageddon) | +2 Kerry LR, +1 Over the Edge | −2 Swordwise, −1 Royce | C06 71.2 → 73.5 ; C16 65.0 → 67.8 (+2.3/+2.8, within noise; optional) |
| **Green Panam** (Own_Green_Panam), GR Dexter/Padre (R28), C28 Never fade away, **YR mirror** (R19 Kerry/Viktor/Adam) | **no change** | — | GP 66.2 (best 68.7 with Fang −Swordwise −Royce, noise) ; R28 70.6 (every package 66–71) ; C28 70.0 (packages 63–70, i.e. worse) ; R19 72.3 (70–74, noise) |

The only gains clearly above noise are against blue control: Chrome Fang locks the high-value Gigs that slow decks with small Units try to take back, and Kerry LR adds card draw in long games. The Kiroshi, Royce and Swordwise slots matter less in those matchups.

## Rejected (500-game screen, 7 opponents)
- Blockers (Secondhand Bombus, Mandibular Upgrade, Meredith Stout (legal, RAM 1 Red), Augmented Negotiators, La Llorona) in for Detonate: −2 to −16 points, clearly worse everywhere.
- −3 Detonate for anything: almost always negative (Detonate stays main even against decks with little Gear).
- The Heist, Gorilla Arms, Industrial Assembly, Gilded Matón, Caliber, Offduty Malfini, Minotaur, Heywood, Ruthless Lowlife, Live with the Aftermath: neutral to negative (Live −Safety C06 75.6 / GP 70.6 at 500 games did not justify a slot over Fang/Kerry).
- −3 Safety Override variants: neutral.

Raw data: ../archive/maelstrom40/sb/raw_results.txt (screens at 500 games, `F_` lines at 1000), decks ../archive/maelstrom40/sb/F_*.txt.

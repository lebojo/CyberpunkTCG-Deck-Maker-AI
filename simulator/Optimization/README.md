# Optimisation de decks

Index des decks optimisés avec DeckSim (gauntlet contre l'ancien dossier `Gauntlet/`, aujourd'hui `../Decks/` sans les decks finaux ; 300 parties par adversaire, graine 42, sauf mention contraire dans les notes).

Le 28/11/2026, les decks finaux ont été déplacés dans `../Decks/<CODE>/` (index : `../Decks/README.md`), avec la ligne `# Source: final` qui les exclut du gauntlet. Les notes parlent encore de `BEST.txt` / `USER_FINAL.txt` : ce sont les fichiers ci-dessous.

| Projet | Deck final | Notes et rapports | Résultat (voir les notes) |
|---|---|---|---|
| Maelstrom 40 | `../Decks/YYR/Maelstrom_Gear_Rush_Best.txt` (ex `maelstrom40/BEST.txt`) | `maelstrom40/NOTES.md`, `BLOCKERS.md`, `SIDEBOARD.md`, `RECENT_META.md` | 83,4 % ± 0,6 % (46 decks) |
| Maelstrom 40 (liste finale du joueur) | `../Decks/YYR/Maelstrom_Gear_Final.txt` (ex `maelstrom40/USER_FINAL.txt`), sideboard `../Decks/YYR/Maelstrom_Gear_Final.sideboard` (ex `USER_SIDEBOARD.txt`) | `maelstrom40/USER_REPORT.md` | 78,1 % / 77,6 % (120 decks, blocages anticipés) |
| Maelstrom 40 (deck de référence de l'utilisateur, avec Gears) | `../Decks/YYR/Best_Gear_DumDum_Royce.txt` (ex `maelstrom40/USER_bestgear.txt`) | cité dans `../README.md` (mesure de l'IA) | 65,9 % / 64,6 % |
| Green | `../Decks/GGR/Green_Panam_Best.txt` (ex `green/BEST.txt`) | `green/NOTES.md` | 80,2 % ± 0,7 % |
| Netrunner | `../Decks/BBR/Netrunner_Best.txt` (ex `netrunner/BEST.txt`) | `netrunner/NOTES.md` | 68,9 % ± 0,8 % |

Ces fichiers sont embarqués dans Simulapp avec tout `Decks/` (groupes par code couleur, decks finaux marqués d'une étoile).

## Outils (`tools/`)

Lancés depuis n'importe où ; ils retrouvent `simulator/` par `../..` (le dossier `tools/` doit rester ici).

- `gauntlet.sh [deck.txt]` : liste les adversaires du gauntlet, soit tous les `Decks/<CODE>/*.txt` sauf ceux marqués `# Source: final` et sauf le deck testé.
- `eval.sh <deck.txt> <parties> <dossier de sortie>` : gauntlet complet (adversaires de `gauntlet.sh`, 118 decks ; avant le 28/11, `Gauntlet/*.txt` et `community/` seulement, sans `recent/`) avec `--card-stats`, affiche le WR global.
- `batch.sh <projet> <deck de base> <parties> "nom|ops" …` : crée des variantes avec `deck.py` (`-clé:N`, `+clé:N`, `L:ancienne=nouvelle`), les évalue et ajoute une ligne à `<projet>/results.tsv`. Écrit dans `<projet>/v/` et `<projet>/out/`.
- `improve.sh <deck.txt> [options DeckSim]` : bilan du deck (`--improve`) contre tout le gauntlet : forces et faiblesses par couleurs, cartes (écart mesuré sur les 10 premières cartes piochées, jouée / vendue / bloquée), Légendes (appels, capacités, Go Solo, impact sur la probabilité de victoire estimée par l'IA), combos significatifs. `--json f.json` écrit le bilan en JSON.
- `optimize.py <deck.txt> [--rounds N] [--pool N] [--field N] [--out f.txt]` : optimisation automatique avec l'IA actuelle. Bilan de la base, `--pool` pistes par tour (24 par défaut : échanges de 2 copies, échanges de paires de cartes que les joueurs construisent ensemble, copies en plus des cartes fortes, Légendes seules ou avec 1 ou 2 des cartes que les decks de cette Légende jouent plus que les autres), élimination successive sur 60 adversaires tirés au hasard (graines appariées), confirmation sur tout le gauntlet. Chaque liste évaluée est ajoutée à `history.jsonl` avec la version de l'IA et n'est jamais retentée avec la même IA. Fichiers de travail dans `optimize/` (non suivis). Nécessite `swift build -c release --product DeckSim`.
- `deck.py` : lecture, modification et vérification d'une decklist (RAM, copies, taille).
- `arch.py <rapport>` : WR par archétype de la gauntlet et par code couleur (`Decks/<CODE>/`). `pool.py` : liste de cartes candidates.

## Archive (`archive/`)

Sorties brutes déplacées le 22/11/2026 (rien n'a été supprimé) : variantes testées (`v/`), rapports (`out/`, `blk/out*`), tables `results*.tsv`, journaux `log*.txt`, essais de blocages (`blk/`), de sideboard (`sb/`) et du deck utilisateur (`user/`), plus les anciennes copies par projet de `batch.sh`, `eval.sh`, `deck.py` (dans l'archive, ces scripts ne fonctionnent plus tels quels car leur chemin relatif vers `simulator/` a changé ; utiliser `tools/`). Les liens des notes pointent vers `archive/<projet>/…`. Un nouveau `batch.sh` sur un projet recrée `v/`, `out/` et `results.tsv` dans le dossier du projet.

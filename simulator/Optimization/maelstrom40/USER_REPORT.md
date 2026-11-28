# Maelstrom Gear (liste du joueur) : optimisation avec l'IA à blocages simulés

Tous les tests ont été lancés avec `--ai search --block-lookahead on` pour les deux joueurs, contre 120 decks (`--gauntlet --card-stats`).

- Tri : 100 parties par adversaire, seed 42, environ ±0,7 point.
- Confirmation : 300 parties par adversaire, seeds 42 et 7, environ ±0,5 point.

## Résultats

| Deck | Légendes | 300 parties (s42 / s7) |
|---|---|---|
| Liste du joueur (`../v/USER_bestgear.txt`) | Dum Dum / Royce Psycho / Viktor Sit | 65,9 / 64,6 |
| Même liste avec River Ward | River / Royce Psycho / Viktor Sit | 68,4 / 67,5 |
| **Liste finale (`../../Decks/YYR/Maelstrom_Gear_Final.txt`, ex `USER_FINAL.txt`)** | **Kerry Axe / Johnny Rocking Renegade / Viktor Sit** | **78,1 / 77,6** |
| `../BEST.txt` (sans Blockers) | Kerry Axe / Johnny RR / Viktor Sit | 81,7 / 80,5 |

## River Ward ou Dum Dum

- **Sur la liste du joueur, River Ward bat Dum Dum** de 2,5 à 2,9 points, sur les deux seeds.
- Avec Johnny Rocking Renegade, River et Dum Dum font jeu égal.
- Sur la liste optimisée, Kerry Axe bat les deux.

## Paliers

| Palier | Changement | Win rate |
|---|---|---|
| CP0 | Liste du joueur | 65,9 / 64,6 (300 parties) |
| CP1 | Légendes → Kerry Axe / Johnny RR / Viktor Sit | 74,0 (100 parties) |
| CP2 | −2 Mandibular, +2 Kiroshi | 78,1 (100 parties) |
| CP3 | −2 Swordwise, +2 Chrome Fang | 77,8 / 76,2 (300 parties) |
| **CP4 = FINAL** | −2 Augmented Negotiators, +2 Meredith | **78,1 / 77,6 (300 parties)** |

## Blockers

La liste finale garde 3 Blockers : 3 Meredith Stout.

- Mandibular est la carte la plus faible de la liste du joueur : −4,7 points quand elle est piochée. La retirer rapporte environ 4 points.
- Negotiators est à peu près neutre.
- Meredith est neutre au global et apporte 3 points contre le bleu.
- Une version à 5 Blockers (3 Negotiators + 2 Meredith) ne coûte qu'environ 1 point par rapport à la finale.

## Win rate par type d'adversaire (liste finale)

- Bleu : 80,5 / 79,6
- Vert : 76,1 / 75,3
- Rouge : 79,0 / 77,8
- Jaune : 77,0 / 77,3

Pires matchups : Panam×3 (56 %), Sasha (58 %), Heeeere's Johnny (59 %), River's Closet (61 %), Chrome Dome (61 %), The Grand Finale (61 %), Green BEST (62 %), Netrunner bleu (63 %).

## Sideboard (`SIDEBOARD.txt`)

7 cartes : 2 Kerry Eurodyne (The Last Rockerboy), 2 Royce (Don't Call Me Simon), 1 Chrome Fang, 2 Over the Edge.

| Contre | Sortent | Entrent | Avant → après (s42 / s7) |
|---|---|---|---|
| Bleu contrôle / BBG / Netrunner | 3 Detonate, 2 All is Lost | 2 Kerry Last Rockerboy, 2 Royce Don't Call Me Simon, 1 Chrome Fang | 71,3 / 71,0 → **75,5 / 75,4** |
| Gros aggro vert/rouge (Panam, Chrome Armageddon) | 2 All is Lost | 2 Over the Edge | 67,9 / 67,0 → 69,3 / 68,2 |
| Le reste | aucun changement | — | — |

## Limites

- L'IA n'est pas un humain. Elle sous-estime sans doute la défausse des Negotiators et le jeu qui ralentit l'adversaire.
- La capacité {Quick} de River Ward est seulement jouée pendant la phase principale, donc River est probablement sous-évalué.
- Kerry Axe pioche sur le jet ignoré et encore sur le jet relancé, ce qui le surévalue peut-être.
- Seuls les chiffres à 300 parties sur deux seeds sont fiables : les meilleures versions à 100 parties baissent souvent à la confirmation.
- Le gauntlet donne le même poids aux 120 decks publics, alors que ta méta locale peut être différente.

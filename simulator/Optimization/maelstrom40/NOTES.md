# Maelstrom Gear Rush : notes d'optimisation

**Meilleur deck : `../../Decks/YYR/Maelstrom_Gear_Rush_Best.txt`, ex BEST.txt (= ../archive/maelstrom40/v/ze4.txt), 83,4 % ± 0,6 % (46 decks, 300 parties, seed 42) ; 82,3 % ± 0,5 % (600 parties, seed 7).** Ancien : l03 76,0 % sur 44 decks. Point de départ v00 : 63,9 %.

## Chemin suivi (100 parties par adversaire)
v00 63,9 → h02 68,2 (−Cyberpsychosis, −Mandibular, +Royce Don't Call Me Simon, +Viktor Vektor Pinch) → i01/b2 72,7 (Légende Dexter Off the Grid) → j03 74,7 (−3 Sketchy Ripper, +2 The Heist, −Screw, +Detonate, +Gorilla Arms) → k07 76,2 (−1 Industrial, +1 Adrenaline Converter) → l03 76,6 (−1 Royce Don, +1 Johnny Never Stop Fighting).

## Légendes (mesuré sur deck amélioré)
- Dexter Off the Grid reste la meilleure. Royce Psycho : −1 à −3 points (k02 73,6 ; l08 73,6). Adam Smasher Ender : −2,5 à −4 points (k01 72,2 ; l07 72,5).
- Dum Dum et River Ward sont indispensables (4 RAM Jaune pour Adrenaline Converter et Gorilla Arms).

## Ce qui n'a pas marché
- Secondhand Bombus à la place de The Heist : 69,4 (−5).
- Viktor Vektor Drop Your Illusions, Caliber, Gilded Matón, Afterparty, une 3e Heist, moins d'All is Lost, moins de Detonate : tous neutres à négatifs (74,7–76,5).
- Les lots m (6 variantes) n'ont rien amélioré : on stagne vers 76 %. L'objectif de 80 % n'est pas atteint.

## Matchups faibles (300 parties)
C17 Force Playing Sasha 40 %, C16 Chrome Armageddon 49 %, C06 Panam Panam Panam 54 %, C28 Never fade away 54 %, C01 Hanako Control 60 %, C33 RareTotem's RGB 64 %.

## Session n–r (2026-11-16/17)
- Bombus à la place de Sketchy Ripper (base i01 72,7 %, 3 Sketchy) : −3 → 67,1 ; −2 → 69,0 ; −1 → 70,2. Toujours pire. Bombus sur BEST : −Royce +Bombus 73,7 ; −2 Industrial +2 Bombus 70,1. Bombus est rejeté.
- o03 (−1 Viktor Pinch, +1 The Heist) : 77,5 à 100 parties, mais 76,3 ± 0,7 à 300 (+0,3, dans le bruit). BEST n'a pas changé.
- 41 cartes (+1 Heist) 76,5 : neutre. Kiroshi, Arasaka Radioport, Kerry, Chrome Fang, Over the Edge : neutres (75,5–77,5).
- Safety Override est la piste la plus intéressante sur la base o03 : −Industrial 77,6 (q02, confirmation à 300 lancée), −All is Lost 77,2, −2 Industrial 77,1, −Royce 77,1.
- q02 (o03 −Industrial +Safety Override) confirmé à 300 : 76,5 ± 0,7 (+0,5, dans le bruit). BEST n'a pas changé.

## Session s–z (2026-11-17) — gauntlet de 46 decks (avec Own_Green_Panam et Own_Netrunner_Blue)
Baseline re-mesurée : l03 = 74,4 % ± 0,7 (300 parties), 75,0 % à 100 parties.

### Checkpoints
| CP | Deck | WR (300) | Changement |
|---|---|---|---|
| CP1 | ../archive/maelstrom40/v/CP1_l03.txt (ancien BEST) | 74,4 ± 0,7 | plateau : s01–s14 (Valentino Guerrera, Minotaur, V Roamer, Offduty Malfini, T-Bug, Dexter One Last Chance, Ruthless Lowlife, Jackie Ride or Die, Japantown Jonin, Relic, Live with the Aftermath, Alt Mother of Daemons, −Satori +Heist/Safety) tous 72,3–75,1 vs 75,0 |
| CP2 | ../archive/maelstrom40/v/u02.txt | 77,2 ± 0,7 ; 76,3 ± 0,5 (600, seed 7) | Légende Dum Dum → Viktor Vektor Sit Down and Relax (recherche de Gear ≤ 2) : +2,8 |

### Autour de CP2 (100 parties, réf. 77,1)
- Gear bon marché à la place de Heist/Gorilla : x01 −Heist +Kiroshi 78,3 ; x02 −2 Heist +2 Kiroshi 77,8 ; x03 −Gorilla +Kiroshi 78,4 ; x07 −Heist +Radioport 78,5 ; y01–y06 combinaisons 77,4–78,4. Confirmations à 300 : x07 77,1, y01 77,4, x03 77,7 ; x03 à 600 seed 7 : 76,6 vs u02 76,3. Gain +0,3/+0,4 : bruit, BEST inchangé.
- Neutres/négatifs : Caliber 76,4, −Heist +Royce 77,6, Safety 77,3, Relic 76,7, −Pinch +Kiroshi 77,0, −Swordwise +Royce 76,3.
- Légendes : Yorinobu à la place de Dexter 73,1 ; River → Dum Dum 75,6 ; sur l03, River → Viktor Sit 75,1, Johnny Rocking Renegade 73,7, V Streetkid 73,5, Muamar 72,9.
- Branche Rouge/Vert (Panam Nomad Cavalry, −Adrenaline −Gorilla) : 67,1–70,9. Abandonnée.
| CP3 | ../archive/maelstrom40/v/z06.txt | 77,6 ± 0,7 ; 76,9 ± 0,5 (600 s7) | restructuration −3 Gorilla −2 Heist −2 Industrial +3 Safety +2 Kiroshi +2 Over the Edge ; +0,4/+0,6 sur 2 seeds (marginal). Local za1–za8 : 76,1–78,2 (réf 78,1), plateau |
| CP4 | ../archive/maelstrom40/v/zb3.txt | 79,2 ± 0,7 | Légende River Ward → Kerry Eurodyne Axe, Attitude, Audience : +1,6 |
| CP5 | ../archive/maelstrom40/v/zc9.txt | 80,7 ± 0,7 | Légende Dexter → Johnny Silverhand Rocking Renegade : +1,5 |
| CP6 | ../archive/maelstrom40/v/ze4.txt (BEST) | 83,4 ± 0,6 ; 82,3 ± 0,5 (600 s7) | −2 Over the Edge −1 Swordwise +3 Rockn' Rockerboy (synergie ROCKER avec Johnny RR) : +2,7 |

### Après CP6 (100 parties, réf. zf0 = 82,6)
- Local zf1–zf11 : Kerry Last Rockerboy (à la place de Satori/Detonate/Swordwise) 81,8–83,2, Heist 82,6, Gorilla 81,8, Over the Edge 82,0, Radioport 81,8, Maxtac 82,1, Afterparty 82,5, Royce 81,4, Minotaur 82,6. Plateau.
- Grosses restructurations : Viktor Sit → Dum Dum 81,5, → River 77,6, → Muamar 79,6, → Rogue 76,8 ; Kerry Axe → Dum Dum 81,5 ; paquet Kerry Last Rockerboy/Gorilla (zg6 80,3, zg7 77,3), sans Safety/Detonate (zg8 81,9). Rien ne bat ze4.
- Rouge/Vert (Panam) : 67–71 → hors du noyau.

### Par archétype, ze4 (300 parties seed 42 / 600 seed 7)
Bleu contrôle/netrunner 83,1 / 81,5 ; Vert 80,5 / 79,1 ; Rouge aggro 83,7 / 83,3 ; Jaune 84,9 / 84,0.
Pires : Netrunner BEST (n47) 61/54, C17 Force Playing Sasha 57/61, Green BEST (Panam) 69/65, C06 Panam Panam Panam 70/68, C16 Chrome Armageddon 71/68, C28 Never fade away 70/70, C01 Hanako Control 73/70.

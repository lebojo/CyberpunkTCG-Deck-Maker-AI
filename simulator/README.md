# DeckSim

Simulateur de parties Cyberpunk TCG en Swift (CLI). Il lit des decklists `.txt` (le format exporté par le site), joue des milliers de parties en parallèle (une tâche par cœur) et sort les win rates. L'app Simulapp (`../Simulapp/`) réutilise le même moteur et les mêmes options. Le contrat d'architecture est dans `ARCHITECTURE.md`, le guide pour coder une carte dans `Docs/CARD_AUTHORING.md`.

## Utilisation

```
swift build -c release

.build/release/DeckSim deckA.txt deckB.txt --games 20000
.build/release/DeckSim deck1.txt deck2.txt deck3.txt ... --games 20000
.build/release/DeckSim deckA.txt deckB.txt --trace --seed 7
.build/release/DeckSim --coverage
```

- 2 decks : duel détaillé (win rate, marge d'erreur à 95 %, premier/second joueur, durée, mulligans, types de fin de partie, attaques et blocages par partie pour chaque deck, dont les blocages « sacrifices » où le Blocker est moins fort que l'attaquant).
- 3 decks ou plus : matrice de tous les duels et classement.
- `--trace` : déroulé d'une seule partie, pour vérifier que l'IA joue correctement.
- `--tournaments N [--bo 3]` : N tournois à élimination directe (ordre de départ aléatoire à chaque tournoi), classés par titres gagnés.
- `--depth N` : nombre de tours que l'IA anticipe (défaut 3, de 1 à 6) pour ses coups, ses blocages et le choix de son dé de Gig. C'est le seul réglage de l'IA (voir « L'IA »). Les anciennes options (`--ai`, `--ai-b`, `--ai-swap`, `--ai-old`, `--bluff`, `--bluff-ab`, `--samples`, `--shortlist`, `--opponent-budget`, `--iterations`, `--worlds`, `--exploration`, `--block-lookahead`, `--block-samples`, `--block-depth`) sont refusées avec un message.
- `--md fichier.md` : écrit aussi le tableau des résultats au format Markdown (tournoi, matrice ou duel).
- `--seed` pour reproduire un résultat, `--workers N` pour limiter le parallélisme.
- `--gauntlet` : le 1er deck affronte chacun des autres, sans les duels des autres entre eux (rapport : win rate par adversaire et global avec marge d'erreur). Les sièges asymétriques y sont permis.
- `--card-stats` : en duel, matrice ou gauntlet, tableau par carte de chaque deck (du 1er seulement en gauntlet) : part des parties où elle est piochée, WR quand elle l'est ou non et écart, part jouée / vendue / bloquée en main et WR associés ; pour les Légendes, part appelée, tour moyen d'appel et WR. Aussi écrit dans `--md`. L'écart est une corrélation, pas une causalité (une carte piochée tôt dans les longues parties a un biais).
- `--coverage` : liste, par couleur et par type, les cartes qui ont une implémentation dédiée, celles couvertes par leurs seuls mots-clés ou dont le texte n'est que de l'ambiance, et celles qui restent à coder. Sans deck, n'affiche que cette liste.
- `--no-live` : désactive l'affichage en direct (voir plus bas).
- `--reference-b` : test A/B de l'IA. Le 1er deck (côté A) joue avec l'IA standard, le 2e deck en duel ou chaque adversaire en gauntlet (côté B) avec l'IA de référence (sans les améliorations listées dans « L'IA »), à la même profondeur et avec les mêmes budgets de recherche. `--tweaks-a L` / `--tweaks-b L` choisissent les améliorations de chaque côté (`none`, `standard` ou une liste séparée par des virgules : `fights`, `board`, `plan`, `learned`, `learnedB`, `leaf` ; `fights,board` = ancienne IA). Sans ces options, les deux sièges jouent exactement la même IA. Refusé en matrice (3 decks et plus sans `--gauntlet`) et en tournoi. Le rapport ajoute une ligne « IA : côté A …, côté B … » quand les deux côtés diffèrent. Le premier joueur alterne à chaque partie (index pair : côté A commence).

Un deck invalide (nombre de Légendes différent de 3, carte inconnue, main deck hors 40–50 cartes) est refusé : message d'erreur et code de sortie 1. Au lancement, les cartes des decks qui n'ont pas encore d'effet codé sont listées (elles sont jouées comme des cartes sans texte, mots-clés compris).

## Affichage en direct

Pendant une simulation (duel, matrice, tournois), le terminal affiche en direct, réécrit sur place deux fois par seconde : une barre de progression globale (pourcentage, temps écoulé, ETA, parties par seconde), puis un tableau par deck trié par la métrique de classement du mode (tournois gagnés en mode tournoi, win rate sinon). En mode matrice la progression compte les duels terminés et la ligne du duel en cours est affichée ; en mode duel, le win rate courant et sa marge d'erreur.

```
DeckSim : tournois en cours
[██████████████████░░░░░░░░░░░░░░░░░░░░]  46.5%  9300/20000 tournois
écoulé 5s  reste ~6s  17312.5 parties/s

    Deck                             Tournois     % Matchs Gagnés WR matchs WR parties
1.  Meta3 Goro Saburo Yorinobu GGR       3010 32.4%  16970  10738     63.3%      59.2%
2.  Maelstrom Gear Rush Meredith C       2285 24.6%  16100   9101     56.5%      54.6%
3.  Meta1 DumDum RiverWard Royce RYY     2051 22.1%  15700   8480     54.0%      52.9%
4.  Maelstrom Gear Rush 40               1670 18.0%  14850   7273     49.0%      49.5%
5.  Meta2 Alt Hanako Jackie BBG           284  3.1%  10390   1403     13.5%      22.9%
```

- La largeur suit le terminal (ioctl, sinon variable `COLUMNS`, sinon 80) ; sur un terminal étroit, les colonnes les moins importantes disparaissent et les noms sont tronqués.
- Le curseur est caché pendant l'affichage et rétabli à la fin, y compris après Ctrl-C (code de sortie 130). Les gestionnaires de signaux précédents sont rétablis à la fin de l'affichage.
- Le tableau est effacé avant le rapport final, qui est identique à celui de `--no-live` (texte et `--md`).
- L'affichage en direct (séquences ANSI et lignes d'état) est écrit sur la sortie d'erreur ; la sortie standard ne contient que le rapport. `DeckSim ... > rapport.txt` ou `| tee` gardent donc un rapport propre tout en affichant la progression dans le terminal.
- Si la sortie d'erreur n'est pas un terminal (`2> fichier`, `nohup`), aucune séquence d'échappement n'est écrite : une seule ligne d'état toutes les 30 secondes (`[46.5%] écoulé 5s, reste ~6s, 17312.5 parties/s, en tête : ...`).
- Chaque image est tronquée à la largeur relue à chaque rafraîchissement ; si le terminal rétrécit et replie l'image précédente, le redessin remonte du nombre de lignes repliées. L'affichage tourne sur un thread dédié (priorité interactive), il n'attend donc pas les workers.
- En mode matrice, « Duels » et « Gagnés » comptent les duels terminés et ceux où le deck est au-dessus de 50 % (un duel à exactement 50 % compte une demi-victoire pour chacun). La progression avance avec les parties du duel en cours.
- Surcoût mesuré : indétectable (moins de 1 % du temps CPU, mises à jour par match ou par lot de 16 parties).

## Base de cartes

La base est embarquée : `Sources/SimCore/Resources/cards.json` (schéma 1, trié par `canonicalName`), lue via `Bundle.module`. Le simulateur n'accède jamais au réseau. Le binaire doit rester à côté de son bundle de ressources (`.build/release/DeckSim_SimCore.bundle`).

Pour rafraîchir la base depuis NetDeck :

```
swift run -c release FetchCards             # réécrit Sources/SimCore/Resources/cards.json
swift run -c release FetchCards --dry-run   # affiche seulement les cartes ajoutées (+), modifiées (~) ou disparues (-)
```

`FetchCards` refuse d'écrire si le nombre de cartes diminue. Il produit exactement le même fichier tant que NetDeck ne change rien.

## Structure

```
Sources/SimCore/            bibliothèque (tout le métier)
  Resources/cards.json      base embarquée
  Cards/Model/              CardData, CardKind/CardColor, CardTag, Keyword, RulesText, GameCard, AIHints
  Cards/Database/           CardDatabase (JSON), CardCatalog (cartes du jeu par id), CardRegistry (clé -> implémentation), DeckList
  Cards/Definitions/<Couleur>/  un fichier par carte codée ; Generic/ : VanillaCard, KeywordCard
  Engine/State/             Game, Player, FieldUnit, Gig, TurnFlags, effets en attente, Rng, TraceLog
  Engine/Rules/             tour, mana, zones, jeu des cartes, capacités, puissance, combat, Gigs
  Engine/Effects/           GameEvent, EventDispatcher, EffectContext/EffectQuery, GameReading, GameActions, CardModifiers, ActivatedAbility
  AI/Heuristics/            heuristique rapide (Strategy) utilisée dans les simulations de la recherche, valeurs, mulligan, ciblage, blocage, réponses rapides, Gigs
  AI/Search/                recherche par déterminisation, blocages anticipés (BlockLookahead.swift), choix du dé de Gig
  AI/Policy/                réglage de l'IA (SearchConfig, Policy : seule la profondeur est publique), bluff et garde des Blockers
  Simulation/               duels et tournois parallèles
  Reporting/                rapports texte et Markdown, couverture
  Interactive/              siège piloté par un humain (utilisé par Simulapp)
Sources/SimRunner/          options (SimulationOptions), parsing (OptionParser) et exécution (SimulationRunner), partagés par le CLI et Simulapp
Sources/SimTerminal/        affichage en direct dans le terminal (LiveDisplay, CLI seulement)
Sources/DeckSim/            exécutable CLI (main.swift)
Sources/FetchCards/         exécutable NetDeck -> cards.json
Tests/SimCoreTests/         tests XCTest (swift test)
Regression/                 decks et résultat de référence
Decks/<CODE>/               tous les decks rangés par code couleur des Légendes (YYR, BBG…), index Decks/README.md ;
                            gauntlet = tous sauf « # Source: final » (Optimization/tools/gauntlet.sh)
Optimization/               notes d'optimisation (les decks finaux sont dans Decks/) ; tools/ ; archive/ (sorties brutes, voir Optimization/README.md)
Docs/CARD_AUTHORING.md      guide pour coder une carte
```

Chaque carte est un `struct` conforme à `GameCard` : ses données viennent de `cards.json`, son comportement de `action` (événements du jeu), `modifiers` (effets continus), `abilities` (capacités activées) et `playValue`/`keepValue` (ce que l'IA en pense). Le moteur ne connaît aucune carte par son nom.

## Ajouter une carte en 3 étapes

1. Lire son texte et sa `key` dans `cards.json`.
2. Créer `Sources/SimCore/Cards/Definitions/<Couleur>/<NomDeLaCarte>.swift` avec un `struct` conforme à `GameCard` (voir les exemples de `Docs/CARD_AUTHORING.md`).
3. L'enregistrer dans `Sources/SimCore/Cards/Database/CardRegistry.swift` (`entry("sa-key", NomDeLaCarte.self)`), puis `swift build -c release`, `swift test` et `.build/release/DeckSim --coverage`.

## Tests et non-régression

- `swift test` : chargement de la base, parsing de deck, règles (vol par tranche de 10, Blocker, Lag, mulligan, victoire à 7 Gigs, vente, Appel), et un test par type de capacité (Play, Attack, Defeated, Spent, Quick, fin de tour, continu, coût, différé, remplacement, choix de mode) ; `LookaheadTests.swift` couvre les blocages anticipés (garder son Blocker pour le gros attaquant, sacrifice qui évite la défaite, déterminisme) et l'attaque gagnante en Overtime.
- Référence figée : depuis `Regression/decks/`, `../../.build/release/DeckSim Meta1_*.txt Meta2_*.txt Meta3_*.txt Maelstrom_Gear_Rush_40.txt Maelstrom_Gear_Rush_Meredith_C.txt --seed 42 --games 2000` doit redonner `Regression/baseline-seed42.txt` (hors durée), à l'identique. Elle remplace le 04/12/2026 l'ancienne référence gloutonne (`--ai greedy --ai-old all`), supprimée avec ces modes.
- Les résultats sont reproductibles pour une `--seed` donnée : chaque partie a sa propre graine (le résultat ne dépend pas de `--workers`), et la recherche comme les blocages anticipés ne tirent leur hasard que du générateur de la partie (aucun budget en temps).

## Ce qui est modélisé

Règles : pioche, mulligan (décidé par l'IA : elle garde sa main sauf si son score est nettement sous celui d'une main tirée au hasard dans son deck), Légendes face cachée et Appel de Légende, vente de cartes (Eddies), dés de Gigs (d4 à d20), Lag, attaque, Blockers, combat, vol (1 Gig par tranche de 10 de puissance), Gears équipés aux Units et aux Légendes, Go Solo, Overtime, pioche vide, limite de 60 tours (partie nulle, comptée « limite de tours » dans les fins de partie). Les cartes révélées de la main ne sont plus connues de l'adversaire dès qu'un exemplaire quitte la main.

Règles vérifiées contre le Gameplay Guide officiel (cyberpunktcg.com/gameplay-guide), corrections du 23/11/2026 :

- **Choix du dé de Gig** : le joueur actif choisit n'importe quel dé de son Fixer, le d20 toujours en dernier. L'IA évalue chaque dé possible (mondes déterminisés, tour glouton puis `--depth` tours projetés, adversaire glouton) ; l'heuristique rapide, utilisée dans ses simulations, garde un choix simple (le plus gros dé, ou le plus petit pour un deck qui cherche les min Gigs). Dans Simulapp, le joueur choisit son dé.
- **Légendes face cachée** : un joueur ne connaît pas ses propres Légendes cachées (sauf la dernière restante, ou celles qu'un effet lui a fait regarder : T-Bug regarde toutes les Légendes, Arasaka Emergency Radioport en regarde une seule, au lieu de fouiller toutes les Légendes comme avant). « Call a Legend » appelle une Légende cachée au hasard, ou une Légende connue au choix. Les simulations de l'IA gardent à leur place les Légendes qu'elle connaît.
- **Vol de Gigs** : 1 Gig de 1 à 9 de puissance, 2 à partir de 10, 3 à partir de 20, etc. (inchangé, conforme). La trace affiche maintenant la puissance d'attaque (`attacks with X (power N)`).
- **Go Solo** : seulement depuis une Légende face visible (le moteur l'autorisait aussi face cachée ; sans effet mesurable sur les decks de régression).
- **Go Solo** : la Légende peut se dépenser elle-même pour payer 1 €$ de son propre coût ; elle arrive quand même prête et peut attaquer ce tour (avant, son propre €$ était exclu du paiement).
- **Siège humain** (`Interactive/HumanReactions.swift`) : le joueur choisit les Gigs qu'il vole, réagit à une attaque (Quick, Appel d'une Légende une fois par tour même pendant le tour adverse, blocage) et peut jouer des Quick pendant un combat.
- **Cibles d'attaque** : seuls les Units épuisés peuvent être attaqués ; un Unit qui arrive a le Lag mais n'est pas épuisé (inchangé, conforme).
- **Appel en réaction (IA)** : quand un Unit adverse attaque, l'IA appelle une Légende cachée si elle ne l'a pas fait pendant ce tour et qu'il lui reste 1 €$ (le guide l'autorise « as a reaction when a rival Unit attacks », une fois par tour, tour adverse compris). Corrigé le 04/12/2026 après une partie sur cyberpunk-tcg-sim.online : avant, l'IA n'appelait que pendant son propre tour.
- **Choix des Gigs volés (IA)** : l'IA ne choisit plus un Gig protégé (Chrome Fang : valeur supérieure à la puissance de l'attaquant) s'il en reste un volable ; avant, elle prenait souvent le plus gros Gig et le vol échouait, ce qui surévaluait Chrome Fang.
- Pas encore modélisé : l'effet « regarder une Légende » de Kiroshi Optics ; Zetatech Faceplate n'ajuste que les Gigs alliés (la carte permet aussi un Gig adverse). 

Effets : les 74 cartes déjà codées avant le refactor (dont toutes celles des decks de référence) sont migrées : 72 implémentations dédiées et 2 cartes à mots-clés seuls (`KeywordCard`), plus 2 autres cartes à mots-clés seuls. `--coverage` donne la liste à jour des cartes restantes.

Divergences connues, conservées volontairement pour que la non-régression reste exacte (à corriger plus tard, chaque correction pouvant changer les résultats des decks concernés) :

- The Heist et River Ward perdent une carte quand deux exemplaires identiques sont regardés en même temps ; V — Streetkid retire de la défausse tous les exemplaires du Program qu'il récupère, et ne le cherche que parmi les 3 cartes meulées.
- L'échange de Gigs de Hanako ne déclenche pas Meredith Stout, et une seule Meredith récupère une carte même s'il y en a plusieurs.
- Take Control ne fait pas piocher contre un AI/Drone/Vehicle ; Cyberpsychosis fait toujours vaincre le Unit en fin de tour ; Detonate n'est joué qu'en phase principale.
- Nouvelles différences (sans effet sur les decks de référence) : l'aura de Saul Bright se cumule s'il y en a plusieurs, ses Units sont réveillés après les défaites programmées de fin de tour, et un Unit ramené par The Relic déclenche les effets « quand vous jouez un Unit » (Jackie Welles).

## L'IA

**IA par défaut depuis le 10/12/2026 : réseau appris + plan du tour** (`standard` = `fights,learned,leaf,plan`). La position est notée par un petit réseau de neurones (`Sources/SimCore/Resources/value_net.json`, 917 → 128 → 64 → 1, probabilité de victoire) au lieu de la formule manuelle, sans tours simulés après le coup (`leaf`). Pour chaque coup possible, l'IA essaie aussi toutes les suites de 1 et 2 actions de plus dans le même tour (`plan`), puis « finir le tour » ou le reste du tour en glouton, et garde la meilleure note. `--depth` n'a donc plus d'effet. Mesures (paires de decks au hasard, deux attributions de sièges) : 77 % contre l'ancienne IA (`fights,board`), environ 5 fois plus lente. Le réseau (génération 2) a été entraîné sur des parties de l'IA précédente puis affiné sur 150 000 parties jouées par cette IA ; une génération de plus ne gagnait plus rien (51 %, non significatif). Outils : `ValueData record` (positions), `ValueData arena` (A/B), `Tools/ML/train_value.py` (`--init` pour affiner un réseau existant). `DECKSIM_VALUE_NET` remplace le réseau embarqué, `DECKSIM_VALUE_NET_B` donne un second réseau au réglage `learnedB` pour comparer deux réseaux.

La suite décrit l'ancienne IA, toujours disponible avec `--tweaks-a fights,board --tweaks-b fights,board`.

Il n'y a qu'une IA (depuis le 04/12/2026 : les modes glouton, MCTS, versus et « ancienne IA » sont supprimés). Son seul réglage est `--depth N`, le nombre de tours qu'elle anticipe (3 par défaut) ; les autres paramètres sont fixes (3 mains adverses tirées par décision, 4 coups approfondis, 4 mondes par blocage, adversaire simulé à budget 1). L'heuristique rapide reste utilisée à l'intérieur : elle joue la fin des tours simulés et les tours projetés.

À chaque décision l'IA liste tous ses coups (vendre, appeler, jouer chaque carte avec chaque cible d'équipement, Go Solo, chaque attaque sur chaque cible, capacités activées des cartes), puis :

1. tire plusieurs mains adverses plausibles (le deck adverse est connu, les cartes révélées par des recherches ou la défausse sont conservées dans la main tirée, les Légendes face cachée sont mélangées) ;
2. joue chaque coup puis le reste du tour, et note le plateau (Gigs, menace des Units, main, Eddies, Légendes) ;
3. approfondit les meilleurs coups sur `--depth` tours (3 par défaut : réponse adverse, son prochain tour, puis la réponse suivante), avec un poids décroissant ;
4. joue le coup au meilleur score moyen et recommence jusqu'à ce que « finir le tour » soit le meilleur.

Les deux sièges utilisent la même politique (même profondeur, mêmes budgets, mêmes améliorations), sauf demande explicite d'un test A/B (`--reference-b`, `--tweaks-a`, `--tweaks-b`). Dans l'approfondissement, le premier tour adverse simulé est joué par cette même politique à budget réduit (1 main tirée, pas d'approfondissement, choix entre plans de tour complets : finir, tour glouton, garder ses Blockers, bluffer), puis glouton au-delà. Coût mesuré (500 parties, 10 cœurs) : Meta1/Meta2 2,6 s → 6,0 s, Meta3/Maelstrom 40 5,0 s → 8,4 s (≈ 1,7 à 2,3×).

**Quick possibles.** Sans jamais lire la main cachée, l'IA estime la probabilité que l'adversaire ait un Quick payable : loi hypergéométrique sur les cartes non vues (main non révélée + pioche, le deck étant connu), en ne comptant que les Quick dont le coût tient dans le mana ouvert. Une attaque marginale (écart de puissance ≤ 3 face à la cible ou à un Blocker prêt) est pénalisée en proportion.

**Bluff.** Coup « bluffer », toujours proposé à la recherche quand le deck contient un Quick : développer en gardant ouvert le coût du Quick le moins cher de son deck, sans attaquer, pour représenter un Quick ou un Blocker. Il est évalué comme les autres coups ; l'adversaire est dissuadé (à tort ou à raison) par l'estimation ci-dessus, d'autant qu'il connaît le deck d'en face. Avant le 04/12/2026 il était désactivé par défaut (`--bluff off`) : un test A/B (miroirs, 1000 parties, graine 21) donnait 50,3 % ±1,4 %, gain non établi mais sans perte mesurable.

**Défense.** « Garder ses Blockers à la maison » est un coup candidat (tour glouton où les Blockers n'attaquent pas). La valeur défensive d'un Blocker prêt se calcule face aux attaquants adverses du tour suivant (Units en jeu qui pourront attaquer, plus le meilleur Unit avec Adrenaline ou qui attaque en arrivant, pondéré par sa probabilité d'être en main) et à la valeur des Gigs sauvés ; elle entre, avec un petit poids, dans l'évaluation et dans le coût d'une attaque du Blocker. Scénarios testés (`Tests/SimCoreTests/AITests.swift`) : l'IA garde un Blocker plutôt que de tuer un Unit sans risque quand l'adversaire menace ses Gigs, et attaque quand rien ne menace.

Pendant un combat, les deux joueurs peuvent utiliser leurs capacités `.fight` à tour de rôle (Floor It, Synapse Burnout, Dum Dum, Safety Override) tant que cela change l'issue.

**Blocages anticipés** (toujours actifs). Quand un Unit adverse attaque et que l'IA a des Blockers prêts, elle ne se contente pas de l'heuristique de blocage : elle compare « ne pas bloquer » et « bloquer avec chaque Blocker » (sacrifices compris ; deux Blockers identiques ne sont évalués qu'une fois). Pour chaque option, sur les mêmes 4 mondes déterminisés (main adverse retirée au hasard comme pour la recherche), elle résout l'attaque avec ce blocage, laisse l'attaquant finir son tour avec l'heuristique, joue `--depth` tours de plus (poids décroissant 0,7) et note le plateau de son point de vue. L'heuristique sert d'arbitre en cas d'égalité et reste utilisée par l'adversaire simulé. Exemple testé : face à deux attaquants (un qui vole 1 Gig puis un qui en vole 2), l'heuristique sacrifie son Blocker sur le premier, la simulation le garde pour le second.

**Améliorations du 06/12/2026 (actives par défaut, des deux côtés).** Deux réglages, mesurés en A/B (IA améliorée côté A contre IA de référence côté B, même profondeur 5 et mêmes budgets, premier joueur alterné, graines fixes) avec les decks Maelstrom Gear B0, B1 et B2 contre les 17 decks observés en ligne, contre 40 decks à Blockers et en miroir :

- `fights` : l'approfondissement examine toujours la meilleure attaque sur un Unit adverse, même si elle n'est pas parmi les 4 meilleurs coups du premier tri. Ce tri note le plateau juste après le tour : il place toujours le vol de Gigs immédiat devant le fait de tuer un attaquant adverse épuisé, qui n'était donc presque jamais approfondi. Coût : au plus un coup de plus approfondi par décision (temps CPU mesuré +0 à +4 %).
- `board` : dans l'évaluation d'une position, la menace des Units en jeu (les siens moins ceux de l'adversaire) compte 3 fois plus. L'IA sacrifie moins volontiers un Unit pour un Gig et accorde plus de prix à réduire le plateau adverse, qui lui volera des Gigs aux tours suivants. Poids testés : 0,35 nettement moins bon (-4 points), 1,5 et 2 neutres, 3 et 4,5 meilleurs.

Tuer davantage par une règle fixe (valeur d'un kill = Gigs que l'Unit volerait au tour suivant) et pénaliser davantage l'exposition d'un attaquant épuisé ont été mesurés moins bons et abandonnés.

`--reference-b` (ou `--tweaks-b none`) fait jouer l'ancienne IA au côté B pour refaire ces mesures. Correction associée : dans les mondes simulés, la recherche donnait par erreur au siège 1 la configuration de l'adversaire (paire de politiques construite dans l'ordre « moi, adversaire » au lieu de l'ordre des sièges) ; sans effet quand les deux sièges ont la même IA (résultats à graine fixe identiques), mais faussant tout test A/B. Chaque IA simule désormais l'adversaire avec sa propre configuration.

**Pourquoi cette IA.** Mesure faite avant la simplification (IA testée contre l'ancienne recherche sans blocages anticipés, chaque duel joué dans les deux attributions de decks, 12 duels, 12 000 parties) : recherche + blocages anticipés 53,3 % ±0,9 % ; MCTS (40 itérations, blocages anticipés compris) 53,9 % ±0,9 % pour 2,3 fois le coût ; MCTS sans blocages anticipés 50,4 % ±1,3 %. Le gain venait des blocages anticipés ; le MCTS a été retiré.

**Performance.** Profil (`sample` sur `swift build -c release`) : le temps partait surtout en allocations temporaires (dictionnaires de `gigScore`, tableaux de `quickThreat`/`rushThreats`/`DefenseValue`) et en copies (`CardData` copié à chaque accès à une carte, `Game` copié dans chaque `EffectQuery`). Corrections, sans changer aucun résultat : score des Gigs sans allocation et incrémental (`GigSummary`, `GigTally`), menaces de Quick et de rush calculées sans tableaux intermédiaires, `DefenseValue` sur tampons de pile, `CardData` stocké dans une classe (une seule retenue par copie), politiques des sièges stockées hors de `Game` (`PolicyStore` : `Game` passe de 337 à environ 120 octets), boucles de `bestAttack`, `abilityHolders`, `incomingAttackers` et `bestMainAction` (doublons de la main évalués une fois) allégées. Mesure (temps CPU, 200 parties, graine 11, decks de `Regression/decks/`) : Meta1 contre Maelstrom 40 de 7,6 à 11,5 parties par seconde CPU (×1,5), Meta3 contre Meta2 de 8,1 à 16,5 (×2,05), ×1,7 au total. Recherche + blocages anticipés : 10,1 et 15,9.

## Pont vers cyberpunk-tcg-sim.online

`SiteBridge` fait jouer notre IA sur le site, une décision à la fois. La page lit l'état de la partie (messages WebSocket Colyseus en msgpack, voir `Sources/SimCore/Bridge/`) et l'envoie ; le programme répond par une action à renvoyer telle quelle au serveur (`["action", {type, payload}]`).

```sh
swift build -c release --product SiteBridge
echo '{"state": <état du site>, "deck": "Decks/YYR/Maelstrom_Gear_Final.txt", "depth": 3, "memo": null}' | .build/release/SiteBridge
# {"action":{"type":"call_legend","payload":{...,"paymentCardIds":[...]}},"reason":"J'appelle une Légende. (...)","memo":null}
```

- Entrée : `state` (champs `game`, `players`, `controls`, `self` du snapshot), `deck` (notre liste), `opponentDeck` (facultatif), `decksDirectory` (facultatif, sinon le dossier `Decks/` trouvé au-dessus de `deck`), `depth`, `seed`, `memo` (renvoyé par l'appel précédent).
- Sortie : `action` (toujours copiée d'une action légale listée par le site, `null` s'il n'y a rien à faire), `reason` (explication en français), `memo` (à renvoyer au prochain appel ; sert à garder la cible d'une attaque entre `declare_attack` et `choose_attack_target`).
- Reconstruction : notre main, nos Units et leurs Gears, nos Légendes (les faces cachées prennent les Légendes de notre liste), Gigs, dés restants, Eddies, défausse ; côté adverse le terrain, les Légendes révélées et la défausse, la main et la pioche étant tirées du deck adverse supposé (deck fourni, sinon le deck de `Decks/` qui contient le plus de cartes adverses vues, sinon une liste générique de ses couleurs, ou notre propre deck tant qu'aucune carte adverse n'est vue). Un écart de puissance avec le site (bonus temporaires) est reporté comme bonus du tour.
- Décisions couvertes : ordre du tour (toujours premier), garder la main, choix du dé de Gig, un pas de la phase principale par appel (la recherche choisit, un plan composé comme « bluffer » ou « garder ses Blockers » donne son premier coup concret), cible d'attaque, Gig à voler, réaction à une attaque (Appel d'une Légende si possible, sinon passer), cibles après un effet (la menace adverse la plus forte).
- Paiement : `play_card` et `call_legend` reçoivent `paymentCardIds` (Eddies prêts d'abord, puis Légendes face visible, puis face cachée en dernier pour garder l'Appel et le bluff).
- Vocabulaire : table `SiteVerb` (`Sources/SimCore/Bridge/SiteVocabulary.swift`), une ligne par type d'action ; un type inconnu est rapproché par mot-clé (`solo`, `block`, `quick`, `mulligan`).
- À confirmer sur le site (TODO) : nom exact des actions de mulligan, Go Solo, capacités activées, blocage et Quick en réaction ; la cible d'une attaque adverse (Gigs ou Unit) n'est pas encore lue, le blocage la suppose sur les Gigs.

## Limites

Le simulateur reste une approximation : l'adversaire simulé n'a qu'un petit budget, le bluff et la valeur défensive d'un Blocker prêt restent heuristiques (seul le blocage lui-même est simulé), les simulations notent le plateau avec la même évaluation heuristique, et un effet de carte mal codé fausse tous les résultats du deck. Les résultats servent à comparer des decks entre eux, pas à prédire un tournoi réel.

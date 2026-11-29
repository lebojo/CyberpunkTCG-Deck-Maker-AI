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
- `--ai search|greedy|mcts` : politique des deux sièges, recherche (défaut), heuristique rapide, ou recherche Monte-Carlo sur des séquences de coups avec blocages anticipés (voir « L'IA »). `--ai versus` (outil de dev) : 1er deck en recherche, 2e en heuristique.
- `--iterations N --worlds N --exploration X` : réglages du MCTS (40 itérations par décision, 4 mondes déterminisés, constante UCB 0,7). `--shortlist` règle aussi le nombre de coups gardés à la racine du MCTS.
- `--block-lookahead on|off` : blocages décidés par simulation (défaut `on` avec `--ai mcts`, `off` sinon) ; `--block-samples N --block-depth N` : mondes tirés par blocage et tours projetés après le tour en cours (4 et 3).
- Comparer deux IA : `--ai-b search|mcts|greedy` donne au 2e siège cette IA avec ses réglages par défaut (sans `--block-lookahead`, qui ne règle que le 1er siège) ; `--ai-swap` (duel seulement) joue en plus le duel decks échangés (graine dérivée) en gardant les IA par siège, et donne le win rate de l'IA du 1er siège avec chaque deck et au total, plus ses attaques et blocages par partie. Exemple : `DeckSim A.txt B.txt --ai mcts --ai-b search --ai-swap --games 500`. `--ai-b` ne se combine pas avec `--ai versus`, `--ai-old` ni `--bluff-ab` ; il est refusé en matrice comme les autres sièges asymétriques.
- `--opponent-budget N` : budget de l'adversaire simulé dans la recherche (défaut 1, 0 = adversaire glouton comme avant).
- `--bluff on|off` : bluff de l'IA (défaut `off`, voir « L'IA »).
- Outils de dev : `--ai-old b|all` fait jouer l'ancienne IA (sans bluff, défense ni adversaire simulé) au 2e deck ou aux deux ; `--bluff-ab` active le bluff pour le 1er deck seulement.
- Combinaisons : `--bluff-ab` ne se combine pas avec `--bluff` ; `--bluff on` et `--bluff-ab` sont refusés avec `--ai-old all` (bluff désactivé) et avec `--ai greedy` (le bluff n'existe qu'en recherche). Les sièges asymétriques (`--ai versus`, `--ai-old b`, `--bluff-ab`) sont refusés en matrice (le score serait reflété comme symétrique) ; en tournoi, le 1er deck joue avec l'IA du 1er siège et tous les autres avec celle du 2e.
- `--samples N --depth N --shortlist N` : réglages de la recherche (3 mains adverses tirées par décision, 3 tours projetés, 4 coups approfondis).
- `--md fichier.md` : écrit aussi le tableau des résultats au format Markdown (tournoi, matrice ou duel).
- `--seed` pour reproduire un résultat, `--workers N` pour limiter le parallélisme.
- `--gauntlet` : le 1er deck affronte chacun des autres, sans les duels des autres entre eux (rapport : win rate par adversaire et global avec marge d'erreur). Les sièges asymétriques y sont permis.
- `--card-stats` : en duel, matrice ou gauntlet, tableau par carte de chaque deck (du 1er seulement en gauntlet) : part des parties où elle est piochée, WR quand elle l'est ou non et écart, part jouée / vendue / bloquée en main et WR associés ; pour les Légendes, part appelée, tour moyen d'appel et WR. Aussi écrit dans `--md`. L'écart est une corrélation, pas une causalité (une carte piochée tôt dans les longues parties a un biais).
- `--coverage` : liste, par couleur et par type, les cartes qui ont une implémentation dédiée, celles couvertes par leurs seuls mots-clés ou dont le texte n'est que de l'ambiance, et celles qui restent à coder. Sans deck, n'affiche que cette liste.
- `--no-live` : désactive l'affichage en direct (voir plus bas).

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
  AI/Heuristics/            IA gloutonne (Strategy), valeurs, mulligan, ciblage, blocage, réponses rapides, Gigs
  AI/Search/                recherche par déterminisation, MCTS (MCTS.swift), blocages anticipés (BlockLookahead.swift)
  AI/Policy/                réglages de la politique (SearchConfig, Policy), bluff et garde des Blockers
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

- `swift test` : chargement de la base, parsing de deck, règles (vol par tranche de 10, Blocker, Lag, mulligan, victoire à 7 Gigs, vente, Appel), et un test par type de capacité (Play, Attack, Defeated, Spent, Quick, fin de tour, continu, coût, différé, remplacement, choix de mode) ; `LookaheadTests.swift` couvre les blocages anticipés (garder son Blocker pour le gros attaquant, sacrifice qui évite la défaite, déterminisme), le MCTS (attaque gagnante en Overtime, choix et partie entière reproductibles à graine fixe, valeur des nœuds, réutilisation de l'arbre) et le rapport `--ai-swap`.
- Référence figée (IA gloutonne) : depuis `Regression/decks/`, `../../.build/release/DeckSim Meta1_*.txt Meta2_*.txt Meta3_*.txt Maelstrom_Gear_Rush_40.txt Maelstrom_Gear_Rush_Meredith_C.txt --ai greedy --ai-old all --seed 42 --games 2000` doit redonner `Regression/baseline-greedy-seed42.txt` (hors durée), à l'identique. Le fichier a été régénéré le 22/11/2026 (l'ancien datait d'avant les corrections de cartes et d'IA récentes) ; il est identique avant et après la séparation CLI / SimRunner / siège humain. Sans `--ai-old all`, l'heuristique gloutonne tient compte de la défense et des Quick possibles, et les chiffres changent.
- En mode recherche, les résultats sont reproductibles avec `--workers 1 --seed N` (l'ordre des coups « vendre » ne dépend plus de l'ordre d'itération d'un ensemble). Chaque partie a sa propre graine : le résultat ne dépend pas non plus de `--workers`. Le MCTS et les blocages anticipés ne tirent leur hasard que du générateur de la partie (aucun budget en temps), ils sont donc aussi reproductibles pour une `--seed` donnée.
- Les optimisations de performance ne changent aucun résultat : la commande de référence gloutonne ci-dessus, et les duels en recherche (`--ai search`, `--ai-old b`, `--ai-old all`) à graine fixe, redonnent exactement les mêmes chiffres qu'avant (`Tests/SimCoreTests/LookaheadTests.swift` vérifie aussi le calcul incrémental des Gigs).

## Ce qui est modélisé

Règles : pioche, mulligan (décidé par l'IA : elle garde sa main sauf si son score est nettement sous celui d'une main tirée au hasard dans son deck), Légendes face cachée et Appel de Légende, vente de cartes (Eddies), dés de Gigs (d4 à d20), Lag, attaque, Blockers, combat, vol (1 Gig par tranche de 10 de puissance), Gears équipés aux Units et aux Légendes, Go Solo, Overtime, pioche vide, limite de 60 tours (partie nulle, comptée « limite de tours » dans les fins de partie). Les cartes révélées de la main ne sont plus connues de l'adversaire dès qu'un exemplaire quitte la main.

Règles vérifiées contre le Gameplay Guide officiel (cyberpunktcg.com/gameplay-guide), corrections du 23/11/2026 :

- **Choix du dé de Gig** : le joueur actif choisit n'importe quel dé de son Fixer, le d20 toujours en dernier. L'IA en recherche (et MCTS) évalue chaque dé possible (mondes déterminisés, tour glouton puis 2 tours projetés, adversaire glouton) ; l'IA gloutonne et l'ancienne IA gardent leur choix simple (le plus gros dé, ou le plus petit pour un deck qui cherche les min Gigs), donc la référence gloutonne ne change pas. Dans Simulapp, le joueur choisit son dé.
- **Légendes face cachée** : un joueur ne connaît pas ses propres Légendes cachées (sauf la dernière restante, ou celles qu'un effet lui a fait regarder : T-Bug regarde toutes les Légendes, Arasaka Emergency Radioport en regarde une seule, au lieu de fouiller toutes les Légendes comme avant). « Call a Legend » appelle une Légende cachée au hasard, ou une Légende connue au choix. Les simulations de l'IA gardent à leur place les Légendes qu'elle connaît.
- **Vol de Gigs** : 1 Gig de 1 à 9 de puissance, 2 à partir de 10, 3 à partir de 20, etc. (inchangé, conforme). La trace affiche maintenant la puissance d'attaque (`attacks with X (power N)`).
- **Go Solo** : seulement depuis une Légende face visible (le moteur l'autorisait aussi face cachée ; sans effet mesurable sur les decks de régression).
- **Go Solo** : la Légende peut se dépenser elle-même pour payer 1 €$ de son propre coût ; elle arrive quand même prête et peut attaquer ce tour (avant, son propre €$ était exclu du paiement).
- **Siège humain** (`Interactive/HumanReactions.swift`) : le joueur choisit les Gigs qu'il vole, réagit à une attaque (Quick, Appel d'une Légende une fois par tour même pendant le tour adverse, blocage) et peut jouer des Quick pendant un combat. L'IA garde son comportement (elle n'appelle pas encore de Légende en réaction) : la référence gloutonne est identique.
- **Cibles d'attaque** : seuls les Units épuisés peuvent être attaqués ; un Unit qui arrive a le Lag mais n'est pas épuisé (inchangé, conforme).
- Pas encore modélisé : appeler une Légende en réaction à une attaque adverse (le guide l'autorise), l'effet « regarder une Légende » de Kiroshi Optics. 

Effets : les 74 cartes déjà codées avant le refactor (dont toutes celles des decks de référence) sont migrées : 72 implémentations dédiées et 2 cartes à mots-clés seuls (`KeywordCard`), plus 2 autres cartes à mots-clés seuls. `--coverage` donne la liste à jour des cartes restantes.

Divergences connues, conservées volontairement pour que la non-régression reste exacte (à corriger plus tard, chaque correction pouvant changer les résultats des decks concernés) :

- The Heist et River Ward perdent une carte quand deux exemplaires identiques sont regardés en même temps ; V — Streetkid retire de la défausse tous les exemplaires du Program qu'il récupère, et ne le cherche que parmi les 3 cartes meulées.
- L'échange de Gigs de Hanako ne déclenche pas Meredith Stout, et une seule Meredith récupère une carte même s'il y en a plusieurs.
- Take Control ne fait pas piocher contre un AI/Drone/Vehicle ; Cyberpsychosis fait toujours vaincre le Unit en fin de tour ; Detonate n'est joué qu'en phase principale.
- Nouvelles différences (sans effet sur les decks de référence) : l'aura de Saul Bright se cumule s'il y en a plusieurs, ses Units sont réveillés après les défaites programmées de fin de tour, et un Unit ramené par The Relic déclenche les effets « quand vous jouez un Unit » (Jackie Welles).

## L'IA

À chaque décision l'IA liste tous ses coups (vendre, appeler, jouer chaque carte avec chaque cible d'équipement, Go Solo, chaque attaque sur chaque cible, capacités activées des cartes), puis :

1. tire plusieurs mains adverses plausibles (le deck adverse est connu, les cartes révélées par des recherches ou la défausse sont conservées dans la main tirée, les Légendes face cachée sont mélangées) ;
2. joue chaque coup puis le reste du tour, et note le plateau (Gigs, menace des Units, main, Eddies, Légendes) ;
3. approfondit les meilleurs coups sur 3 tours (réponse adverse, son prochain tour, puis la réponse suivante), avec un poids décroissant ;
4. joue le coup au meilleur score moyen et recommence jusqu'à ce que « finir le tour » soit le meilleur.

Les deux sièges utilisent la même politique. Dans l'approfondissement, le premier tour adverse simulé est joué par cette même politique à budget réduit (1 main tirée, pas d'approfondissement, choix entre plans de tour complets : finir, tour glouton, garder ses Blockers, bluffer ; `--opponent-budget N` ajoute N-1 décisions coup par coup avant ce choix), puis glouton au-delà. L'adversaire simulé reprend la politique réelle de son siège (bluff, ancienne IA, glouton en `--ai versus`), avec le budget de recherche du joueur qui simule. Coût mesuré (500 parties, 10 cœurs) : Meta1/Meta2 2,6 s → 6,0 s, Meta3/Maelstrom 40 5,0 s → 8,4 s (≈ 1,7 à 2,3×).

**Quick possibles.** Sans jamais lire la main cachée, l'IA estime la probabilité que l'adversaire ait un Quick payable : loi hypergéométrique sur les cartes non vues (main non révélée + pioche, le deck étant connu), en ne comptant que les Quick dont le coût tient dans le mana ouvert. Une attaque marginale (écart de puissance ≤ 3 face à la cible ou à un Blocker prêt) est pénalisée en proportion.

**Bluff** (`--bluff on`). Coup « bluffer » : développer en gardant ouvert le coût du Quick le moins cher de son deck, sans attaquer, pour représenter un Quick ou un Blocker. Il est évalué comme les autres coups ; l'adversaire simulé est dissuadé (à tort ou à raison) par l'estimation ci-dessus. Test A/B (bluff pour le 1er siège seulement, miroirs, 1000 parties, graine 21) : Maelstrom 40 50,2 %, Maelstrom Meredith 49,6 %, Meta1 49,0 %, Meta2 52,3 %, Meta3 50,4 % ; moyenne 50,3 % ±1,4 %. L'intervalle descend sous 50 % : le gain n'est pas établi, le défaut est donc `off`.

**Défense.** « Garder ses Blockers à la maison » est un coup candidat (tour glouton où les Blockers n'attaquent pas). La valeur défensive d'un Blocker prêt se calcule face aux attaquants adverses du tour suivant (Units en jeu qui pourront attaquer, plus le meilleur Unit avec Adrenaline ou qui attaque en arrivant, pondéré par sa probabilité d'être en main) et à la valeur des Gigs sauvés ; elle entre, avec un petit poids, dans l'évaluation et dans le coût d'une attaque du Blocker. Scénarios testés (`Tests/SimCoreTests/AITests.swift`) : l'IA garde un Blocker plutôt que de tuer un Unit sans risque quand l'adversaire menace ses Gigs, et attaque quand rien ne menace.

Force mesurée (nouvelle politique sur le 1er siège, ancienne sur le 2e, miroirs, 1000 parties, graine 31) : Meta1 47,9 %, Meta2 48,1 %, Meta3 51,4 % (±3,1 %) : pas de gain significatif ; des poids de défense plus forts faisaient perdre 3 à 5 points.

Pendant un combat, les deux joueurs peuvent utiliser leurs capacités `.fight` à tour de rôle (Floor It, Synapse Burnout, Dum Dum, Safety Override) tant que cela change l'issue.

**Blocages anticipés** (`--block-lookahead on`, inclus dans `--ai mcts`). Quand un Unit adverse attaque et que l'IA a des Blockers prêts, elle ne se contente plus de l'heuristique de blocage : elle compare « ne pas bloquer » et « bloquer avec chaque Blocker » (sacrifices compris ; deux Blockers identiques ne sont évalués qu'une fois). Pour chaque option, sur les mêmes 4 mondes déterminisés (main adverse retirée au hasard comme pour la recherche), elle résout l'attaque avec ce blocage, laisse l'attaquant finir son tour avec l'heuristique gloutonne, joue 3 tours de plus (poids décroissant 0,7) et note le plateau de son point de vue. L'heuristique sert d'arbitre en cas d'égalité et reste utilisée par l'adversaire simulé, la politique gloutonne et l'ancienne IA. Exemple testé : face à deux attaquants (un qui vole 1 Gig puis un qui en vole 2), l'heuristique sacrifie son Blocker sur le premier, la simulation le garde pour le second.

**MCTS** (`--ai mcts`). Recherche Monte-Carlo par ensemble d'information sur les séquences de coups du tour :

1. tirage d'un lot de mondes déterminisés (4 par défaut, mêmes règles que la recherche) ; chaque coup de la racine est joué tour à tour dans chaque monde (nombres aléatoires communs : deux coups sont comparés sur les mêmes mains adverses et les mêmes dés), et la valeur d'un tirage est rapportée à celle du tour glouton dans le même monde (variable de contrôle) ;
2. la racine ne garde que les coups les mieux notés par l'évaluation rapide de la recherche (`--shortlist`, plus « finir le tour ») ; cette note départage aussi les égalités, très fréquentes (« vendre X » puis jouer glouton vaut souvent exactement « jouer glouton ») ;
3. sous la racine, l'arbre suit les coups légaux du monde tiré (UCB avec comptes de disponibilité, valeurs normalisées par l'écart type des tirages), jusqu'à 6 coups ; une feuille vaut le meilleur de « finir le tour » et « finir le tour en glouton », suivi de 3 tours projetés comme pour la recherche (adversaire simulé compris) ;
4. la valeur d'un nœud est celle de sa meilleure suite (tous les coups du tour sont les nôtres), le coup joué est celui de meilleure valeur parmi ceux assez visités, et le sous-arbre du coup joué est réutilisé pour la décision suivante du même tour.

Force mesurée (IA testée au 1er siège, recherche actuelle au 2e, `--ai-swap` : chaque duel est joué dans les deux attributions de decks, 500 parties par sens ; 12 duels : miroirs `Optimization/maelstrom40/BEST.txt`, `Optimization/maelstrom40/USER_bestgear.txt`, `Gauntlet/Meta1..3` (aujourd'hui `Decks/YYR/Maelstrom_Gear_Rush_Best.txt`, `Decks/YYR/Best_Gear_DumDum_Royce.txt`, `Decks/*/Meta1..3_*.txt`), plus BEST et USER_bestgear contre chaque Meta et BEST contre USER_bestgear, soit 12 000 parties) :

| IA testée | WR contre la recherche actuelle | blocages par partie (testée / actuelle) |
|---|---|---|
| recherche + blocages anticipés (`--ai search --block-lookahead on`) | 53,3 % ±0,9 % | 0,66 / 0,75 |
| `--ai mcts` (40 itérations, blocages anticipés compris) | 53,9 % ±0,9 % | 0,66 / 0,76 |
| `--ai mcts --block-lookahead off` (250 parties par sens) | 50,4 % ±1,3 % | 0,74 / 0,77 |

Le gain vient surtout des blocages anticipés, et des duels riches en Blockers (miroir USER_bestgear 61,8 %, miroir Meta1 57,3 %, USER_bestgear contre Meta1 54,9 % et contre Meta3 54,5 %) ; il est nul dans le miroir BEST, qui n'a aucun Blocker. L'IA bloque un peu moins souvent qu'avant : la simulation refuse surtout des sacrifices que l'heuristique faisait (par exemple sacrifier un Blocker sur un petit voleur alors qu'un plus gros attaque ensuite). La recherche de séquences du MCTS, seule, fait jeu égal avec la recherche actuelle pour 2,3 fois son coût ; les essais de réglage (80 itérations et 6 mondes, constante 0,35 ou 1,4, racine à 6 coups) restent dans la marge. Le défaut de `--ai search` reste donc inchangé (sans blocages anticipés) pour garder les résultats comparables ; `--ai search --block-lookahead on` est le meilleur compromis force/temps mesuré.

**Performance.** Profil (`sample` sur `swift build -c release`) : le temps partait surtout en allocations temporaires (dictionnaires de `gigScore`, tableaux de `quickThreat`/`rushThreats`/`DefenseValue`) et en copies (`CardData` copié à chaque accès à une carte, `Game` copié dans chaque `EffectQuery`). Corrections, sans changer aucun résultat : score des Gigs sans allocation et incrémental (`GigSummary`, `GigTally`), menaces de Quick et de rush calculées sans tableaux intermédiaires, `DefenseValue` sur tampons de pile, `CardData` stocké dans une classe (une seule retenue par copie), politiques des sièges stockées hors de `Game` (`PolicyStore` : `Game` passe de 337 à environ 120 octets), boucles de `bestAttack`, `abilityHolders`, `incomingAttackers` et `bestMainAction` (doublons de la main évalués une fois) allégées. Mesure (temps CPU, 200 parties, graine 11, decks de `Regression/decks/`) : Meta1 contre Maelstrom 40 de 7,6 à 11,5 parties par seconde CPU (×1,5), Meta3 contre Meta2 de 8,1 à 16,5 (×2,05), ×1,7 au total. Avec les nouvelles options : recherche + blocages anticipés 10,1 et 15,9 ; `--ai mcts` 5,0 et 7,0.

## Limites

Le simulateur reste une approximation : l'adversaire simulé n'a qu'un petit budget, le bluff et la valeur défensive d'un Blocker prêt restent heuristiques (seul le blocage lui-même est simulé), les simulations notent le plateau avec la même évaluation heuristique, et un effet de carte mal codé fausse tous les résultats du deck. Les résultats servent à comparer des decks entre eux, pas à prédire un tournoi réel.

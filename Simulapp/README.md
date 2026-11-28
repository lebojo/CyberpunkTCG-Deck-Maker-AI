# Simulapp

App SwiftUI (macOS 14+, iOS/iPadOS 17+) qui utilise le moteur du simulateur (`../simulator`, paquet Swift local : produits `SimCore` et `SimRunner`).

## Ouvrir et lancer

- Xcode : ouvrir `Simulapp/Simulapp.xcodeproj`, schéma **Simulapp**, choisir « My Mac », un simulateur iPhone/iPad ou un appareil, puis Run (⌘R).
- Sur un iPhone ou un iPad réel : l'équipe de signature est celle de tes autres projets (`DEVELOPMENT_TEAM` dans le projet) ; si Xcode la refuse, choisir ton équipe dans Signing & Capabilities.
- En ligne de commande :

```sh
cd Simulapp
xcodebuild -project Simulapp.xcodeproj -scheme Simulapp -destination 'platform=macOS' build
xcodebuild -project Simulapp.xcodeproj -scheme Simulapp -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build
```

Compiler l'app en Debug rend les simulations plus lentes : pour de grosses simulations, lancer le schéma en Release (Product › Scheme › Edit Scheme › Run › Build Configuration) ou utiliser le CLI.

## Écrans

Interface 100 % SwiftUI native (Form, Menu, Charts, inspecteur), thème sombre/clair automatique, couleur d'accent jaune « Cyberpunk », illustrations des cartes partout.


- **Simulateur** : formulaire avec toutes les options de `DeckSim` (decks, duel / matrice / gauntlet / tournois / trace, `--games`, `--seed`, `--workers`, `--ai`, `--ai-b`, `--ai-old`, `--ai-swap`, `--bluff`, `--bluff-ab`, `--opponent-budget`, `--samples/--depth/--shortlist`, `--iterations/--worlds/--exploration`, `--block-lookahead/--block-samples/--block-depth`, `--card-stats`, `--tournaments/--bo`). Les combinaisons interdites sont signalées avec le même message que le CLI. La simulation tourne en arrière-plan avec progression, ETA, classement en direct et bouton Annuler. Les résultats sont présentés en graphiques Swift Charts (win rates ± marge, carte de chaleur de la matrice, gauntlet triée, podium des tournois, écart de win rate par carte) avec le tableau détaillé, le rapport texte identique au CLI, et un bouton de partage du Markdown (remplace `--md`). `--trace` montre le déroulé d'une partie. `--coverage` et `--no-live` n'ont pas d'équivalent (inutiles dans l'app).
- **Jouer contre l'IA** : choix de ton deck et du deck adverse (ou « Deck aléatoire », tiré à chaque nouvelle partie), de l'IA adverse (gloutonne, recherche, MCTS ; blocages anticipés, bluff), du premier joueur ; ces réglages sont mémorisés (`@AppStorage`) et « Revanche » rejoue les mêmes decks. Plateau façon table de jeu : Légendes et Eddies de l'IA en haut, ses Units, la bande des dés au milieu (Gigs des deux joueurs, dés restants du Fixer, tour en cours et dernière action), tes Units, ta ligne Légendes / Eddies, puis la barre d'actions et ta main en éventail, collées en bas (zone sûre, toujours visibles même sur petit écran ; le plateau se redimensionne pour tenir). Glisser-déposer (geste maison : la carte suit le doigt ou la souris immédiatement, les zones possibles s'allument) : une carte de la main sur ton terrain pour la jouer, un Gear sur un de tes Units ou une Légende face visible pour l'équiper, une carte sur tes Eddies pour la vendre, un Unit sur les Gigs adverses ou sur un Unit adverse épuisé pour attaquer, une Légende face visible sur le terrain pour Go Solo. Au début de ton tour, tu choisis le dé à lancer directement dans la bande des dés. Quand tu voles, tu choisis les Gigs. Quand l'IA attaque, un panneau propose tes réactions : bloquer, jouer un Quick, appeler une Légende (au hasard, une fois par tour, même pendant le tour de l'IA) ; pendant un combat, tu peux jouer un Quick. La barre d'actions (menus par catégorie, triés pour montrer d'abord les actions possibles, et « Finir le tour ») reste disponible, ainsi que le clic droit / appui long sur une carte. Les cartes jouables brillent. Animations : le tour de l'IA se déroule action par action (pause de 0,45 s), Units qui arrivent / sont vaincus, élan à l'attaque, dés de Gig qui roulent, Légendes qui se retournent, cartes piochées et jouées, jetons d'Eddies, chiffres qui défilent, retour haptique (Gigs gagnés ou perdus, Units en jeu). Journal complet via la barre d'outils.
- **Cartes** : galerie des 152 cartes (illustrations), recherche par nom ou texte, filtres couleur et type.
- **Inspecteur** (bouton en haut à droite, ou toucher une carte n'importe où) : image, nom, coût, puissance, RAM, couleur, classifications, texte, et si l'effet est codé dans le simulateur. Pendant une partie, il affiche aussi les boutons des actions possibles de la carte touchée (Jouer, Vendre, Attaquer, Appeler, Go Solo, capacités, et pendant une attaque adverse Bloquer ou jouer un Quick) ; sur iPhone il se referme après l'action.

## Decks

Les decks de `simulator/Decks` (groupés par code couleur des Légendes : YYR, BBG…, decks finaux marqués d'une étoile) et de `simulator/Regression/decks` (groupe « Régression ») sont embarqués par référence de dossier (pas de copie dans `Simulapp/` ; c'est `simulator/Regression` entier qui est embarqué, car `Decks` et `decks` se confondraient sur un disque insensible à la casse). Dans le choix des decks, « Tout sélectionner » (barre d'outils) prend tous les decks valides affichés (filtre de recherche compris) ; en mode Gauntlet, « Ajouter le gauntlet » ajoute tous les decks sauf les finaux (`# Source: final`) et le deck n° 1. « Importer des fichiers .txt » ajoute des decklists (format exporté par le site) ; elles sont gardées dans Application Support.

## Images

Les URL d'image de NetDeck sont signées et expirent au bout d'une heure environ, elles ne sont donc pas stockées dans `cards.json`. L'app télécharge la liste des URL à la première image demandée, puis met chaque image en cache disque (dossier Caches/CardImages) : une carte déjà vue s'affiche hors ligne.

## Structure

```
Simulapp/
  SimulappApp.swift
  Core/        CardLibrary, DeckLibrary, CardImageStore (actor), SimulationModel, MatchModel, HumanSeatBridge, CardSelection
  Models/      Data/DeckEntry, UI/ (choix du formulaire, décisions de partie)
  Views/       RootView, SimulatorView/, ResultsView/, PlayView/, CardInspectorView/, Components/, CardBrowserView
  Extensions/  couleurs de cartes, formats de pourcentage
```

La partie contre l'IA tourne sur un thread dédié (`InteractiveGame.play` de SimCore) ; `HumanSeatBridge` (conforme à `SeatController`) bloque ce thread jusqu'à ta décision et publie chaque état sur le thread principal.

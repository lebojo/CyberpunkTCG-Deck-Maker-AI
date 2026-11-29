# Résumé du travail (22–23/11/2026)

Tout est dans le worktree `simulapp`, **non commité**. Rien n'a été supprimé.

## Ce qui a été construit

### Simulapp (`Simulapp/`)
App SwiftUI unique pour Mac, iPhone et iPad (NavigationSplitView + inspecteur, contrôles standard) :
1. **Simulateur** : toutes les options du CLI dans un formulaire, exécution en arrière-plan avec progression / ETA / classement en direct / annulation, résultats structurés (win rates ± marge, matrice, gauntlet, tournois, échange de sièges, stats par carte), rapport texte identique au CLI, partage du Markdown.
2. **Jouer contre l'IA** : mulligan, toutes les actions légales de ta phase principale, choix de blocage quand l'IA attaque, plateau complet (mains, Légendes, Units, Gears, Gigs avec dés, Eddies, tour, Overtime) et journal des actions de l'IA.
3. **Inspecteur de cartes** : image NetDeck (mise en cache), coût, puissance, RAM, couleur, texte ; plus un écran « Cartes » pour chercher n'importe quelle carte.

### Moteur (`simulator/`)
- Nouvelle cible **SimRunner** : `SimulationOptions`, `OptionParser`, `SimulationRunner`, utilisés à la fois par `DeckSim` et par l'app (plus de code dupliqué, pas d'appel au CLI).
- Nouvelle cible **SimTerminal** : l'affichage en direct du terminal (signaux, TTY) sort de SimCore, qui compile maintenant pour iOS.
- **Siège humain** dans SimCore (`Sources/SimCore/Interactive/`) : protocole `SeatController` (mulligan, actions, blocages), `GameSnapshot` (vue de la partie côté joueur, main adverse cachée), `InteractiveGame.play`. Les simulations internes de l'IA n'interrogent jamais l'humain.
- Annulation des simulations (vérifiée entre les parties ; aucun effet quand on n'annule pas).

### Vérifications
- **Résultats identiques** : 13 commandes `DeckSim` à graine fixe (régression gloutonne, duel recherche + `--card-stats` + `--md`, MCTS, `--ai-b` + `--ai-swap`, gauntlet, tournois, `--trace` avec blocages anticipés, versus + bluff, `--ai-old b`, matrice + `--md`, `--coverage`, messages d'usage et d'erreur) donnent exactement la même sortie avant et après toutes les modifications.
- `swift test` : 264 tests, 0 échec (dont 5 nouveaux : partie complète pilotée par un contrôleur scripté, IA recherche + blocages anticipés face à l'humain, abandon, liste des coups légaux, runner partagé).
- L'app compile sans avertissement pour macOS et pour le simulateur iOS (iPhone 18 Pro) ; lancée sur le simulateur iPhone, l'écran Simulateur s'affiche avec les decks chargés.

## Interface (refaite le 23/11)

Toujours 100 % SwiftUI natif, mais soignée : plateau de jeu avec les illustrations des cartes, Gigs en dés, barre d'actions par menus, cartes jouables surlignées et actions au clic droit / appui long, écran « VS » de préparation, fin de partie avec revanche, résultats en graphiques Swift Charts, galerie de cartes, inspecteur avec grande illustration. Vérifié par captures sur le simulateur iPhone (plateau en cours de partie, résultats de gauntlet, galerie, inspecteur, préparation).

## Lancer l'app

- **Mac** : ouvrir `Simulapp/Simulapp.xcodeproj`, schéma Simulapp, destination « My Mac », ⌘R.
- **iPhone / iPad** : même projet, choisir un simulateur ou ton appareil (branché ou en Wi-Fi) ; l'équipe de signature de tes autres projets est préremplie, sinon la choisir dans Signing & Capabilities.
- Détails et commandes `xcodebuild` : `Simulapp/README.md`.

## Limites connues

- Contre l'IA, tu choisis le mulligan, le dé de Gig, les actions principales (y compris la cible d'un Gear), les Gigs que tu voles, et tes réactions quand on t'attaque (Quick, Appel d'une Légende, blocage) ou pendant un combat (Quick) ; mais **les cibles des effets de cartes, les choix de mode et les vols supplémentaires donnés par des effets** sont faits pour toi par l'heuristique de l'IA (le moteur les décide au fond des effets). L'IA, elle, n'appelle pas encore de Légende en réaction à une attaque (son comportement est inchangé). Les capacités « avant d'attaquer » et « avant de jouer une carte » restent aussi automatiques.
- Le journal reprend les notes du moteur (en anglais, « P0 » / « P1 » remplacés par « Vous » / « IA ») ; les actions de l'IA apparaissent quand c'est à toi de décider ou à la fin de son tour.
- Je n'ai pas pu cliquer dans l'app ; une partie a toutefois été jouée de bout en bout via un mode démo temporaire (réponses automatiques passant par `MatchModel` et `HumanSeatBridge`, retiré ensuite). Les menus et le clic droit restent à essayer à la main.
- Lancement lent (~6 s) en Debug sur simulateur : c'est le chargement du binaire Debug avant le code de l'app ; en Release c'est instantané.
- Les images viennent de NetDeck (connexion nécessaire la première fois par carte). Les URL signées expirent : l'app les redemande si un téléchargement échoue.
- En Debug, les simulations sont plus lentes que le CLI en Release.
- `--coverage`, `--no-live` et `--md fichier` n'ont pas d'équivalent dans l'app (le Markdown se partage avec le bouton dédié).
- Au démarrage, l'app lit les ~130 decks embarqués (une à deux secondes en Debug sur simulateur).

## Rangement du dépôt (détail dans `CLEANUP.md`)

- Le site web est déplacé dans **`WebApp/`** (il fonctionne tel quel ; **déplacer ton `.env` dans `WebApp/`**, `start.sh` te le rappelle).
- Nouveau **`README.md`** racine qui présente WebApp, simulator et Simulapp.
- `simulator/Optimization/` : seuls restent les decks finaux (`BEST.txt`, `USER_bestgear.txt`), les notes et `tools/` ; toutes les sorties brutes (`v/`, `out/`, `blk/`, `sb/`, `user/`, `results*.tsv`, `log*.txt`) sont dans `Optimization/archive/<projet>/`, avec les liens des notes réécrits. Nouvel index `Optimization/README.md`.
- **`simulator/Regression/baseline-greedy-seed42.txt` était périmé : il a été régénéré** avec la commande documentée (nouveaux chiffres, identiques avant et après le refactor).
- Docs mises à jour : `simulator/README.md`, `simulator/ARCHITECTURE.md` (nouvelles cibles, siège humain), `WebApp/README.md`.
- Suppressions suggérées (non faites) dans `CLEANUP.md` : fichier parasite `-swordwise:2`, `tools/__pycache__`, anciennes copies des scripts dans l'archive.

## Corrections de règles (23/11/2026, d'après le Gameplay Guide officiel)

- Choix du dé de Gig à chaque tour (d20 en dernier) : décision du joueur dans l'app, évaluée par l'IA en recherche/MCTS.
- Légendes cachées inconnues de leur propriétaire : appel au hasard (sauf Légende connue), identités masquées dans l'app ; T-Bug et Arasaka Emergency Radioport regardent les Légendes selon leur texte.
- Go Solo seulement depuis une Légende face visible (IA et joueur).
- Go Solo : la Légende compte dans son propre paiement (1 €$), puis arrive prête.
- Contre l'IA (26/11) : les Quick à cible (Cyberpsychosis) se jouent depuis la main en phase principale, par menu, inspecteur ou glisser-déposer sur l'Unit ; « Jouer » n'est plus proposé pour un programme sans effet à la résolution (avant, il défaussait la carte pour rien) ; l'Appel « au hasard » retourne une Légende cachée tirée au sort (avant, toujours celle de gauche).
- Contre l'IA (25/11) : choix du Gig volé, fenêtre de réaction quand l'IA attaque (Quick, Appel d'une Légende au hasard une fois par tour, y compris pendant le tour adverse, blocage), Quick pendant les combats. Sans effet sur les parties IA contre IA (référence gloutonne identique, 273 tests).
- Vol de Gigs (seuils 10/20) et attaques limitées aux Units épuisés : déjà conformes ; la puissance d'attaque apparaît maintenant dans le journal.
- Effet mesuré (matrice recherche, 4 decks de régression, 300 parties, graine 42) : classement inchangé, win rates moyens déplacés de 0 à 3 points ; la référence gloutonne (`Regression/baseline-greedy-seed42.txt`) est identique. Temps de calcul inchangé.

## Rangement des decks par couleurs (28/11/2026)

- `simulator/Gauntlet/` et les decks finaux d'`Optimization/` → `simulator/Decks/<CODE>/<Nom>.txt` (code = couleurs des 3 Légendes d'après `cards.json`, la plus représentée d'abord, égalité Y > R > B > G). Chaque fichier a une ligne `# Source:` (meta / community / recent / own / final). Index : `simulator/Decks/README.md`. Détail des chemins : `CLEANUP.md`.
- 123 decks, 18 codes. Doublons exacts retirés : `Own_Green_Panam` (= Green BEST) et `Own_Netrunner_Blue` (= Netrunner BEST), gardés comme decks finaux.
- Gauntlet = `Decks/` sans les finaux ni le deck testé (`Optimization/tools/gauntlet.sh`, utilisé par `eval.sh` ; `arch.py` lit les codes des dossiers) : 118 adversaires au lieu de 120. Vérifié sur USER_FINAL (20 parties, graine 42, blocages anticipés) : les 118 duels communs sont identiques un à un ; global 81,3 % sur 120 → 81,7 % sur 118, l'écart vient uniquement des 2 doublons retirés (Green BEST 55 %, Netrunner BEST 60 %).
- Simulapp : decks groupés par code couleur (+ « Régression », « Importés »), étoile sur les finaux, boutons « Tout sélectionner » et « Ajouter le gauntlet ». `Regression/decks/` est inchangé.


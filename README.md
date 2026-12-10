# Cyberpunk TCG Deck Maker

Trois outils autour du jeu de cartes Cyberpunk TCG :

| Dossier | Quoi | Lancer |
|---|---|---|
| `WebApp/` | Deck maker web (HTML/CSS/JS + `proxy.php`) : un agent IA (Infomaniak AI Tools) génère et corrige des decks, vérifiés par le site. | `cd WebApp && ./start.sh` (PHP requis), voir `WebApp/README.md` |
| `simulator/` | Paquet Swift : moteur de jeu `SimCore` (152 cartes, une IA par recherche réglable en profondeur), CLI `DeckSim` (duels, matrices, tournois, gauntlets, stats par carte), `FetchCards` (mise à jour des cartes depuis NetDeck). | `cd simulator && swift build -c release && .build/release/DeckSim a.txt b.txt`, voir `simulator/README.md` |
| `Simulapp/` | App SwiftUI Mac / iPhone / iPad : formulaire avec toutes les options du CLI, résultats, partie contre l'IA, inspecteur de cartes avec image. | ouvrir `Simulapp/Simulapp.xcodeproj`, voir `Simulapp/README.md` |

Le CLI et l'app partagent le même code d'options et d'exécution (`simulator/Sources/SimRunner`) : à graine égale, ils donnent les mêmes résultats.

Autres documents : `simulator/ARCHITECTURE.md` (contrat du moteur), `simulator/Docs/CARD_AUTHORING.md` (coder une carte), `simulator/Optimization/README.md` (decks optimisés), `CLEANUP.md` (réorganisation du dépôt).

```
WebApp/                 site statique (index.html, js/, style.css, proxy.php, start.sh, .env.example)
simulator/
  Sources/              SimCore, SimRunner, SimTerminal, DeckSim, FetchCards
  Tests/                swift test
  Decks/<CODE>/         tous les decks par code couleur des Légendes (gauntlet = tous sauf les finaux)
  Regression/           decks et résultat de référence du CLI
  Optimization/         decks optimisés finaux, notes, tools/, archive/
  Docs/
Simulapp/               projet Xcode (dépend de ../simulator en paquet local)
```

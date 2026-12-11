# AGENTS.md

Guide pour le prochain agent. Le détail de chaque partie est dans les documents cités : lis-les avant de toucher au code.

## Le projet en bref

Simulateur du jeu de cartes **Cyberpunk TCG** pour trouver les meilleurs decks : une IA joue des milliers de parties contre tous les decks connus, puis on améliore les listes.

| Dossier | Quoi | Doc |
|---|---|---|
| `simulator/` | Paquet Swift : moteur `SimCore`, CLI `DeckSim`, `SimRunner` (options partagées CLI/app), `SimTerminal`, `ValueData` (entraînement du réseau), `SiteBridge` (IA sur le site), `FetchCards` | `simulator/README.md`, `simulator/ARCHITECTURE.md` (contrat), `simulator/Docs/` |
| `Simulapp/` | App SwiftUI Mac/iPhone/iPad, mêmes options que le CLI + mode « Améliorer » (bilan d'un deck) | `Simulapp/README.md` |
| `WebApp/` | Ancien deck maker web (PHP), peu utilisé | `WebApp/README.md` |

## L'utilisateur

- Écrit en français, veut des réponses **en français, simples et courtes**, sans jargon.
- Commit seulement quand il le demande ; push seulement quand il le demande. Branche de travail actuelle : `learned-ai` (pas encore fusionnée dans `main`).
- Ne jamais supprimer les worktrees ou dossiers de build d'autres sessions (`~/Developer/wt-*`, `/private/tmp/heka-build-*`).
- Swift : suivre le skill `swiftui-architecture` (pas de commentaires, seul `body` renvoie une vue…). Builds Xcode : skill `xcode-build` (verrou, DerivedData à soi, 8 Go libres minimum).

## Commandes utiles

```sh
cd simulator
swift build -c release --product DeckSim        # parfois « up to date » à tort : supprimer .build/release/DeckSim et relancer
swift test                                       # 319 tests
.build/release/DeckSim a.txt b.txt               # duel
Optimization/tools/improve.sh Decks/YYR/X.txt    # bilan complet d'un deck (~10 min, 243 adversaires × 20 parties)
python3 -u Optimization/tools/optimize.py Decks/YYR/X.txt --rounds 20 --pool 48   # optimiseur (plusieurs heures)
```

## L'IA (état au 2026-12-11)

- `AITweaks.standard` = `[.fightShortlist, .learnedValue, .leafValue, .turnPlan]` : réseau de valeur appris (`Sources/SimCore/Resources/value_net.json`, « gen2 ») + recherche de séquences d'actions dans le tour (`SearchConfig.planSteps = 2`). Gagne ~77 % contre l'ancienne IA `fights,board`, ~5× plus lente.
- La profondeur ne compte plus (évaluation en feuille) ; le sélecteur de profondeur a été retiré de Simulapp.
- Recherche arrivée à un plateau : réentraîner le réseau n'a rien apporté ; le levier était la recherche dans le tour.
- Comparer deux IA : `ValueData arena`, **toujours dans les deux sens** (biais de siège ~48 %).
- Le helper de test `SearchConfig.light` est figé sur l'ancienne IA exprès (ses tests vérifient les rollouts).

## Bilan d'un deck (`DeckSim … --improve`)

Code : `Sources/SimCore/Reporting/DeckCheckup*.swift`, `WithinOpponentEffects.swift`, `Simulation/CardUsageStats.swift`.

- Le deck joue contre chaque deck du gauntlet ; **chaque adversaire a sa propre graine** (`duelSeed`). Avec une graine commune, il n'y avait que 20 mélanges du deck testé et les écarts par carte étaient faux (±30 points).
- Écart d'une carte et combos : mesurés sur les **10 premières cartes piochées**, estimateur à effets fixes par adversaire. Seuls les combos significatifs sont affichés.
- Légendes : taux d'appel, capacités utilisées, Go Solo, et **impact** = variation de la probabilité de victoire estimée par le réseau avant/après l'appel (« décisif » si ≥ +10 points). Mesuré seulement dans la vraie partie (`measuresLegendImpact`), jamais dans les mondes simulés de la recherche.
- `--json f.json` exporte le bilan ; Simulapp l'affiche dans le mode « Améliorer ».

## Optimiseur (`simulator/Optimization/tools/optimize.py`)

- Tour = bilan de la base → `--pool` pistes (échanges de 2 copies, paires de cartes souvent construites ensemble, copies de cartes fortes, **Légendes avec 1 ou 2 de leurs cartes typiques** : une Légende seule ne se teste pas bien) → élimination successive sur 60 adversaires → confirmation sur tout le gauntlet, gardée si +1 point minimum.
- `Optimization/history.jsonl` garde chaque liste testée avec la version de l'IA : jamais retestée avec la même IA. Fichiers de travail dans `Optimization/optimize/` (non suivis).
- Limite connue : ne change qu'une Légende par piste. Pour un autre trio de Légendes, partir d'une liste qui l'a déjà.
- Résultat actuel : `Decks/YYR/Best_Gear_DumDum_Royce_3Meredith_2Bombus.txt`, **67,0 %** sur le gauntlet (partie de 62,7 % : −2 Maelstrom Goons, +2 Secondhand Bombus). Le 3e tour n'a rien trouvé de mieux.

## Pistes ouvertes

- L'utilisateur pense que le meilleur trio est **Viktor Vektor / Adam Smasher / River Ward**, avec Bootleg Black Sapphire Show pour les eddies d'Adam. Liste de départ : `Decks/YYR/Pro_Adam_River_Viktor_Lodz.txt` (1re à Lodz). Son bilan complet et l'optimiseur dessus n'ont pas encore été faits.
- L'utilisateur veut que l'optimiseur tourne longtemps (beaucoup de pistes, beaucoup de tours), puis qu'une bonne liste soit vérifiée par **une série de 10 parties sur cyberpunk-tcg-sim.online** avec le pont IA : voir `simulator/Docs/SITE_BRIDGE.md` (`server.py --deck …`, coller `bridge.js` dans Chrome, `__bridge.autoplay(10)`, rapport dans `Tools/SiteBridge/logs/`). Le deck choisi sur le site doit être le même que `--deck`.
- Écran « Améliorer » de Simulapp : compilé mais jamais vérifié visuellement.
- Un réseau qui construit des decks : idée de l'utilisateur, volontairement pas commencée.

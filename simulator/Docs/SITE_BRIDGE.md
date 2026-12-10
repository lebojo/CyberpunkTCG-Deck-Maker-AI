# Pont vers cyberpunk-tcg-sim.online

L'IA SimCore joue à ta place sur le site, dans ton Chrome.

## 1. Compiler (une fois, puis après chaque changement du moteur)

```sh
cd simulator
swift build -c release --product SiteBridge
```

## 2. Lancer le relais local

```sh
python3 Tools/SiteBridge/server.py --deck Decks/YYR/Maelstrom_Gear_B0.txt --depth 3
```

Laisse ce terminal ouvert. Les parties et décisions sont enregistrées dans `Tools/SiteBridge/logs/`.

## 3. Brancher la page

1. Ouvre https://cyberpunk-tcg-sim.online et choisis **le même deck** que `--deck` dans *Deck Selection*.
2. Ouvre la console Chrome (`⌥⌘J`), colle le contenu de `Tools/SiteBridge/bridge.js`, puis valide.
3. Clique le bouton **Ouvrir le relais IA** (en bas à droite). Garde cette petite fenêtre ouverte.

Le script doit être collé **avant** de rejoindre une partie. Si tu recharges la page, recommence l'étape 3.

## 4. Jouer

Dans la console :

| Commande | Effet |
|---|---|
| `__bridge.autoplay(10)` | Enchaîne 10 parties rapides (sans nombre : sans fin) : joue, dit « gg », quitte le salon, relance la file. À la fin, écrit `report.txt` dans le dossier des journaux. |
| `__bridge.play()` | Joue seulement la partie en cours (Vs AI, salon privé…). |
| `__bridge.stopAll()` | Arrête tout. |
| `__bridge.loop.games` | Résultats de la session. |

L'encadré en bas à gauche affiche le raisonnement de l'IA. Elle attend 0,5 à 5 s avant chaque action.

## 5. Analyser les parties

```sh
python3 Tools/SiteBridge/ladder.py Tools/SiteBridge/logs/games.jsonl
```

Donne les decks adverses reconnus, le bilan par archétype et nos cartes jouées en victoire/défaite.

## Decks

- **Le nôtre** : le site ne donne pas notre pioche. Le pont la déduit du fichier `--deck` moins les cartes déjà vues. Le deck choisi sur le site doit donc être **le même** que `--deck`.
- **L'adverse** : deviné d'après ses cartes révélées, en le rapprochant des decks de `Decks/` (miroir du nôtre tant que rien n'est révélé).
- **Importer un deck sur le site** : *Change Deck* → *Import Deck*, une ligne par carte avec le nom complet au format du site (`3x Johnny Silverhand: Never Stop Fighting`). Nos numéros (`001`) ne sont pas reconnus.

## Dépannage

- **« fenêtre relais fermée »** : reclique *Ouvrir le relais IA*.
- **« relais sans réponse »** : le serveur de l'étape 2 est arrêté.
- **Série sans surveillance** : lance `caffeinate -dims` dans un terminal pour que le Mac ne dorme pas, et ne recharge pas la page.
- **L'IA ne joue pas** : le script a été collé après l'entrée en partie ; recharge, recolle, rejoins.

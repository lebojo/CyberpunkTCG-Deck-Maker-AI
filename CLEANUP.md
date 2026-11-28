# Réorganisation du dépôt (22/11/2026)

Rien n'a été supprimé : tout a été déplacé ou copié. Aucun commit n'a été fait.

## Site web → `WebApp/`

- `index.html`, `style.css`, `proxy.php`, `start.sh`, `.htaccess`, `.env.example`, `js/` → `WebApp/` (mêmes noms).
- `README.md` (racine, doc du site) → `WebApp/README.md` (chemins mis à jour) ; nouveau `README.md` racine qui présente les trois parties.
- `start.sh` : si `WebApp/.env` manque mais qu'un `.env` existe à la racine, il demande de le déplacer (`mv ../.env .env` depuis `WebApp/`) au lieu d'en créer un vide. `proxy.php` lit le `.env` posé à côté de lui : **à faire une fois dans le dossier principal : déplacer `.env` dans `WebApp/`.** Pour l'hébergement, déposer le contenu de `WebApp/`.
- Vérifié : `php -S` depuis `WebApp/` sert `/`, `style.css`, `js/app.js` et `proxy.php?action=config` (HTTP 200).

## Simulateur (code)

- `simulator/Sources/DeckSim/CLI/Options.swift` → séparé en `simulator/Sources/SimRunner/SimulationOptions.swift` (modèle d'options, public) et `simulator/Sources/SimRunner/OptionParser.swift` (parsing, usage, validations) ; la logique d'exécution de `main.swift` → `simulator/Sources/SimRunner/SimulationRunner.swift`. `DeckSim/main.swift` ne fait plus que lire les decks, appeler le runner et imprimer.
- `simulator/Sources/SimCore/Reporting/LiveDisplay.swift` → `simulator/Sources/SimTerminal/LiveDisplay.swift` (signaux, TTY : CLI seulement, pour que SimCore compile pour iOS).
- Nouveau `simulator/Sources/SimCore/Interactive/` (siège humain) et `simulator/Tests/SimCoreTests/InteractiveTests.swift`.
- `Package.swift` : plateformes `.macOS(.v13), .iOS(.v17)`, nouvelles cibles `SimRunner` (produit bibliothèque) et `SimTerminal`.

## Simulateur (données)

- `simulator/Regression/baseline-greedy-seed42.txt` : **régénéré** avec la commande documentée (l'ancien était périmé ; nouveaux chiffres, ex. Meta3 64,0 % au lieu de 61,7 %).
- Nouveau `simulator/Optimization/README.md` (index des decks finaux, des outils et de l'archive).
- Déplacements vers `simulator/Optimization/archive/` (les liens relatifs des `NOTES.md` / `BLOCKERS.md` / `SIDEBOARD.md` / `RECENT_META.md` ont été réécrits vers l'archive) :

- `simulator/Optimization/green/log1.txt` → `simulator/Optimization/archive/green/log1.txt`
- `simulator/Optimization/green/logb.txt` → `simulator/Optimization/archive/green/logb.txt`
- `simulator/Optimization/green/logc.txt` → `simulator/Optimization/archive/green/logc.txt`
- `simulator/Optimization/green/logd.txt` → `simulator/Optimization/archive/green/logd.txt`
- `simulator/Optimization/green/loge.txt` → `simulator/Optimization/archive/green/loge.txt`
- `simulator/Optimization/green/logf.txt` → `simulator/Optimization/archive/green/logf.txt`
- `simulator/Optimization/green/out` → `simulator/Optimization/archive/green/out`
- `simulator/Optimization/green/results.tsv` → `simulator/Optimization/archive/green/results.tsv`
- `simulator/Optimization/green/v` → `simulator/Optimization/archive/green/v`
- (liens réécrits dans Optimization/green/NOTES.md)
- `simulator/Optimization/maelstrom40/batch.sh` → `simulator/Optimization/archive/maelstrom40/batch.sh`
- `simulator/Optimization/maelstrom40/blk` → `simulator/Optimization/archive/maelstrom40/blk`
- `simulator/Optimization/maelstrom40/deck.py` → `simulator/Optimization/archive/maelstrom40/deck.py`
- `simulator/Optimization/maelstrom40/eval.sh` → `simulator/Optimization/archive/maelstrom40/eval.sh`
- `simulator/Optimization/maelstrom40/out` → `simulator/Optimization/archive/maelstrom40/out`
- `simulator/Optimization/maelstrom40/results-4opp.tsv` → `simulator/Optimization/archive/maelstrom40/results-4opp.tsv`
- `simulator/Optimization/maelstrom40/results.tsv` → `simulator/Optimization/archive/maelstrom40/results.tsv`
- `simulator/Optimization/maelstrom40/sb` → `simulator/Optimization/archive/maelstrom40/sb`
- `simulator/Optimization/maelstrom40/user` → `simulator/Optimization/archive/maelstrom40/user`
- `simulator/Optimization/maelstrom40/v` → `simulator/Optimization/archive/maelstrom40/v`
- (liens réécrits dans Optimization/maelstrom40/RECENT_META.md)
- (liens réécrits dans Optimization/maelstrom40/SIDEBOARD.md)
- (liens réécrits dans Optimization/maelstrom40/BLOCKERS.md)
- (liens réécrits dans Optimization/maelstrom40/NOTES.md)
- `simulator/Optimization/netrunner/out` → `simulator/Optimization/archive/netrunner/out`
- `simulator/Optimization/netrunner/results.tsv` → `simulator/Optimization/archive/netrunner/results.tsv`
- `simulator/Optimization/netrunner/v` → `simulator/Optimization/archive/netrunner/v`
- (liens réécrits dans Optimization/netrunner/NOTES.md)
- Optimization/archive/maelstrom40/v/USER_bestgear.txt copié en Optimization/maelstrom40/USER_bestgear.txt (deck de référence du README)
- `simulator/Optimization/-swordwise:2` → `simulator/Optimization/archive/-swordwise:2`

Restent en place : `Gauntlet/` (decks réutilisables), `Regression/`, `Optimization/tools/`, et dans chaque projet `BEST.txt` + les notes `.md`.

## Suggestions de suppression (non faites)

- `simulator/Optimization/archive/-swordwise:2` : fichier créé par erreur (un argument `-swordwise:2` de `deck.py` pris pour un nom de fichier) ; c'est une decklist intermédiaire sans valeur.
- `simulator/Optimization/tools/__pycache__/` : cache Python généré (désormais ignoré par `.gitignore`).
- `simulator/Optimization/archive/maelstrom40/{batch.sh,eval.sh,deck.py}` : anciennes copies des outils de `tools/`, cassées depuis le déplacement.
- `simulator/Optimization/archive/*/out/` et `archive/maelstrom40/blk/out*/` (~5 Mo avec le reste de l'archive) : rapports bruts, reproductibles avec `tools/eval.sh` à graine 42 (à condition de garder les variantes `v/`).

## À savoir pour la fusion

Un autre agent lance des simulations dans le dossier principal (`/Users/jordan/Developer/CyberpunkTcgDeckMaker`) : s'il écrit dans `simulator/Optimization/<projet>/v`, `out/` ou `results.tsv`, ces nouveaux fichiers apparaîtront à l'ancien emplacement après fusion ; il suffira de les déplacer dans `archive/<projet>/` (ou de les laisser, `batch.sh` les y recrée).

## Rangement des decks par couleurs des Légendes (28/11/2026)

Aucun commit. `simulator/Gauntlet/` n'existe plus ; tous les decks sont dans `simulator/Decks/<CODE>/` (index `simulator/Decks/README.md`). `simulator/Regression/decks/` est inchangé. Une ligne `# Source:` a été ajoutée sous `# Name:` dans chaque deck déplacé (le reste du fichier est identique).

### Doublons exacts supprimés (même Légendes, même liste)

| Supprimé | Gardé (identique) | Effet |
|---|---|---|
| `simulator/Gauntlet/Own_Green_Panam.txt` | `simulator/Decks/GGR/Green_Panam_Best.txt` (ex `Optimization/green/BEST.txt`, source final) | sort du gauntlet (les finaux en sont exclus) |
| `simulator/Gauntlet/Own_Netrunner_Blue.txt` | `simulator/Decks/BBR/Netrunner_Best.txt` (ex `Optimization/netrunner/BEST.txt`, source final) | sort du gauntlet (les finaux en sont exclus) |

Gauntlet : 118 adversaires au lieu de 120. Sur USER_FINAL (`--games 20 --seed 42 --block-lookahead on`), les 118 duels communs donnent exactement les mêmes win rates ; le global passe de 81,3 % à 81,7 % uniquement à cause des deux doublons retirés (55 % et 60 %).

### Autres changements

- `simulator/Optimization/maelstrom40/USER_SIDEBOARD.txt` → `simulator/Decks/YYR/Maelstrom_Gear_Final.sideboard` (extension changée pour ne pas être lue comme un deck).
- Nouveau `simulator/Optimization/tools/gauntlet.sh` (liste des adversaires) ; `eval.sh` l'utilise (il inclut donc maintenant aussi les anciens `recent/`) ; `arch.py` lit `Decks/*/*.txt` et affiche le WR par code.
- Simulapp : `project.pbxproj` embarque `simulator/Decks` et `simulator/Regression` (au lieu de `Gauntlet`, `Regression/decks`, `Optimization/{maelstrom40,green,netrunner}`) ; `DeckLibrary`, `DeckEntry` (`# Source:`), `DeckPickerView`, `DeckSelectionSection` mis à jour.
- Documentation : `simulator/README.md`, `simulator/Optimization/README.md`, notes `NOTES.md` / `USER_REPORT.md` (chemin des decks finaux), `README.md`, `Simulapp/README.md`, `Simulapp/SUMMARY.md`.

### Déplacements

| Avant | Après | Source |
|---|---|---|
| `simulator/Gauntlet/Maelstrom_Gear_Rush_Meredith_C.txt` | `simulator/Decks/YYR/Maelstrom_Gear_Rush_Meredith_C.txt` | meta |
| `simulator/Gauntlet/Meta1_DumDum_RiverWard_Royce_RYY.txt` | `simulator/Decks/YYR/Meta1_DumDum_RiverWard_Royce.txt` | meta |
| `simulator/Gauntlet/Meta2_Alt_Hanako_Jackie_BBG.txt` | `simulator/Decks/BBG/Meta2_Alt_Hanako_Jackie.txt` | meta |
| `simulator/Gauntlet/Meta3_Goro_Saburo_Yorinobu_GGR.txt` | `simulator/Decks/GGR/Meta3_Goro_Saburo_Yorinobu.txt` | meta |
| `simulator/Gauntlet/community/C01_Hanako_Control.txt` | `simulator/Decks/BBG/C01_Hanako_Control.txt` | community |
| `simulator/Gauntlet/community/C02_Braindancing_on_the_Ceiling.txt` | `simulator/Decks/RRG/C02_Braindancing_on_the_Ceiling.txt` | community |
| `simulator/Gauntlet/community/C03_Heeeere_s_Johnny.txt` | `simulator/Decks/YYR/C03_Heeeere_s_Johnny.txt` | community |
| `simulator/Gauntlet/community/C04_Red_Green_Tempo.txt` | `simulator/Decks/RRG/C04_Red_Green_Tempo.txt` | community |
| `simulator/Gauntlet/community/C05_RareTotem_s_YYR_Deck_11_13_26_Showdown_W.txt` | `simulator/Decks/YYR/C05_RareTotem_s_YYR_Deck_11_13_26_Showdown_W.txt` | community |
| `simulator/Gauntlet/community/C06_Panam_Panam_Panam.txt` | `simulator/Decks/GGR/C06_Panam_Panam_Panam.txt` | community |
| `simulator/Gauntlet/community/C07_Chrome_Dome.txt` | `simulator/Decks/YYR/C07_Chrome_Dome.txt` | community |
| `simulator/Gauntlet/community/C08_BRAINDANCE_BRUTALITY_RECONSTRUCTED.txt` | `simulator/Decks/BBR/C08_BRAINDANCE_BRUTALITY_RECONSTRUCTED.txt` | community |
| `simulator/Gauntlet/community/C09_Ctrl_ALT_Del_v_9.txt` | `simulator/Decks/BBG/C09_Ctrl_ALT_Del_v_9.txt` | community |
| `simulator/Gauntlet/community/C10_Some_Decks_are_more_equal_than_others.txt` | `simulator/Decks/GGR/C10_Some_Decks_are_more_equal_than_others.txt` | community |
| `simulator/Gauntlet/community/C11_River_s_Closet.txt` | `simulator/Decks/YYR/C11_River_s_Closet.txt` | community |
| `simulator/Gauntlet/community/C12_Triple_B_Mox_Runners.txt` | `simulator/Decks/BBB/C12_Triple_B_Mox_Runners.txt` | community |
| `simulator/Gauntlet/community/C13_Placide_Ramp_YYB.txt` | `simulator/Decks/YYB/C13_Placide_Ramp.txt` | community |
| `simulator/Gauntlet/community/C14_Afterlife.txt` | `simulator/Decks/GGB/C14_Afterlife.txt` | community |
| `simulator/Gauntlet/community/C15_V_and_his_two_boyfriends.txt` | `simulator/Decks/RRY/C15_V_and_his_two_boyfriends.txt` | community |
| `simulator/Gauntlet/community/C16_Chrome_Armageddon_Sapiens_modded.txt` | `simulator/Decks/RRY/C16_Chrome_Armageddon_Sapiens_modded.txt` | community |
| `simulator/Gauntlet/community/C17_Force_Playing_Sasha.txt` | `simulator/Decks/GGB/C17_Force_Playing_Sasha.txt` | community |
| `simulator/Gauntlet/community/C18_YYY_Relic.txt` | `simulator/Decks/YYY/C18_YYY_Relic.txt` | community |
| `simulator/Gauntlet/community/C19_BBR_Braindancing.txt` | `simulator/Decks/BBR/C19_BBR_Braindancing.txt` | community |
| `simulator/Gauntlet/community/C20_RGB_1.txt` | `simulator/Decks/RBG/C20_RGB_1.txt` | community |
| `simulator/Gauntlet/community/C21_m3tal_ov3r_m3at.txt` | `simulator/Decks/YYY/C21_m3tal_ov3r_m3at.txt` | community |
| `simulator/Gauntlet/community/C22_Arasaka_Domination_Adam_Smasher.txt` | `simulator/Decks/GGR/C22_Arasaka_Domination_Adam_Smasher.txt` | community |
| `simulator/Gauntlet/community/C23_YYB_Solos_and_Gear.txt` | `simulator/Decks/YYB/C23_YYB_Solos_and_Gear.txt` | community |
| `simulator/Gauntlet/community/C24_TTO_Turbo.txt` | `simulator/Decks/RRY/C24_TTO_Turbo.txt` | community |
| `simulator/Gauntlet/community/C25_Rainbow_TT_Turbo.txt` | `simulator/Decks/YRB/C25_Rainbow_TT_Turbo.txt` | community |
| `simulator/Gauntlet/community/C26_YYR_RRR.txt` | `simulator/Decks/YYR/C26_YYR.txt` | community |
| `simulator/Gauntlet/community/C27_The_Grand_Finale.txt` | `simulator/Decks/YYR/C27_The_Grand_Finale.txt` | community |
| `simulator/Gauntlet/community/C28_Never_fade_away.txt` | `simulator/Decks/YYR/C28_Never_fade_away.txt` | community |
| `simulator/Gauntlet/community/C29_From_the_ashes.txt` | `simulator/Decks/YYG/C29_From_the_ashes.txt` | community |
| `simulator/Gauntlet/community/C30_Relic_Bomb.txt` | `simulator/Decks/YYB/C30_Relic_Bomb.txt` | community |
| `simulator/Gauntlet/community/C31_X0TCG_RYY.txt` | `simulator/Decks/YYR/C31_X0TCG.txt` | community |
| `simulator/Gauntlet/community/C32_Mono_Blue_Control.txt` | `simulator/Decks/BBB/C32_Mono_Blue_Control.txt` | community |
| `simulator/Gauntlet/community/C33_RareTotem_s_RGB.txt` | `simulator/Decks/RBG/C33_RareTotem_s.txt` | community |
| `simulator/Gauntlet/community/C34_RRBraindance.txt` | `simulator/Decks/RRB/C34_RRBraindance.txt` | community |
| `simulator/Gauntlet/community/C35_Sasha_s_Promise.txt` | `simulator/Decks/YYB/C35_Sasha_s_Promise.txt` | community |
| `simulator/Gauntlet/community/C36_BBRaindance_Snapquester_FIXED.txt` | `simulator/Decks/BBR/C36_BBRaindance_Snapquester_FIXED.txt` | community |
| `simulator/Gauntlet/community/C37_Queens_of_the_Afterlife.txt` | `simulator/Decks/BBY/C37_Queens_of_the_Afterlife.txt` | community |
| `simulator/Gauntlet/community/C38_Arasaka_Daemon.txt` | `simulator/Decks/GGR/C38_Arasaka_Daemon.txt` | community |
| `simulator/Gauntlet/community/C39_YYR_TTO.txt` | `simulator/Decks/YYR/C39_YYR_TTO.txt` | community |
| `simulator/Gauntlet/community/C40_Gonk_to_Riches.txt` | `simulator/Decks/BBG/C40_Gonk_to_Riches.txt` | community |
| `simulator/Gauntlet/recent/R01_BBG_Ver_1_3.txt` | `simulator/Decks/BBG/R01_BBG_Ver_1_3.txt` | recent |
| `simulator/Gauntlet/recent/R02_New_Deck.txt` | `simulator/Decks/RRG/R02_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R03_RRY_Gear_Head.txt` | `simulator/Decks/RRY/R03_RRY_Gear_Head.txt` | recent |
| `simulator/Gauntlet/recent/R04_RGB_Evelyn.txt` | `simulator/Decks/RBG/R04_RGB_Evelyn.txt` | recent |
| `simulator/Gauntlet/recent/R05_Medic.txt` | `simulator/Decks/YYG/R05_Medic.txt` | recent |
| `simulator/Gauntlet/recent/R06_Sals_Pals.txt` | `simulator/Decks/YYG/R06_Sals_Pals.txt` | recent |
| `simulator/Gauntlet/recent/R07_New_Deck.txt` | `simulator/Decks/YYY/R07_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R08_RRB_Aggro_Stall.txt` | `simulator/Decks/RRB/R08_RRB_Aggro_Stall.txt` | recent |
| `simulator/Gauntlet/recent/R09_Johnny_Goes_Wild.txt` | `simulator/Decks/GGR/R09_Johnny_Goes_Wild.txt` | recent |
| `simulator/Gauntlet/recent/R10_Mono_Green.txt` | `simulator/Decks/GGG/R10_Mono_Green.txt` | recent |
| `simulator/Gauntlet/recent/R11_m3tal_ov3r_m3at.txt` | `simulator/Decks/YYY/R11_m3tal_ov3r_m3at.txt` | recent |
| `simulator/Gauntlet/recent/R12_New_Deck.txt` | `simulator/Decks/YYY/R12_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R13_villain_manifesto_pdf.txt` | `simulator/Decks/BBB/R13_villain_manifesto_pdf.txt` | recent |
| `simulator/Gauntlet/recent/R14_YYB_TEMPO_ON_GEARS.txt` | `simulator/Decks/YYB/R14_YYB_TEMPO_ON_GEARS.txt` | recent |
| `simulator/Gauntlet/recent/R15_h333r3_s_j0hnny.txt` | `simulator/Decks/YYR/R15_h333r3_s_j0hnny.txt` | recent |
| `simulator/Gauntlet/recent/R16_3mp3r0r_s_n3w_gr00v3.txt` | `simulator/Decks/RRG/R16_3mp3r0r_s_n3w_gr00v3.txt` | recent |
| `simulator/Gauntlet/recent/R17_V_and_his_two_boyfriends.txt` | `simulator/Decks/RRY/R17_V_and_his_two_boyfriends.txt` | recent |
| `simulator/Gauntlet/recent/R18_RRG_Midrange_Tempo.txt` | `simulator/Decks/RRG/R18_RRG_Midrange_Tempo.txt` | recent |
| `simulator/Gauntlet/recent/R19_New_Deck.txt` | `simulator/Decks/YYR/R19_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R20_Under_Pressure_Like_the_song.txt` | `simulator/Decks/YYR/R20_Under_Pressure_Like_the_song.txt` | recent |
| `simulator/Gauntlet/recent/R21_BBG_Alt.txt` | `simulator/Decks/BBG/R21_BBG_Alt.txt` | recent |
| `simulator/Gauntlet/recent/R22_R_R_Y_ShowDown.txt` | `simulator/Decks/RRY/R22_R_R_Y_ShowDown.txt` | recent |
| `simulator/Gauntlet/recent/R23_New_Deck.txt` | `simulator/Decks/RRG/R23_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R24_New_Deck.txt` | `simulator/Decks/BBR/R24_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R25_Mono_Yellow.txt` | `simulator/Decks/YYY/R25_Mono_Yellow.txt` | recent |
| `simulator/Gauntlet/recent/R26_Arasaka_Kamikazes.txt` | `simulator/Decks/GGR/R26_Arasaka_Kamikazes.txt` | recent |
| `simulator/Gauntlet/recent/R27_RRV.txt` | `simulator/Decks/YYR/R27_RRV.txt` | recent |
| `simulator/Gauntlet/recent/R28_Why_are_you_Green.txt` | `simulator/Decks/GGR/R28_Why_are_you_Green.txt` | recent |
| `simulator/Gauntlet/recent/R29_Control.txt` | `simulator/Decks/BBG/R29_Control.txt` | recent |
| `simulator/Gauntlet/recent/R30_BBG_Control_Alt_Canc.txt` | `simulator/Decks/BBG/R30_BBG_Control_Alt_Canc.txt` | recent |
| `simulator/Gauntlet/recent/R31_Rock_A_Combo.txt` | `simulator/Decks/YRG/R31_Rock_A_Combo.txt` | recent |
| `simulator/Gauntlet/recent/R32_RRG_Padre_n_Friends.txt` | `simulator/Decks/RRG/R32_RRG_Padre_n_Friends.txt` | recent |
| `simulator/Gauntlet/recent/R33_RGB_LED_RAM_Deck.txt` | `simulator/Decks/RBG/R33_RGB_LED_RAM_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R34_Smasher_2_0.txt` | `simulator/Decks/YYY/R34_Smasher_2_0.txt` | recent |
| `simulator/Gauntlet/recent/R35_Tarot_Reading_Tuesdays.txt` | `simulator/Decks/GGB/R35_Tarot_Reading_Tuesdays.txt` | recent |
| `simulator/Gauntlet/recent/R36_s1m1c_valu3.txt` | `simulator/Decks/GGB/R36_s1m1c_valu3.txt` | recent |
| `simulator/Gauntlet/recent/R37_YYB_Go_Solo_V_Rogue.txt` | `simulator/Decks/YYB/R37_YYB_Go_Solo_V_Rogue.txt` | recent |
| `simulator/Gauntlet/recent/R38_R_G_Assault.txt` | `simulator/Decks/GGR/R38_R_G_Assault.txt` | recent |
| `simulator/Gauntlet/recent/R39_New_Deck.txt` | `simulator/Decks/YYB/R39_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R40_Blocker_Program_Spam.txt` | `simulator/Decks/BBG/R40_Blocker_Program_Spam.txt` | recent |
| `simulator/Gauntlet/recent/R41_YYR_swingin_fo_gigs.txt` | `simulator/Decks/YYR/R41_YYR_swingin_fo_gigs.txt` | recent |
| `simulator/Gauntlet/recent/R42_YYG_YOLO_Value.txt` | `simulator/Decks/YYG/R42_YYG_YOLO_Value.txt` | recent |
| `simulator/Gauntlet/recent/R43_New_Deck.txt` | `simulator/Decks/YRB/R43_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R44_GGB_Evelyn_Scam.txt` | `simulator/Decks/GGB/R44_GGB_Evelyn_Scam.txt` | recent |
| `simulator/Gauntlet/recent/R45_First_Time.txt` | `simulator/Decks/RRY/R45_First_Time.txt` | recent |
| `simulator/Gauntlet/recent/R46_Riders_on_the_Storm_V2.txt` | `simulator/Decks/GGR/R46_Riders_on_the_Storm_V2.txt` | recent |
| `simulator/Gauntlet/recent/R47_New_Deck.txt` | `simulator/Decks/RRG/R47_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R48_Street_Gang_Hustle.txt` | `simulator/Decks/RBG/R48_Street_Gang_Hustle.txt` | recent |
| `simulator/Gauntlet/recent/R49_Alt_Judy_cycle_deck.txt` | `simulator/Decks/BBY/R49_Alt_Judy_cycle_deck.txt` | recent |
| `simulator/Gauntlet/recent/R50_Chooms_To_The_End.txt` | `simulator/Decks/GGB/R50_Chooms_To_The_End.txt` | recent |
| `simulator/Gauntlet/recent/R51_Ghost_in_the_Shell.txt` | `simulator/Decks/BBB/R51_Ghost_in_the_Shell.txt` | recent |
| `simulator/Gauntlet/recent/R52_New_Deck.txt` | `simulator/Decks/BBG/R52_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R53_YYR_Rogue_Showcase.txt` | `simulator/Decks/YYR/R53_YYR_Rogue_Showcase.txt` | recent |
| `simulator/Gauntlet/recent/R54_Pair_Together.txt` | `simulator/Decks/YYG/R54_Pair_Together.txt` | recent |
| `simulator/Gauntlet/recent/R55_V_s_Last_Score.txt` | `simulator/Decks/YYB/R55_V_s_Last_Score.txt` | recent |
| `simulator/Gauntlet/recent/R56_New_Deck.txt` | `simulator/Decks/GGR/R56_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R57_New_Deck.txt` | `simulator/Decks/YYY/R57_New_Deck.txt` | recent |
| `simulator/Gauntlet/recent/R58_Gordon_Maelstrom.txt` | `simulator/Decks/YYR/R58_Gordon_Maelstrom.txt` | recent |
| `simulator/Gauntlet/recent/R59_YYR_I_am_not_allowed_to_play_with_V.txt` | `simulator/Decks/YYR/R59_YYR_I_am_not_allowed_to_play_with_V.txt` | recent |
| `simulator/Gauntlet/recent/R60_Gear.txt` | `simulator/Decks/YYR/R60_Gear.txt` | recent |
| `simulator/Gauntlet/recent/R61_YYR_Maelstrom_Cyberpsychos.txt` | `simulator/Decks/YYR/R61_YYR_Maelstrom_Cyberpsychos.txt` | recent |
| `simulator/Gauntlet/recent/R62_GGR_Saka_Ninjas.txt` | `simulator/Decks/GGR/R62_GGR_Saka_Ninjas.txt` | recent |
| `simulator/Gauntlet/recent/R63_YYB_Hand_Control_GO_Solo.txt` | `simulator/Decks/YYB/R63_YYB_Hand_Control_GO_Solo.txt` | recent |
| `simulator/Gauntlet/recent/R64_FALSE_IDOL.txt` | `simulator/Decks/YYY/R64_FALSE_IDOL.txt` | recent |
| `simulator/Gauntlet/recent/R65_BGR.txt` | `simulator/Decks/RBG/R65.txt` | recent |
| `simulator/Gauntlet/recent/R66_Smashin_Smasher.txt` | `simulator/Decks/YYY/R66_Smashin_Smasher.txt` | recent |
| `simulator/Gauntlet/recent/R67_Chrome_Junkie.txt` | `simulator/Decks/RRY/R67_Chrome_Junkie.txt` | recent |
| `simulator/Gauntlet/recent/R68_Lets_drive.txt` | `simulator/Decks/YBG/R68_Lets_drive.txt` | recent |
| `simulator/Gauntlet/recent/R69_UUG.txt` | `simulator/Decks/BBG/R69_UUG.txt` | recent |
| `simulator/Gauntlet/recent/R70_BBG_Corpo_Tempo.txt` | `simulator/Decks/BBG/R70_BBG_Corpo_Tempo.txt` | recent |
| `simulator/Gauntlet/recent/R71_YYG.txt` | `simulator/Decks/YYG/R71.txt` | recent |
| `simulator/Gauntlet/recent/R72_bbg_hybrid.txt` | `simulator/Decks/BBG/R72_bbg_hybrid.txt` | recent |
| `simulator/Gauntlet/recent/R73_YBY_Edge_Runner_Vol_1.txt` | `simulator/Decks/YYB/R73_YBY_Edge_Runner_Vol_1.txt` | recent |
| `simulator/Gauntlet/recent/R74_Blue_smasher.txt` | `simulator/Decks/BBR/R74_Blue_smasher.txt` | recent |
| `simulator/Optimization/maelstrom40/USER_FINAL.txt` | `simulator/Decks/YYR/Maelstrom_Gear_Final.txt` | final |
| `simulator/Optimization/maelstrom40/BEST.txt` | `simulator/Decks/YYR/Maelstrom_Gear_Rush_Best.txt` | final |
| `simulator/Optimization/maelstrom40/USER_bestgear.txt` | `simulator/Decks/YYR/Best_Gear_DumDum_Royce.txt` | final |
| `simulator/Optimization/green/BEST.txt` | `simulator/Decks/GGR/Green_Panam_Best.txt` | final |
| `simulator/Optimization/netrunner/BEST.txt` | `simulator/Decks/BBR/Netrunner_Best.txt` | final |

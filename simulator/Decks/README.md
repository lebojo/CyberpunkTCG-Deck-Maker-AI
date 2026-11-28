# Decks

Tous les decks, rangés par code couleur des 3 Légendes (`<CODE>/<Nom>.txt`) : une lettre par Légende, Y (Yellow), R (Red), B (Blue), G (Green), la couleur la plus représentée d'abord, égalité départagée Y > R > B > G. La couleur vient de `cards.json`.

Chaque fichier porte une ligne `# Source:` : `meta`, `community` (C01…), `recent` (R01…), `own` ou `final`.

**Gauntlet** : tous les decks de ce dossier sauf ceux marqués `# Source: final` (et sauf le deck testé). Liste : `../Optimization/tools/gauntlet.sh [deck testé]`. Exemple :

```sh
cd simulator
.build/release/DeckSim Decks/YYR/Maelstrom_Gear_Final.txt $(Optimization/tools/gauntlet.sh Decks/YYR/Maelstrom_Gear_Final.txt) --gauntlet --games 100 --seed 42
```

`Regression/decks/` reste à part (référence figée). `YYR/Maelstrom_Gear_Final.sideboard` est le sideboard de `YYR/Maelstrom_Gear_Final.txt` (extension différente pour ne pas être lu comme un deck).

## Decks finaux

| Code | Deck | Légendes | Win rate connu (gauntlet, voir `../Optimization/`) |
|---|---|---|---|
| BBR | [`BBR/Netrunner_Best.txt`](BBR/Netrunner_Best.txt) — Netrunner BEST (n47) | Wakako Okada — Peace and Harmony / Lucyna Kushinada — Fresh Beginnings / Dexter DeShawn — Off the Grid | 68,9 % ± 0,8 % |
| GGR | [`GGR/Green_Panam_Best.txt`](GGR/Green_Panam_Best.txt) — Green BEST (Panam Jackie Dexter aggro) | Dexter DeShawn — Off the Grid / Panam Palmer — Nomad Cavalry / Jackie Welles — Mama's Favorite | 80,2 % ± 0,7 % |
| YYR | [`YYR/Best_Gear_DumDum_Royce.txt`](YYR/Best_Gear_DumDum_Royce.txt) — Best Gear (joueur) | Dum Dum — Maelstrom Triggerman / Royce — Psycho on the Edge / Viktor Vektor — Sit Down and Relax | 65,9 % / 64,6 % (120 decks, 300 parties, seeds 42 / 7, blocages anticipés) |
| YYR | [`YYR/Maelstrom_Gear_Final.txt`](YYR/Maelstrom_Gear_Final.txt) — Maelstrom Gear (user final, R01) | Kerry Eurodyne — Axe, Attitude, Audience / Johnny Silverhand — Rocking Renegade / Viktor Vektor — Sit Down and Relax | 78,1 % / 77,6 % (120 decks, 300 parties, seeds 42 / 7, blocages anticipés) |
| YYR | [`YYR/Maelstrom_Gear_Rush_Best.txt`](YYR/Maelstrom_Gear_Rush_Best.txt) — Maelstrom Gear Rush (BEST, ze4) | Viktor Vektor — Sit Down and Relax / Kerry Eurodyne — Axe, Attitude, Audience / Johnny Silverhand — Rocking Renegade | 83,4 % ± 0,6 % (46 decks, 300 parties, seed 42) ; 81,7 % / 80,5 % sur 120 decks avec blocages anticipés |

## Nombre de decks par code

| Code | Decks | dont finaux |
|---|---|---|
| YYR | 24 | 3 |
| BBG | 13 | 0 |
| GGR | 13 | 1 |
| YYB | 10 | 0 |
| YYY | 10 | 0 |
| RRG | 8 | 0 |
| RRY | 8 | 0 |
| BBR | 6 | 1 |
| GGB | 6 | 0 |
| RBG | 6 | 0 |
| YYG | 6 | 0 |
| BBB | 4 | 0 |
| BBY | 2 | 0 |
| RRB | 2 | 0 |
| YRB | 2 | 0 |
| GGG | 1 | 0 |
| YBG | 1 | 0 |
| YRG | 1 | 0 |
| **Total** | **123** | 5 |

## Tous les decks

| Code | Deck | Source | Légendes |
|---|---|---|---|
| BBB | [`C12_Triple_B_Mox_Runners.txt`](BBB/C12_Triple_B_Mox_Runners.txt) — C12 Triple B - Mox Runners | community | Alt Cunningham — Soulkiller Architect / Judy Álvarez — Braindance Maestro / Sasha Yakovleva — Won't Let You Down |
| BBB | [`C32_Mono_Blue_Control.txt`](BBB/C32_Mono_Blue_Control.txt) — C32 Mono Blue Control | community | Alt Cunningham — Soulkiller Architect / Jackie Welles — Pour One Out For Me / Judy Álvarez — Braindance Maestro |
| BBB | [`R13_villain_manifesto_pdf.txt`](BBB/R13_villain_manifesto_pdf.txt) — R13 villain_manifesto.pdf | recent | Alt Cunningham — Soulkiller Architect / Jackie Welles — Pour One Out For Me / Judy Álvarez — Braindance Maestro |
| BBB | [`R51_Ghost_in_the_Shell.txt`](BBB/R51_Ghost_in_the_Shell.txt) — R51 Ghost in the Shell | recent | Judy Álvarez — Braindance Maestro / Sasha Yakovleva — Won't Let You Down / V — Corporate Exile |
| BBG | [`C01_Hanako_Control.txt`](BBG/C01_Hanako_Control.txt) — C01 Hanako Control | community | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBG | [`C09_Ctrl_ALT_Del_v_9.txt`](BBG/C09_Ctrl_ALT_Del_v_9.txt) — C09 Ctrl ALT Del v.9 | community | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBG | [`C40_Gonk_to_Riches.txt`](BBG/C40_Gonk_to_Riches.txt) — C40 Gonk to Riches | community | Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me / Judy Álvarez — Braindance Maestro |
| BBG | [`Meta2_Alt_Hanako_Jackie.txt`](BBG/Meta2_Alt_Hanako_Jackie.txt) — Meta2 Alt Hanako Jackie BBG | meta | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBG | [`R01_BBG_Ver_1_3.txt`](BBG/R01_BBG_Ver_1_3.txt) — R01 BBG Ver 1.3 | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBG | [`R21_BBG_Alt.txt`](BBG/R21_BBG_Alt.txt) — R21 BBG Alt | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBG | [`R29_Control.txt`](BBG/R29_Control.txt) — R29 Control | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBG | [`R30_BBG_Control_Alt_Canc.txt`](BBG/R30_BBG_Control_Alt_Canc.txt) — R30 BBG - Control Alt "Canc" | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBG | [`R40_Blocker_Program_Spam.txt`](BBG/R40_Blocker_Program_Spam.txt) — R40 Blocker Program Spam | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Judy Álvarez — Braindance Maestro |
| BBG | [`R52_New_Deck.txt`](BBG/R52_New_Deck.txt) — R52 New Deck | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBG | [`R69_UUG.txt`](BBG/R69_UUG.txt) — R69 UUG | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Wakako Okada — Peace and Harmony |
| BBG | [`R70_BBG_Corpo_Tempo.txt`](BBG/R70_BBG_Corpo_Tempo.txt) — R70 BBG Corpo Tempo | recent | Evelyn Parker — Beautiful Enigma / Panam Palmer — Nomad Cavalry / V — Corporate Exile |
| BBG | [`R72_bbg_hybrid.txt`](BBG/R72_bbg_hybrid.txt) — R72 bbg hybrid | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Pour One Out For Me |
| BBR | [`Netrunner_Best.txt`](BBR/Netrunner_Best.txt) — Netrunner BEST (n47) | final | Wakako Okada — Peace and Harmony / Lucyna Kushinada — Fresh Beginnings / Dexter DeShawn — Off the Grid |
| BBR | [`C08_BRAINDANCE_BRUTALITY_RECONSTRUCTED.txt`](BBR/C08_BRAINDANCE_BRUTALITY_RECONSTRUCTED.txt) — C08 BRAINDANCE BRUTALITY (RECONSTRUCTED) | community | Jackie Welles — Pour One Out For Me / Judy Álvarez — Braindance Maestro / V — Streetkid |
| BBR | [`C19_BBR_Braindancing.txt`](BBR/C19_BBR_Braindancing.txt) — C19 BBR Braindancing | community | Alt Cunningham — Soulkiller Architect / Judy Álvarez — Braindance Maestro / V — Streetkid |
| BBR | [`C36_BBRaindance_Snapquester_FIXED.txt`](BBR/C36_BBRaindance_Snapquester_FIXED.txt) — C36 BBRaindance (Snapquester) *FIXED* | community | Jackie Welles — Pour One Out For Me / Wakako Okada — Peace and Harmony / V — Streetkid |
| BBR | [`R24_New_Deck.txt`](BBR/R24_New_Deck.txt) — R24 New Deck | recent | Alt Cunningham — Soulkiller Architect / Judy Álvarez — Braindance Maestro / V — Streetkid |
| BBR | [`R74_Blue_smasher.txt`](BBR/R74_Blue_smasher.txt) — R74 Blue smasher | recent | Alt Cunningham — Soulkiller Architect / Jackie Welles — Pour One Out For Me / Adam Smasher — Ender of Legends |
| BBY | [`C37_Queens_of_the_Afterlife.txt`](BBY/C37_Queens_of_the_Afterlife.txt) — C37 Queens of the Afterlife | community | Alt Cunningham — Soulkiller Architect / V — Corporate Exile / Rogue Amendiares — Preem Solo |
| BBY | [`R49_Alt_Judy_cycle_deck.txt`](BBY/R49_Alt_Judy_cycle_deck.txt) — R49 Alt, Judy cycle deck | recent | Alt Cunningham — Soulkiller Architect / Judy Álvarez — Braindance Maestro / Viktor Vektor — Sit Down and Relax |
| GGB | [`C14_Afterlife.txt`](GGB/C14_Afterlife.txt) — C14 Afterlife | community | Goro Takemura — Vengeful Bodyguard / Panam Palmer — Nomad Cavalry / V — Corporate Exile |
| GGB | [`C17_Force_Playing_Sasha.txt`](GGB/C17_Force_Playing_Sasha.txt) — C17 Force Playing Sasha | community | Panam Palmer — Nomad Cavalry / Sasha Yakovleva — Won't Let You Down / Jackie Welles — Mama's Favorite |
| GGB | [`R35_Tarot_Reading_Tuesdays.txt`](GGB/R35_Tarot_Reading_Tuesdays.txt) — R35 Tarot Reading Tuesdays | recent | Alt Cunningham — Soulkiller Architect / Goro Takemura — Vengeful Bodyguard / Jackie Welles — Mama's Favorite |
| GGB | [`R36_s1m1c_valu3.txt`](GGB/R36_s1m1c_valu3.txt) — R36 s1m1c_valu3\\ | recent | Alt Cunningham — Soulkiller Architect / Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Mama's Favorite |
| GGB | [`R44_GGB_Evelyn_Scam.txt`](GGB/R44_GGB_Evelyn_Scam.txt) — R44 GGB Evelyn Scam | recent | Evelyn Parker — Beautiful Enigma / Hanako Arasaka — Daughter of the Emperor / Panam Palmer — Nomad Cavalry |
| GGB | [`R50_Chooms_To_The_End.txt`](GGB/R50_Chooms_To_The_End.txt) — R50 Chooms To The End 🟩🟩🟦 | recent | Panam Palmer — Nomad Cavalry / V — Corporate Exile / Jackie Welles — Mama's Favorite |
| GGG | [`R10_Mono_Green.txt`](GGG/R10_Mono_Green.txt) — R10 Mono Green | recent | Hanako Arasaka — Daughter of the Emperor / Panam Palmer — Nomad Cavalry / Goro Takemura — Hands Unclean |
| GGR | [`Green_Panam_Best.txt`](GGR/Green_Panam_Best.txt) — Green BEST (Panam Jackie Dexter aggro) | final | Dexter DeShawn — Off the Grid / Panam Palmer — Nomad Cavalry / Jackie Welles — Mama's Favorite |
| GGR | [`C06_Panam_Panam_Panam.txt`](GGR/C06_Panam_Panam_Panam.txt) — C06 Panam Panam Panam | community | Dexter DeShawn — Off the Grid / Panam Palmer — Nomad Cavalry / Jackie Welles — Mama's Favorite |
| GGR | [`C10_Some_Decks_are_more_equal_than_others.txt`](GGR/C10_Some_Decks_are_more_equal_than_others.txt) — C10 Some Decks are more equal than others | community | Goro Takemura — Vengeful Bodyguard / Hanako Arasaka — Daughter of the Emperor / Adam Smasher — Ender of Legends |
| GGR | [`C22_Arasaka_Domination_Adam_Smasher.txt`](GGR/C22_Arasaka_Domination_Adam_Smasher.txt) — C22 Arasaka Domination - Adam Smasher | community | Hanako Arasaka — Daughter of the Emperor / Saburo Arasaka — Stubborn Patriarch / Adam Smasher — Ender of Legends |
| GGR | [`C38_Arasaka_Daemon.txt`](GGR/C38_Arasaka_Daemon.txt) — C38 Arasaka Daemon | community | Saburo Arasaka — Stubborn Patriarch / Goro Takemura — Hands Unclean / Adam Smasher — Ender of Legends |
| GGR | [`Meta3_Goro_Saburo_Yorinobu.txt`](GGR/Meta3_Goro_Saburo_Yorinobu.txt) — Meta3 Goro Saburo Yorinobu GGR | meta | Goro Takemura — Hands Unclean / Saburo Arasaka — Stubborn Patriarch / Yorinobu Arasaka — Embracing Destruction |
| GGR | [`R09_Johnny_Goes_Wild.txt`](GGR/R09_Johnny_Goes_Wild.txt) — R09 Johnny Goes Wild | recent | Johnny Silverhand — Rocking Renegade / Padre — Man of the Cross / Panam Palmer — Nomad Cavalry |
| GGR | [`R26_Arasaka_Kamikazes.txt`](GGR/R26_Arasaka_Kamikazes.txt) — R26 Arasaka Kamikazes | recent | Goro Takemura — Vengeful Bodyguard / Saburo Arasaka — Stubborn Patriarch / Adam Smasher — Ender of Legends |
| GGR | [`R28_Why_are_you_Green.txt`](GGR/R28_Why_are_you_Green.txt) — R28 Why are you Green? | recent | Dexter DeShawn — Off the Grid / Padre — Man of the Cross / Jackie Welles — Mama's Favorite |
| GGR | [`R38_R_G_Assault.txt`](GGR/R38_R_G_Assault.txt) — R38 R+G Assault | recent | Hanako Arasaka — Daughter of the Emperor / Jackie Welles — Mama's Favorite / Adam Smasher — Ender of Legends |
| GGR | [`R46_Riders_on_the_Storm_V2.txt`](GGR/R46_Riders_on_the_Storm_V2.txt) — R46 Riders on the Storm (V2) | recent | Hanako Arasaka — Daughter of the Emperor / Panam Palmer — Nomad Cavalry / Adam Smasher — Ender of Legends |
| GGR | [`R56_New_Deck.txt`](GGR/R56_New_Deck.txt) — R56 New Deck | recent | Hanako Arasaka — Daughter of the Emperor / Padre — Man of the Cross / Adam Smasher — Ender of Legends |
| GGR | [`R62_GGR_Saka_Ninjas.txt`](GGR/R62_GGR_Saka_Ninjas.txt) — R62 GGR Saka Ninjas | recent | Hanako Arasaka — Daughter of the Emperor / Yorinobu Arasaka — Embracing Destruction / Goro Takemura — Hands Unclean |
| RBG | [`C20_RGB_1.txt`](RBG/C20_RGB_1.txt) — C20 RGB #1 | community | Dexter DeShawn — Off the Grid / Padre — Man of the Cross / Wakako Okada — Peace and Harmony |
| RBG | [`C33_RareTotem_s.txt`](RBG/C33_RareTotem_s.txt) — C33 RareTotem's RGB | community | Dexter DeShawn — Off the Grid / Padre — Man of the Cross / Wakako Okada — Peace and Harmony |
| RBG | [`R04_RGB_Evelyn.txt`](RBG/R04_RGB_Evelyn.txt) — R04 RGB Evelyn | recent | Evelyn Parker — Beautiful Enigma / Hanako Arasaka — Daughter of the Emperor / Adam Smasher — Ender of Legends |
| RBG | [`R33_RGB_LED_RAM_Deck.txt`](RBG/R33_RGB_LED_RAM_Deck.txt) — R33 RGB LED RAM Deck | recent | Judy Álvarez — Braindance Maestro / Padre — Man of the Cross / V — Streetkid |
| RBG | [`R48_Street_Gang_Hustle.txt`](RBG/R48_Street_Gang_Hustle.txt) — R48 Street Gang Hustle | recent | Wakako Okada — Peace and Harmony / V — Streetkid / Jackie Welles — Mama's Favorite |
| RBG | [`R65.txt`](RBG/R65.txt) — R65 BGR | recent | Judy Álvarez — Braindance Maestro / Panam Palmer — Nomad Cavalry / Royce — Psycho on the Edge |
| RRB | [`C34_RRBraindance.txt`](RRB/C34_RRBraindance.txt) — C34 RRBraindance | community | Dexter DeShawn — Off the Grid / Judy Álvarez — Braindance Maestro / V — Streetkid |
| RRB | [`R08_RRB_Aggro_Stall.txt`](RRB/R08_RRB_Aggro_Stall.txt) — R08 RRB Aggro Stall | recent | Dexter DeShawn — Off the Grid / Evelyn Parker — Beautiful Enigma / V — Streetkid |
| RRG | [`C02_Braindancing_on_the_Ceiling.txt`](RRG/C02_Braindancing_on_the_Ceiling.txt) — C02 Braindancing on the Ceiling | community | Padre — Man of the Cross / V — Streetkid / Adam Smasher — Ender of Legends |
| RRG | [`C04_Red_Green_Tempo.txt`](RRG/C04_Red_Green_Tempo.txt) — C04 Red/Green Tempo | community | Padre — Man of the Cross / V — Streetkid / Adam Smasher — Ender of Legends |
| RRG | [`R02_New_Deck.txt`](RRG/R02_New_Deck.txt) — R02 New Deck | recent | Goro Takemura — Vengeful Bodyguard / Royce — Psycho on the Edge / Adam Smasher — Ender of Legends |
| RRG | [`R16_3mp3r0r_s_n3w_gr00v3.txt`](RRG/R16_3mp3r0r_s_n3w_gr00v3.txt) — R16 3mp3r0r’s_n3w_gr00v3\\ | recent | Saburo Arasaka — Stubborn Patriarch / V — Streetkid / Adam Smasher — Ender of Legends |
| RRG | [`R18_RRG_Midrange_Tempo.txt`](RRG/R18_RRG_Midrange_Tempo.txt) — R18 RRG Midrange Tempo | recent | Dexter DeShawn — Off the Grid / Goro Takemura — Vengeful Bodyguard / Royce — Psycho on the Edge |
| RRG | [`R23_New_Deck.txt`](RRG/R23_New_Deck.txt) — R23 New Deck | recent | Padre — Man of the Cross / V — Streetkid / Adam Smasher — Ender of Legends |
| RRG | [`R32_RRG_Padre_n_Friends.txt`](RRG/R32_RRG_Padre_n_Friends.txt) — R32 RRG - Padre n Friends | recent | Padre — Man of the Cross / V — Streetkid / Adam Smasher — Ender of Legends |
| RRG | [`R47_New_Deck.txt`](RRG/R47_New_Deck.txt) — R47 New Deck | recent | Panam Palmer — Nomad Cavalry / V — Streetkid / Royce — Psycho on the Edge |
| RRY | [`C15_V_and_his_two_boyfriends.txt`](RRY/C15_V_and_his_two_boyfriends.txt) — C15 V and his two boyfriends | community | Johnny Silverhand — Rocking Renegade / Kerry Eurodyne — Axe, Attitude, Audience / V — Streetkid |
| RRY | [`C16_Chrome_Armageddon_Sapiens_modded.txt`](RRY/C16_Chrome_Armageddon_Sapiens_modded.txt) — C16 Chrome Armageddon Sapiens modded | community | Dum Dum — Maelstrom Triggerman / V — Streetkid / Adam Smasher — Ender of Legends |
| RRY | [`C24_TTO_Turbo.txt`](RRY/C24_TTO_Turbo.txt) — C24 TTO Turbo | community | Johnny Silverhand — Rocking Renegade / Muamar Reyes — El Capitán / V — Streetkid |
| RRY | [`R03_RRY_Gear_Head.txt`](RRY/R03_RRY_Gear_Head.txt) — R03 RRY Gear Head | recent | Dexter DeShawn — Off the Grid / Viktor Vektor — Sit Down and Relax / Royce — Psycho on the Edge |
| RRY | [`R17_V_and_his_two_boyfriends.txt`](RRY/R17_V_and_his_two_boyfriends.txt) — R17 V and his two boyfriends | recent | Johnny Silverhand — Rocking Renegade / Kerry Eurodyne — Axe, Attitude, Audience / V — Streetkid |
| RRY | [`R22_R_R_Y_ShowDown.txt`](RRY/R22_R_R_Y_ShowDown.txt) — R22 R.R.Y. ShowDown | recent | Dexter DeShawn — Off the Grid / Muamar Reyes — El Capitán / V — Streetkid |
| RRY | [`R45_First_Time.txt`](RRY/R45_First_Time.txt) — R45 First Time? | recent | Muamar Reyes — El Capitán / Royce — Psycho on the Edge / Adam Smasher — Ender of Legends |
| RRY | [`R67_Chrome_Junkie.txt`](RRY/R67_Chrome_Junkie.txt) — R67 Chrome Junkie | recent | Dexter DeShawn — Off the Grid / River Ward — Detective on the Hunt / V — Streetkid |
| YBG | [`R68_Lets_drive.txt`](YBG/R68_Lets_drive.txt) — R68 Lets drive | recent | Muamar Reyes — El Capitán / V — Corporate Exile / Jackie Welles — Mama's Favorite |
| YRB | [`C25_Rainbow_TT_Turbo.txt`](YRB/C25_Rainbow_TT_Turbo.txt) — C25 Rainbow TT Turbo | community | Judy Álvarez — Braindance Maestro / Muamar Reyes — El Capitán / V — Streetkid |
| YRB | [`R43_New_Deck.txt`](YRB/R43_New_Deck.txt) — R43 New Deck | recent | Johnny Silverhand — Rocking Renegade / Kerry Eurodyne — Axe, Attitude, Audience / Sasha Yakovleva — Won't Let You Down |
| YRG | [`R31_Rock_A_Combo.txt`](YRG/R31_Rock_A_Combo.txt) — R31 Rock A Combo | recent | Johnny Silverhand — Rocking Renegade / Panam Palmer — Nomad Cavalry / River Ward — Detective on the Hunt |
| YYB | [`C13_Placide_Ramp.txt`](YYB/C13_Placide_Ramp.txt) — C13 Placide Ramp YYB | community | Alt Cunningham — Soulkiller Architect / Muamar Reyes — El Capitán / River Ward — Detective on the Hunt |
| YYB | [`C23_YYB_Solos_and_Gear.txt`](YYB/C23_YYB_Solos_and_Gear.txt) — C23 YYB Solos and Gear | community | River Ward — Detective on the Hunt / V — Corporate Exile / Rogue Amendiares — Preem Solo |
| YYB | [`C30_Relic_Bomb.txt`](YYB/C30_Relic_Bomb.txt) — C30 Relic Bomb 🟡🟡🔵 | community | Alt Cunningham — Soulkiller Architect / Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt |
| YYB | [`C35_Sasha_s_Promise.txt`](YYB/C35_Sasha_s_Promise.txt) — C35 Sasha's Promise | community | River Ward — Detective on the Hunt / Sasha Yakovleva — Won't Let You Down / Rogue Amendiares — Preem Solo |
| YYB | [`R14_YYB_TEMPO_ON_GEARS.txt`](YYB/R14_YYB_TEMPO_ON_GEARS.txt) — R14 YYB TEMPO ON GEARS | recent | River Ward — Detective on the Hunt / V — Corporate Exile / Rogue Amendiares — Preem Solo |
| YYB | [`R37_YYB_Go_Solo_V_Rogue.txt`](YYB/R37_YYB_Go_Solo_V_Rogue.txt) — R37 YYB Go Solo V + Rogue | recent | Dum Dum — Maelstrom Triggerman / V — Corporate Exile / Rogue Amendiares — Preem Solo |
| YYB | [`R39_New_Deck.txt`](YYB/R39_New_Deck.txt) — R39 New Deck | recent | River Ward — Detective on the Hunt / V — Corporate Exile / Rogue Amendiares — Preem Solo |
| YYB | [`R55_V_s_Last_Score.txt`](YYB/R55_V_s_Last_Score.txt) — R55 V's Last Score | recent | Muamar Reyes — El Capitán / Viktor Vektor — Sit Down and Relax / V — Corporate Exile |
| YYB | [`R63_YYB_Hand_Control_GO_Solo.txt`](YYB/R63_YYB_Hand_Control_GO_Solo.txt) — R63 YYB Hand Control GO Solo | recent | River Ward — Detective on the Hunt / V — Corporate Exile / Rogue Amendiares — Preem Solo |
| YYB | [`R73_YBY_Edge_Runner_Vol_1.txt`](YYB/R73_YBY_Edge_Runner_Vol_1.txt) — R73 YBY Edge Runner Vol. 1 | recent | River Ward — Detective on the Hunt / Sasha Yakovleva — Won't Let You Down / Rogue Amendiares — Preem Solo |
| YYG | [`C29_From_the_ashes.txt`](YYG/C29_From_the_ashes.txt) — C29 From the ashes | community | Panam Palmer — Nomad Cavalry / River Ward — Detective on the Hunt / Rogue Amendiares — Preem Solo |
| YYG | [`R05_Medic.txt`](YYG/R05_Medic.txt) — R05 Medic! | recent | Dum Dum — Maelstrom Triggerman / Panam Palmer — Nomad Cavalry / Viktor Vektor — Sit Down and Relax |
| YYG | [`R06_Sals_Pals.txt`](YYG/R06_Sals_Pals.txt) — R06 Sals Pals | recent | Goro Takemura — Vengeful Bodyguard / River Ward — Detective on the Hunt / Rogue Amendiares — Preem Solo |
| YYG | [`R42_YYG_YOLO_Value.txt`](YYG/R42_YYG_YOLO_Value.txt) — R42 YYG YOLO Value | recent | Hanako Arasaka — Daughter of the Emperor / Kerry Eurodyne — Axe, Attitude, Audience / River Ward — Detective on the Hunt |
| YYG | [`R54_Pair_Together.txt`](YYG/R54_Pair_Together.txt) — R54 Pair Together 🟨🟨🟩 | recent | River Ward — Detective on the Hunt / Jackie Welles — Mama's Favorite / Rogue Amendiares — Preem Solo |
| YYG | [`R71.txt`](YYG/R71.txt) — R71 YYG | recent | Hanako Arasaka — Daughter of the Emperor / Kerry Eurodyne — Axe, Attitude, Audience / River Ward — Detective on the Hunt |
| YYR | [`Best_Gear_DumDum_Royce.txt`](YYR/Best_Gear_DumDum_Royce.txt) — Best Gear (joueur) | final | Dum Dum — Maelstrom Triggerman / Royce — Psycho on the Edge / Viktor Vektor — Sit Down and Relax |
| YYR | [`Maelstrom_Gear_Final.txt`](YYR/Maelstrom_Gear_Final.txt) — Maelstrom Gear (user final, R01) | final | Kerry Eurodyne — Axe, Attitude, Audience / Johnny Silverhand — Rocking Renegade / Viktor Vektor — Sit Down and Relax |
| YYR | [`Maelstrom_Gear_Rush_Best.txt`](YYR/Maelstrom_Gear_Rush_Best.txt) — Maelstrom Gear Rush (BEST, ze4) | final | Viktor Vektor — Sit Down and Relax / Kerry Eurodyne — Axe, Attitude, Audience / Johnny Silverhand — Rocking Renegade |
| YYR | [`C03_Heeeere_s_Johnny.txt`](YYR/C03_Heeeere_s_Johnny.txt) — C03 Heeeere’s Johnny | community | River Ward — Detective on the Hunt / Viktor Vektor — Sit Down and Relax / Adam Smasher — Ender of Legends |
| YYR | [`C05_RareTotem_s_YYR_Deck_11_13_26_Showdown_W.txt`](YYR/C05_RareTotem_s_YYR_Deck_11_13_26_Showdown_W.txt) — C05 RareTotem's YYR Deck 11.13.26 Showdown Winner | community | River Ward — Detective on the Hunt / Viktor Vektor — Sit Down and Relax / Adam Smasher — Ender of Legends |
| YYR | [`C07_Chrome_Dome.txt`](YYR/C07_Chrome_Dome.txt) — C07 Chrome Dome | community | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Royce — Psycho on the Edge |
| YYR | [`C11_River_s_Closet.txt`](YYR/C11_River_s_Closet.txt) — C11 River's Closet | community | Dexter DeShawn — Off the Grid / Muamar Reyes — El Capitán / River Ward — Detective on the Hunt |
| YYR | [`C26_YYR.txt`](YYR/C26_YYR.txt) — C26 YYR-RRR | community | River Ward — Detective on the Hunt / Royce — Psycho on the Edge / Rogue Amendiares — Preem Solo |
| YYR | [`C27_The_Grand_Finale.txt`](YYR/C27_The_Grand_Finale.txt) — C27 The Grand Finale | community | River Ward — Detective on the Hunt / Viktor Vektor — Sit Down and Relax / Adam Smasher — Ender of Legends |
| YYR | [`C28_Never_fade_away.txt`](YYR/C28_Never_fade_away.txt) — C28 Never fade away | community | Johnny Silverhand — Rocking Renegade / Kerry Eurodyne — Axe, Attitude, Audience / Rogue Amendiares — Preem Solo |
| YYR | [`C31_X0TCG.txt`](YYR/C31_X0TCG.txt) — C31 X0TCG - RYY | community | Muamar Reyes — El Capitán / River Ward — Detective on the Hunt / Adam Smasher — Ender of Legends |
| YYR | [`C39_YYR_TTO.txt`](YYR/C39_YYR_TTO.txt) — C39 YYR - TTO | community | Muamar Reyes — El Capitán / River Ward — Detective on the Hunt / V — Streetkid |
| YYR | [`Maelstrom_Gear_Rush_Meredith_C.txt`](YYR/Maelstrom_Gear_Rush_Meredith_C.txt) — Maelstrom Gear Rush Meredith C | meta | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Royce — Psycho on the Edge |
| YYR | [`Meta1_DumDum_RiverWard_Royce.txt`](YYR/Meta1_DumDum_RiverWard_Royce.txt) — Meta1 DumDum RiverWard Royce RYY | meta | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Royce — Psycho on the Edge |
| YYR | [`R15_h333r3_s_j0hnny.txt`](YYR/R15_h333r3_s_j0hnny.txt) — R15 h333r3’s_j0hnny\\ | recent | River Ward — Detective on the Hunt / Viktor Vektor — Sit Down and Relax / Adam Smasher — Ender of Legends |
| YYR | [`R19_New_Deck.txt`](YYR/R19_New_Deck.txt) — R19 New Deck | recent | Kerry Eurodyne — Axe, Attitude, Audience / Viktor Vektor — Sit Down and Relax / Adam Smasher — Ender of Legends |
| YYR | [`R20_Under_Pressure_Like_the_song.txt`](YYR/R20_Under_Pressure_Like_the_song.txt) — R20 Under Pressure (Like the song) | recent | Muamar Reyes — El Capitán / River Ward — Detective on the Hunt / Royce — Psycho on the Edge |
| YYR | [`R27_RRV.txt`](YYR/R27_RRV.txt) — R27 RRV | recent | River Ward — Detective on the Hunt / V — Streetkid / Rogue Amendiares — Preem Solo |
| YYR | [`R41_YYR_swingin_fo_gigs.txt`](YYR/R41_YYR_swingin_fo_gigs.txt) — R41 YYR swingin fo gigs | recent | River Ward — Detective on the Hunt / Viktor Vektor — Sit Down and Relax / Adam Smasher — Ender of Legends |
| YYR | [`R53_YYR_Rogue_Showcase.txt`](YYR/R53_YYR_Rogue_Showcase.txt) — R53 YYR Rogue Showcase | recent | Kerry Eurodyne — Axe, Attitude, Audience / V — Streetkid / Rogue Amendiares — Preem Solo |
| YYR | [`R58_Gordon_Maelstrom.txt`](YYR/R58_Gordon_Maelstrom.txt) — R58 Gordon Maelstrom | recent | Dum Dum — Maelstrom Triggerman / Royce — Psycho on the Edge / Rogue Amendiares — Preem Solo |
| YYR | [`R59_YYR_I_am_not_allowed_to_play_with_V.txt`](YYR/R59_YYR_I_am_not_allowed_to_play_with_V.txt) — R59 YYR- I am not allowed to play with V :( | recent | Muamar Reyes — El Capitán / River Ward — Detective on the Hunt / Royce — Psycho on the Edge |
| YYR | [`R60_Gear.txt`](YYR/R60_Gear.txt) — R60 Gear? | recent | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Royce — Psycho on the Edge |
| YYR | [`R61_YYR_Maelstrom_Cyberpsychos.txt`](YYR/R61_YYR_Maelstrom_Cyberpsychos.txt) — R61 YYR Maelstrom Cyberpsychos | recent | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Royce — Psycho on the Edge |
| YYY | [`C18_YYY_Relic.txt`](YYY/C18_YYY_Relic.txt) — C18 YYY Relic | community | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Viktor Vektor — Sit Down and Relax |
| YYY | [`C21_m3tal_ov3r_m3at.txt`](YYY/C21_m3tal_ov3r_m3at.txt) — C21 m3tal_ov3r_m3at | community | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Viktor Vektor — Sit Down and Relax |
| YYY | [`R07_New_Deck.txt`](YYY/R07_New_Deck.txt) — R07 New Deck | recent | Kerry Eurodyne — Axe, Attitude, Audience / Muamar Reyes — El Capitán / River Ward — Detective on the Hunt |
| YYY | [`R11_m3tal_ov3r_m3at.txt`](YYY/R11_m3tal_ov3r_m3at.txt) — R11 m3tal_ov3r_m3at\\ | recent | Muamar Reyes — El Capitán / River Ward — Detective on the Hunt / Rogue Amendiares — Preem Solo |
| YYY | [`R12_New_Deck.txt`](YYY/R12_New_Deck.txt) — R12 New Deck | recent | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Rogue Amendiares — Preem Solo |
| YYY | [`R25_Mono_Yellow.txt`](YYY/R25_Mono_Yellow.txt) — R25 Mono Yellow | recent | Muamar Reyes — El Capitán / River Ward — Detective on the Hunt / Rogue Amendiares — Preem Solo |
| YYY | [`R34_Smasher_2_0.txt`](YYY/R34_Smasher_2_0.txt) — R34 Smasher 2.0 | recent | Muamar Reyes — El Capitán / River Ward — Detective on the Hunt / Rogue Amendiares — Preem Solo |
| YYY | [`R57_New_Deck.txt`](YYY/R57_New_Deck.txt) — R57 New Deck | recent | Dum Dum — Maelstrom Triggerman / Kerry Eurodyne — Axe, Attitude, Audience / River Ward — Detective on the Hunt |
| YYY | [`R64_FALSE_IDOL.txt`](YYY/R64_FALSE_IDOL.txt) — R64 FALSE IDOL | recent | Dum Dum — Maelstrom Triggerman / River Ward — Detective on the Hunt / Rogue Amendiares — Preem Solo |
| YYY | [`R66_Smashin_Smasher.txt`](YYY/R66_Smashin_Smasher.txt) — R66 Smashin' Smasher | recent | Kerry Eurodyne — Axe, Attitude, Audience / Muamar Reyes — El Capitán / River Ward — Detective on the Hunt |

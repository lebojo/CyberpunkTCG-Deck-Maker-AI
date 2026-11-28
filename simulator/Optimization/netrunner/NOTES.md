# Netrunner — notes

**Final deck**: `../../Decks/BBR/Netrunner_Best.txt`, ex BEST.txt (= ../archive/netrunner/v/n47.txt), Wakako Okada / Lucyna Kushinada / Dexter DeShawn (Blue 4 RAM, Red 2 RAM), 42 cards, 26 Programs/Quick.
**Win rate**: 68.9 % ±0.8 % (300 games/opponent, 44 decks, seed 42). Same deck at 100 games: 71.1 %. The 80 % target was not reached; progress stalled at about 69-71 %.

## Game plan
Blue Programs (Les Élémens, Pyramid Song, Towerfall, Floor It, Nocturne, Trust No One) and red removal (Detonate, Royce) slow down and remove rival Units. Big bodies (Placide 10, Psycho Squad 6, Rogue Queen with a {Quick} -power, Westbrook) take the Gigs. The three card-draw Legends (Wakako -2 / draw, Lucyna draw, Dexter draw / +2) feed both halves.

## What worked / did not work
- Pure control (mono-Blue Alt/Jackie/Judy, Alt/Hanako/Jackie, Alt/Judy/Padre): 37-44 %. The deck needs threats.
- Swapping the Legends was the biggest lever: Judy → Lucyna +2, V → Dexter +1.5, Alt → Wakako +2.5. Alt Cunningham and Judy perform poorly here.
- Helped: Psycho Squad, Placide x3 in place of Lizzy Wizzy (+3.7), Rogue Queen in place of Jacked-In Voodoo Boy (+2.8), removing Chrome Reverie (+2.4).
- Did not help: Chrome Reverie, Three Mouths, Delamain, Mox Inciters, Rita, Kusanagi, Meredith, Hacked Corpo.
- Paradox: removing Towerfall costs about 11 points even though it is rarely played.
- Bonnie and Clyde (RAM 3 Red) was accepted by the simulator in an illegal deck (2 Red RAM): the simulator does not check RAM legality; deck.py does.

## Weak matchups (300 games)
C33 RareTotem's RGB 50 %, C06 Panam 51 %, C17 Force Playing Sasha 53 %, C01 Hanako Control 55 %, C24 TTO Turbo 56 %.

## AI doubts
Reboot Optics and Unlikely Bond are played in under 5 % of games, and Chrome Reverie / Pyramid Song / Towerfall in 17-30 %. These cards are mostly sold for Eddies, so the AI barely uses reactive {Quick} cards.

## Removing the {Quick} cards (q01-q09, r01-r06, 100 games, baseline n47 = 71.1 %)
Every variant without Reboot Optics / Unlikely Bond scored lower: 14 in a row, so the stop rule was triggered and BEST was not changed.
- Units in their place: 51.6-66.0 % (Kerry+6th Street 66.0, Westbrook/Maman/Detonate+MT0D12 65.4, MT0D12+Netwatch 62.6, MT0D12+Chrome Fang 60.8, Minotaur+V Roamer 55.6, Muramasa+Delamain Cab 51.6).
- Programs in their place (sellable fuel): 65.8-69.1 % (Three Mouths+Over the Edge 69.1, Three Mouths+Industrial 67.2, Three Mouths+All Is Lost 67.1).
- Replacing just one of the two: -Reboot+3M 68.6, -Unlikely+3M 68.7.
- Why: card-stats show Reboot Optics at +11.0 pts gap and Unlikely Bond at +5.2 pts even though they are played under 5 % of the time. They are sold 64-71 % of the time, and when "blocked" in hand the WR is 70-74 %. Their value in the simulator is as cheap sellable Programs (mana) and possibly a held {Quick} threat. Programs are sold, Units never are, so this deck needs about 26 Programs of fuel.

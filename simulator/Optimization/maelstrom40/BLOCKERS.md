# Blockers and Legend test with the new Blocker AI (2026-11-20)

Build: current working tree (uncommitted Blocker AI fix). `swift test` passed (246 tests, 0 failures). Release build OK.
Gauntlet: Gauntlet/*.txt (6) + community (40) + recent (74) = 120 decks, `--gauntlet --card-stats --seed 42`, 100 games per opponent (12,000 games per variant). Margin is about ±0.7 pts at 95 %.
Files: decks in `../archive/maelstrom40/blk/v/`, reports in `../archive/maelstrom40/blk/out/`, list of results in `../archive/maelstrom40/blk/results.tsv`, script `../archive/maelstrom40/blk/groups.py` (WR by archetype and by the opponent's blocker profile).

**The study is incomplete.** Only part of the planned screen finished (see "Not finished").

## Results (100 games/opp, seed 42)
| Variant | Change vs BEST | WR | Δ |
|---|---|---|---|
| B0 = BEST (Kerry Axe) | – | **85.1 ± 0.6** | – |
| LD | Kerry Axe → Dum Dum | 84.2 ± 0.7 | −0.9 |
| LR | Kerry Axe → River Ward | 81.2 ± 0.7 | −3.9 |
| KB2 | −2 Kiroshi +2 Secondhand Bombus | 82.1 ± 0.7 | −3.0 |
| KN2 | −2 Kiroshi +2 Augmented Negotiators | 80.1 ± 0.7 | −5.0 |
| KN2s | −2 Swordwise +2 Negotiators (keeps Kiroshi) | 79.7 ± 0.7 | −5.4 |
| KN3 | −2 Kiroshi −1 Royce +3 Negotiators | 77.6 ± 0.7 | −7.5 |
| RN2 | River version, −2 Kiroshi +2 Negotiators | 77.8 ± 0.7 | −3.4 vs LR |
| RB2 | River version, −2 Kiroshi +2 Bombus | 77.8 ± 0.7 | −3.4 vs LR |
| RN3 | River version, −2 Kiroshi −1 Royce +3 Negotiators | 76.0 ± 0.8 | −5.2 vs LR |

Every blocker package screened so far loses 3 to 7.5 points, with Kerry or with River. The more blockers, the bigger the loss. Card stats agree: when drawn, Negotiators cost −6.6 to −8.3 pts and Bombus −6.1 to −7.2 pts.

## BEST vs decks with Blockers (old AI vs new AI)
113 of the 120 gauntlet decks run at least one Blocker, and 33 run Augmented Negotiators.
| Opponent group | Old AI (300 games) | New AI B0 (100 games) |
|---|---|---|
| All 120 | 86.0 | 85.1 |
| With Augmented Negotiators (33) | 89.6 | 88.8 |
| With Yellow blockers (Negotiators/Bombus/Mandibular) (51) | 88.3 | 87.4 |
| With ≥ 6 blockers (67) | 89.1 | 88.6 |
| With ≤ 2 blockers (17, mostly Blue/BBG control) | 75.6 | 74.3 |
| Blue / Green / Red / Yellow | 83.6 / 84.3 / 87.7 / 87.4 | 83.1 / 82.6 / 86.7 / 86.7 |

In the simulator, decks with Negotiators or many blockers are among BEST's *easiest* opponents. The AI fix lowered results by less than 1 pt in every group. The B0 300-game run that gives the exact before/after figure was still running.

## How the AI uses blockers (card stats and 34 traced games)
- No blocker is ever sold. When drawn, Negotiators are played 91–94 % of the time and Bombus 88–92 %.
- Traces of KN2s (34 games): Negotiators played 35 times, attacked 6 times, blocked 19 times, died 21 times. They almost always stay home and chump-block. The blocks looked reasonable (saving a Gig against attackers of power 4 to 12). There were no clear misplays, but the card trades 3 €$ of tempo for a single Gig.
- Suspected AI flaws (simulator not modified):
  1. `blockBonus` +6 with `saved + bonus >= loss`. Negotiators chump almost every Gig attack, even when far ahead (seen at 9 Gigs vs 1). The AI never weighs the tempo of keeping the Unit for its own attacks.
  2. The value of hand disruption (rival discards 1) is probably underrated against the AI. Against humans it may be worth more.
  3. Kerry Axe (`KerryEurodyneAxeAttitudeAudience`) draws on a min/max roll *and then* rerolls it, and can draw again on the reroll. If "ignore the result and reroll" means the ignored roll does not trigger, Kerry is overvalued, and so is the 3.9-pt gap over River.

## Recommendation (provisional)
- **Kerry vs River:** keep Kerry Axe. River is −3.9 pts on 12,000 games, well beyond noise, and Dum Dum (−0.9) is a closer second than River. Caveat: point 3 above may inflate Kerry.
- **Blockers:** the simulator does not support adding Negotiators, Bombus or Mandibular to this deck. The packages measured so far cost 3–7.5 pts. The real-game losses to Negotiators decks are probably about human play: hand disruption and stalling Gigs. The simulator's AI does not model that well. If you want to try it in real play, the cheapest test is 2 Bombus for 2 Kiroshi (−3.0, the smallest loss).
- BEST.txt is **unchanged**: no improvement found, so no `../archive/maelstrom40/v/BEST_pre_blockerfix.txt` was needed.

## Not finished
The 100-game screens still running or queued when the session stopped: KM1/KM2/KM3 (Mandibular), KN2M1, KN3B2, KF6, KF8 (full 6–8 blocker build), KN3s, KN1s, KK0, KN3k, KF6k, RF6k and the River equivalents (RM1–RF8, RN3s). Also still to do: B0 at 300 (seed 42), confirming LR at 300, and the Mandibular results. They append to `../archive/maelstrom40/blk/results.tsv` if the background processes complete.

# Nouvelle IA (v2)

AI v2 (uncommitted): Blockers get a generic protection value in keep/play valuation (`Valuation.swift` protectionValue), board defense weight 0.1 → 0.25, Negotiators blockBonus 6 → 3, chump blocks to save Units/Legends/Gigs. Binary used as built in `.build/release`, not rebuilt.
Same gauntlet (120 decks), `--gauntlet --card-stats --seed 42`, 100 games/opp (12,000 games per variant, about ±0.7 pts). Scripts `../archive/maelstrom40/blk/eval2.sh` / `../archive/maelstrom40/blk/run2.sh`. Reports in `../archive/maelstrom40/blk/out2/`, results in `../archive/maelstrom40/blk/results2.tsv`. The v1 numbers above are not comparable.

**Partial study.** The run was stopped before it finished. Not run: KM1, KN2M1, KN3B2, KF8, the River equivalents (RN2, RB2 were started and then killed), and every 300-game confirmation (seeds 42 and 7).

## Screen (100 games/opp, seed 42)
| Variant | Change vs BEST | WR | Δ vs B0 |
|---|---|---|---|
| B0 = BEST (Kerry Axe) | – | **85.7 ± 0.6** | – |
| LD | Kerry → Dum Dum | 84.0 ± 0.7 | −1.7 |
| KN2 | −2 Kiroshi +2 Negotiators | 82.4 ± 0.7 | −3.3 |
| LR | Kerry → River Ward | 82.2 ± 0.7 | −3.5 |
| KB2 | −2 Kiroshi +2 Bombus | 81.4 ± 0.7 | −4.3 |
| KN3 | −2 Kiroshi −1 Royce +3 Negotiators | 80.0 ± 0.7 | −5.7 |
| KM2 | −2 Kiroshi +2 Mandibular | 79.0 ± 0.7 | −6.7 |
| KM3 | −2 Kiroshi −1 Royce +3 Mandibular | 76.1 ± 0.8 | −9.6 |
| KF6 | 6 blockers (3 Neg, 2 Bomb, 1 Mand) | 73.8 ± 0.8 | −11.9 |

No variant comes within 1.5 pts of B0, so no 300-game confirmation was needed for BEST.txt (Dum Dum is the closest, at −1.7). BEST.txt is **unchanged**.

## Groups (../archive/maelstrom40/blk/groups.py, 100 games)
| Report | All | Blue (29) | Green (21) | Red (24) | Yellow (46) | vs Negotiators (33) | vs Y-blockers (51) | vs ≥6 blockers (67) | vs ≤2 blockers (17) |
|---|---|---|---|---|---|---|---|---|---|
| B0 | 85.7 | 83.4 | 82.4 | 87.4 | 87.7 | 89.5 | 88.6 | 89.1 | 73.8 |
| KN2 | 82.4 | 81.3 | 80.4 | 82.4 | 84.0 | 84.6 | 84.4 | 84.4 | 72.4 |
| KB2 | 81.4 | 81.6 | 80.2 | 81.5 | 81.7 | 84.2 | 82.7 | 83.9 | 72.8 |
| LR | 82.2 | 82.2 | 77.9 | 83.9 | 83.2 | 86.0 | 84.2 | 85.6 | 69.1 |

The blocker variants lose ground in every group, including against Negotiators decks and blocker-heavy decks (−4.9 pts vs Negotiators for KN2).

## Card stats (played / sold, when drawn)
| Card (variant) | Drawn | Δ drawn vs not drawn | Played | Sold |
|---|---|---|---|---|
| Negotiators x2 (KN2) | 57 % | −6.2 | 93.6 % | 0 % |
| Negotiators x3 (KN3) | 72 % | −8.1 | 95.1 % | 0 % |
| Bombus x2 (KB2) | 54 % | −9.8 | 90.7 % | 0 % |
| Mandibular x2 (KM2) | 74 % | −5.0 | 67.5 % | 30.4 % |
Legends (Δ called vs not called): Kerry −11.9 (B0), River −9.7 (LR).

## Conclusion v2
With AI v2 the blockers are still a clear loss: −3.3 pts for the best package (2 Negotiators), and the loss grows with the number of blockers. Kerry Axe stays ahead of River Ward (+3.5) and of Dum Dum (+1.7). Caveat: the Kerry reroll/draw question (point 3 above) is unchanged and may inflate Kerry.

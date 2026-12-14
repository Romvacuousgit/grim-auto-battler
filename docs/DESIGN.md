# Ashmarch — milestone M0

A grim low-fantasy solo run. One Mage, one act, real-time cooldown combat on a side-on 3D lane. The full design document is still coming. This note is the slice that is actually in the build.

## What you play

New Run, then class select. Mage is playable. Knight and Rogue are sealed. The run then offers **3** starter items drawn from the 8-item starter pool. That count is `starter_offer_count` in `data/rules.json` and nowhere else.

The first fight is always N0 Threshold Rat. It cannot be skipped. After it, two free item picks, then the act map.

Item tiers are Bronze, Silver, Gold, Diamond. Offers (starter, shop, rewards, and enemy boards) roll a tier from `tier_odds` in `data/rules.json`. Early rows use the early table; rows at or past `tier_odds_late_row` use the late table. Authored bronze/silver/gold numbers stay as written. Diamond extrapolates from the last authored value using `tier_multipliers`. Fusion stops at Diamond.

The map is a seeded weave of 12 route rows, a boss row, and a rival row. Row 7 is a single skill-trainer node every path crosses. Rests are 2–6, shops 2–4, with the spacing rules in `sim/map_gen.gd`. You pick the next node. Between fights you place and rearrange items on a board that starts at 5 slots and grows to 10 as the hero levels (the curve is in `data/rules.json`). A stash holds what does not fit.

Fights resolve on their own. Items charge and fire. The hero does not walk. Esc holds the field. F9 opens debug: restart, speed, instant win, new seed.

The act ends on the Ashen Gaoler, then a PvP ghost built from the run seed, act, and level. A loss there costs 15% of max life and ends the run only if that drops life to 0. The player snapshot (`RunState.player_snapshot`) matches the shape a later async opponent would use.

## Simulation

`sim/` is plain data and functions. No scenes, no nodes, no rendering. Time is integer milliseconds and microseconds. One `CombatSim.step` is one 50 ms tick. The same seed and boards replay the same log. A dead fighter and a 0-damage item cannot change hit points; both are rejected in `deal_damage` before shield or life moves.

Numbers for items, enemies, prices, XP, and map counts live in `data/*.json` so they can be retuned without code changes.

## Not in this build

Later acts, other classes, real async matchmaking, ascension, and the long design doc.

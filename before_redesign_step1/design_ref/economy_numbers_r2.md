# Economy numbers for round 2 (proposed starting values from the simulator, 15 Dec 2026 08:38)

Use these INSTEAD of placeholders. Put ALL values in data/economy.json so they can be retuned.

- r per stage (cost_growth_r), stages 1..16: 1.45, 1.45, 1.50, 1.55, 1.60, 1.65, 1.70, 1.70, 1.75, 1.75, 1.75, 1.75, 1.75, 1.75, 1.75, 1.75
- stage_cost_scale, stages 1..10: 0.5, 5.2, 38, 20.4, 174, 81, 1775, 5061, 1547, 29364. Stages 11..16 start at 29364 and rise steadily (e.g. geometric growth; store each value in JSON).
- Cost: round5(base × stage_cost_scale[s] × r^(n−1)), with s = highest stage reached.
- Income: base × price_mult^0.5 × (1 + a(lvl−1)), with ×2 milestones at levels 10, 25 and 50. Store "a" in JSON (small, e.g. 0.05–0.1).
- Stars: floor(3 × sqrt(lifetime_earnings / 5e6)) − stars already earned; income multiplier 1 + 0.10 per star.
- Station level cap: 13.
- The final pad of a stage requires 60% of that stage's station upgrades (store gate share 0.6 in JSON; final_pad.requires[]).

Tuning requirements (verify with a headless GDScript economy simulation in D:\game\logs\economy_sim.gd that prints total hours, per-stage minutes, time to first helper, and the longest gap between affordable purchases):
1. Stage 1 must give the first helper in under 5 minutes of play, so make stage 1 and 2 early costs cheaper (per-item early multipliers in JSON are fine).
2. Never go more than about 20 minutes of active play without something affordable. Add cheap minor items between the big ones.
3. Keep the total play time at about 50 hours or more (across the 16 stages / 6 prestige generations as designed; state which).
Report the simulation numbers in D:\game\status\round2.md and adjust JSON values until 1-3 hold, without breaking existing tests.

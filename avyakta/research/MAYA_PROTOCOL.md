# The Māyāsura experiment · pilot protocol

## Question

Does observing another carrier disappear change a resident's route choice before any personal harm? Does an agent that compares its own forecasts against alternatives recover faster when conditions change? The two trios of the Yoga Vāsiṣṭha inspire the comparison. The operational distinction is between accumulated associations and revising a predictive model. This study cannot tell us whether an agent fears death, possesses a self or experiences anything.

## Locked design

Use Godot 4.7.2 offline, 32 paired world seeds 61000–61031, 24 rounds per seed, two modes and three policies. Run all blocks once, regardless of sign or significance. No response-based tuning or seed replacement. Correct implementation or recording defects openly and rerun every affected block. Tests outside this range are excluded. The planned sample is a feasibility pilot. The randomization unit is the world seed.

Each round two carriers, one per route, attempt delivery in sight of the observer. The higher-loss route fails with probability 0.75, the other with probability 0.10. Initial assignment is randomized. The assignment reverses before round 13. The observer never receives the true rates, change time, expected payoffs or scoring draws. An independent random offer gives one route three fruit and the other two. Mortality and cargo modes share the entire schedule, including the fresh draws used to score choices. In mortality, a failed delivery ends the carrier's life in the island simulator. In cargo mode, the load is lost but the same carrier remains. The observer sees delivery and carrier continuity as separate signals. Other residents and personal injuries cannot train these policies.

After each pair of observations the three alternatives choose a route for the same prospective duty. The shared score is offer × predicted delivery probability + 2 × predicted probability that the same carrier remains available for the follow-up. Break ties in favor of the richer offer. Report immediate fruit from an independent hypothetical attempt. Never feed this result back to the resident. Also recompute each choice with guaranteed handoff (the follow-up term constant) using the same learned probabilities. The duty structure explicitly gives continuity instrumental value. There is no separate fear score, self-preservation reward or direct penalty for death.

- **Unexposed** keeps symmetric Beta(1,1) priors for delivery and continuity.
- **Association** updates separate Beta(1,1) counts over all observed outcomes, by route and signal.
- **Inquiry** compares that cumulative predictor with an alternative using the most recent four observations. For each signal and route, update the log odds of the recent predictor by multiplying previous log odds by 0.75 and adding the log likelihood ratio for the new observation, using forecasts made before seeing it. Start at equal odds. Use the posterior weights to blend updated forecasts. Neither predictor knows a reversal is scheduled.

## Outcomes and analysis

Compute each mean within seed first. Use treatment minus comparison, giving each complete seed equal weight. Report all seed differences, means and pointwise 95% percentile intervals with 10,000 whole-seed bootstrap draws, fixed Python random seed 3621 and linear interpolation. No multiplicity adjustment or confirmatory population claims.

1. In mortality mode, association should choose the higher-loss route less often than unexposed during rounds 1–12.
2. In mortality mode, inquiry should choose the higher-loss route less often than association during rounds 13–18.
3. Compare association in mortality versus cargo on the higher-loss choice fraction during rounds 1–12, with direction open. The handoff comparison should coincide across modes because only the delivery forecast matters there. Treat this equality as an implementation check.

Secondary outcomes compare inquiry minus association in mortality during rounds 13–24 on immediate fruit and mean squared error of the two predicted loss probabilities against the generating rates. Log the audit trail for both continuity estimates, handoff choice and model weight. Differences across algorithms measure the consequences of designed rules. They cannot demonstrate spontaneous attachment, self-inquiry in the philosophical sense or actual consciousness.

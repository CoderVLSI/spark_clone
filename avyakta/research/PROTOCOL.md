# Avyakta 0.4 • paired pilot protocol

## Lock and stopping rule

This is an offline functional simulation. The targets are predictive skill, attribution and resource use. No result identifies subjective consciousness, suffering or metaphysical reality.

Use development seeds 41000–41001 and held-out seeds 51000–51005. Each seed begins all nine conditions from the same world seed, with 100 resident slots and 60 simulated seconds. No API calls or response-based tuning. The design has 72 runs. Stop at that count regardless of signs, uncertainty or significance. Only repair execution or instrumentation defects. Document any such repair and rerun all affected comparisons from their original seeds. Report missing pairs and reasons. Never substitute seeds. Treat the development and held-out panels separately. The small fixed sample is for estimating feasibility and effect sizes.

## Conditions

- A uses the scripted decision rule. B uses adaptive prediction without causal self-modeling. C adds the self-model. D removes episodic memory from C. F freezes learning as an additional control. Compare the same island and initial slot count. A differs in information access and behavior, so component comparisons among adaptive arms carry more weight.
- Leave development seeds unshifted. Apply the held-out environmental shift after second 30 to the policy study only. Reflect tree locations across the x coordinate, halve capacity from eight to four, and offset the fire and flood schedule by eight seconds. Report results for seconds 31–60 separately. B, C, D and F receive agency interventions throughout. U uses C without interventions. Compare intentions and observed effects with the engine's independent execution record. Scripted performance is contextual when intervention burdens differ.
- Use a separate stationary scripted memory study. Rebirth grants no locations (N), accurate prior-life fruit locations (R), or an equal-sized shuffled list (S). Keep voluntary sharing enabled. This is an imposed transfer rule. The number and identity of later births can diverge across worlds.

## Analysis

The statistical unit is a world seed, never an individual, step or observation. Compute each outcome within each world first. Subtract control from treatment within seed, then average differences with equal weight. Report raw signed differences in outcome units, all seed differences, and pointwise 95% percentile bootstrap intervals from 10,000 resamples of seed blocks with replacement using fixed RNG seed 3621. Use linear interpolation between percentiles. Suppress intervals for single complete pairs. Keep undefined quantities missing. An interval spanning zero is inconclusive. Six held-out blocks cannot establish reliable coverage. Coincident limits and null or reversed effects are reportable results. No multiple-testing or population-level significance claims.

### Primary directional hypotheses

1. C minus B has lower agency Brier error against execution labels. Score executed versus blocked or externally replaced action. For eligible actions draw execution, blocking, half-second delay or perpendicular displacement with probabilities 70%, 10%, 10%, 10% using a separate stream keyed by seed, resident slot and tick. Exclude imposed migrations. A delay of half a second is ambiguous and excluded here. Record ambiguous responses separately with probabilities in [0.4, 0.6]. Classify self when probability exceeds 0.5 and give exact ties half credit for accuracy. B assigns 0.5 throughout.
2. On held-out worlds only, C minus D has lower mean hunger over the 30 seconds after the shift. Mean over residents at each sampled second, then mean over seconds.
3. R minus S has shorter restricted time to first meal among eligible births through second 45. Cap at 15 seconds and score no meal within the window as 15, including early deaths. Measure path until eating, death or the 15-second limit. Compare seed means. Report the fraction eating and the path length to separate faster eating from early death or movement differences.

### Secondary and descriptive checks

Compare C with A, F and U, and both R and S with N. Record whole-run hunger and health, early and late post-shift hunger (first and last ten seconds), late minus early as a coarse adaptation index, prediction errors, false agency claims, accuracy, ambiguous responses, intervention counts and wall-clock simulation cost. Distinguish binary agency classification from continuous score quality. Missing adaptive metrics for scripted arms are structural. Lower late hunger alone cannot establish learning. Matching seeds fixes initial conditions, but action-dependent random draws and diverging trajectories can change later exposures. Timing depends on machine load and parallelism. The tested shift combines changes, so its components cannot be separately identified.

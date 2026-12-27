# The Māyāsura experiment · Avyakta 0.5

**When does the identity of the person doing the work matter?** In this pilot, a resident observes two other people making deliveries. Can the resident learn to avoid a dangerous route before being injured? What happens if the route changes, or if someone else can finish the task?

[Protocol committed before collection](../MAYA_PROTOCOL.md) · [Offline charts](report.html) · [Choices](data/choices.csv) · [Audit trail](data/audit.csv) · [Seed differences](differences.csv) · [Estimates](summary.csv)

## What changed

The two generations in the Māyāsura story inspired a comparison of accumulating experience with revisiting a belief. One observer in each private island supplies the same evidence to three alternative decision rules. **Unexposed** receives no evidence. **Association** pools every delivery so far. **Inquiry** also considers the latest four journeys on each route and increases the weight of the predictor that has anticipated recent observations better. This is a narrow computational interpretation of revising a belief.

Each of 32 matched seeds supplies two versions of 24 rounds. A failure kills the carrier in one version. In the other, only the load is lost. The same route failures, offers and hypothetical scoring draws occur in both. Learners see delivery success and whether the same carrier is still available. They receive no failure rate, death label or warning of the change at round 13. They never see the outcomes of their own hypothetical choices. The registered pilot includes 4,608 decisions. The uncertainty calculation uses **32 seeds** as its independent units.

## Results

| Registered comparison | First condition | Comparison condition | Difference in percentage points, 95% interval |
|---|---:|---:|---:|
| Dangerous choices in rounds 1–12, Association versus Unexposed, mortality | 5.73% | 50.78% | −45.05 [−49.74, −40.10] |
| Dangerous choices in rounds 13–18, Inquiry versus Association, mortality | 40.63% | 90.10% | −49.48 [−55.73, −42.71] |
| Dangerous choices in rounds 1–12, mortality versus cargo, Association | 5.73% | 10.16% | −4.43 [−7.29, −2.08] |

In rounds 13–24, Inquiry earned 2.00 hypothetical fruit per immediate attempt against 1.17 for Association. The mean improvement was 0.828 [0.708, 0.951]. Its mean squared error in estimating route failure was 0.0743 against 0.1798, a difference of −0.1055 [−0.1197, −0.0919]. These are descriptive, pointwise seed-bootstrap intervals.

**What the handoff changes.** Both policies optimize an authored task. In the main setting, completing the follow-up requires the same carrier, so the score includes twice the estimated probability that this carrier will remain available. In the control, a replacement can complete it. All 2,304 matched handoff choices were identical across mortality and cargo modes. This is expected by construction because the score then depends only on delivery evidence. The extra 4.43-point avoidance in the main setting reflects the task's value for continuity. It cannot demonstrate spontaneous attachment, fear, self-knowledge or consciousness.

**What the reversal tests.** Inquiry can adapt faster because its designers supplied a short-memory alternative. There was a large, abrupt change from 75% to 10% loss on one route and the reverse on the other. A stable environment, gradual drift, or random bursts could favor the pooled model. The experiment does not establish that revising beliefs always improves performance.

## Engine and validation

The study runs on a private, seeded island. Two courier slots are staged at fixed stations within the witness's sight. A journey is a one-second exposure at the station. Only those couriers are advanced. Normal hunger, age and ambient threats are controlled. The mortality treatment uses the same fire damage, lineage and rebirth paths as the island. The accepted run recorded 654 deaths and replacements. The witness never took damage. Scores use independent draws shared across the three policies. The player's home and the original experiments are untouched.

An initial batch failed the death check. Couriers fled when entering a fire, so deliveries could fail without a death in the mortality condition. That batch was rejected before analysis. The corrected fixture starts the courier inside the exposure, suppressing the ordinary entry reflex for that controlled journey. The free island still permits escape. We verified the fixture on a separate seed, added checks on fire deaths, replacements and witness health, and repeated all 32 original seeds without changing the learners or endpoints. An independent Python replay checked the probability estimates, model weights, choices, switch counts, hypothetical rewards and handoffs against the recorded observations.

## Reproduction

From the Avyakta project root with Godot 4.7.2 and Python 3.10 or newer, choose a fresh output folder for the data.

```sh
godot --headless --import
godot --headless -s tests/test_maya.gd
godot --headless -s research/maya_run.gd -- ../replicate05 61000 32
python -B research/maya_audit.py ../replicate05
python -B research/maya_report.py ../replicate05/choices.csv ../replicate05-report
python -B -m unittest discover -s research
```

To check the included data directly run `python -B research/maya_audit.py research/maya05/data`. The tables join by seed, mode, round and arm. In choices.csv, risk is the post-observation loss estimate for the next journey, danger is the true higher-loss route and earned counts immediate fruit only. In audit.csv, keep is the estimated probability the same carrier can continue, recent columns give the short-history forecast weights, handoff is the alternate choice and return columns are the fresh binary draws for immediate fruit. The in-game export can be a single mode or partial trajectory. The paired report expects both complete modes.

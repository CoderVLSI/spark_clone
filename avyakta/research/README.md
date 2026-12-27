# Avyakta 0.5 · The Māyāsura experiment

[Read the study](maya05/README.md) · [Offline report](maya05/report.html) · [Protocol](MAYA_PROTOCOL.md) · [All decisions](maya05/data/choices.csv)

The learner that compared recent and long-term forecasts adapted faster when the safer route changed. The mortality versus cargo difference disappeared when someone else could finish the duty, as the scoring rule predicts. This pilot measures the effect of making continuity useful to a task. It cannot identify fear or consciousness.

---

# Avyakta 0.4 · What can a resident infer about its own actions?

**Residents distinguished several imposed movement changes. Online learning made that judgment less accurate than a frozen control.** In the six held-out worlds the full model had an agency Brier score of 0.03071. The model without motor attribution scored 0.25 because it always answered 0.5. The frozen model, which retained the authored motion rules and episodic retrieval but froze dynamics and motor updates, scored **0.02054**. Lower scores are better. The full minus frozen difference was +0.01017 [0.00826, 0.01160]. These results support the usefulness of movement cues in this simulator. They give no evidence that online motor learning was necessary.

[Locked protocol](PROTOCOL.md) · [Methods and replication](study04/METHODS.md) · [Baseline replay](study04/baseline/README.md) · [Results by panel](study04/summary.md) · [Seed-level comparisons](study04/differences.csv) · [All estimates](study04/effects.csv)

We ran **72 worlds** of 100 resident slots for 60 seconds each, with nine conditions per seed. Two development seeds remained in the original environment. Six held-out seeds encountered relocated fruit trees, a lower fruit capacity and a changed hazard schedule after 30 seconds in the policy study. The separate transfer experiment kept the environment stationary. All planned pairs completed. Across the adaptive worlds, 206,548 decision windows qualified for prediction scoring. Seed blocks are the independent units.

| Registered contrast on held-out seeds | Difference | 95% bootstrap interval | Reading |
|---|---:|---:|---|
| Full minus no self-model, agency Brier error | −0.21929 | [−0.22152, −0.21712] | Better than constant uncertainty |
| Full minus no episodes, post-shift hunger | +0.00016 | [−0.00380, +0.00325] | No clear hunger benefit |
| Accurate minus shuffled recall, first meal time | −0.020 s | [−0.838, +0.710] s | No clear speed benefit |

### What the controls reveal

- **Attribution.** The full model scored 94.68% accuracy with half credit for ties. It gave ambiguous probabilities on 17.38% of completed windows and claimed self-agency on 0.017% of blocked or replaced commands. Delayed commands were excluded from binary scoring. A stronger descriptive reference than 0.5 is a constant 7/9 execution probability after excluding delays, with expected Brier error about 0.173 under the assignment probabilities. Sideways drift is easy to distinguish from intended motion here. More realistic perturbations could produce different results.
- **Generalization.** Mean post-shift hunger was 0.25516 for the full model and 0.28726 for scripted behavior. The policies differ in sensor access, cadence, action resolution and exposure to interventions. This contrast cannot isolate self-modeling. Mean hunger rose by 0.03344 from the first to last ten seconds after the shift in the full model. The frozen model also had lower one-step hunger MAE (0.00892 versus 0.01196). A later study should test whether residual updates respond too strongly to externally disrupted actions.
- **Recall.** Accurate, shuffled and absent location lists produced mean first-meal times of 9.11, 9.13 and 9.12 seconds. Mean paths were 20.17, 20.24 and 20.19 m. The proportions fed within 15 seconds averaged 62.0%, 64.3% and 62.5% across seeds. The two development seeds favored shuffled lists on meal time. The held-out data were inconclusive.
- **Cost.** Mean elapsed milliseconds per simulated second were 256 for the full model and 56 for scripted behavior on the held-out runs. Concurrent CPU jobs, fixed arm order and the small sample limit performance comparisons. [Condition means](study04/means.csv) include all measured errors and timing. Raw tables are in [development](study04/dev/worlds.csv), [held-out part one](study04/held1/worlds.csv) and [held-out part two](study04/held2/worlds.csv).

### Scope and verification

The model makes bounded decisions with authored goals, observes outcomes and estimates motion attribution. The player is a separate human-controlled character. No LLM was invoked for these studies. Verbal self-reports were not a measured outcome. The functional analogies to antaḥkaraṇa cannot establish subjective experience, suffering, cidābhāsa or Brahman.

Godot 4.7.2 passed 23 headless suites and Python passed eight tests. A Linux OpenGL integration run exercised avatar manifestation, flight, witness return and the cognition inspector. The unsigned Windows x64 executable launched and loaded the first voice clip under Wine with dummy audio. Native Windows gameplay, physical audio, a live Gemini call and RTX 5050 performance remain untested.

---

# Avyakta 0.3 · Can memory across lives or food sharing reduce hunger?

Avyakta 0.3 · Exploratory simulation study · [Pilot charts](pilot/report.html) · [Full-cycle charts](long/report.html)

## Findings

**Sharing lowered hunger in both batches.** In the 400-second worlds, the mean hunger score fell from 0.2949 to 0.2871 when sharing was enabled. The fraction of resident observations near starvation fell from 0.439% to 0.071%. The mean hunger contrast favored sharing for 10 of 12 pilot seeds and all eight full-cycle seeds.

**Recall changed knowledge, with uncertain effects on hunger.** In the longer runs, retaining locations increased the time-averaged number of known sites by 3.65 trees per resident out of 16. The mean hunger contrast was small and its interval included zero. Knowing a site does not guarantee fruit will be there or that the resident can reach it first.

| Outcome and switch | 120 seconds, 12 seeds | 400 seconds, 8 new seeds |
|---|---:|---:|
| Mean hunger, sharing | −0.00948 [−0.01463, −0.00435] | −0.00775 [−0.00995, −0.00561] |
| Mean hunger, recall | +0.00083 [−0.00134, +0.00315] | −0.00242 [−0.00548, +0.00098] |
| Mean hunger, interaction | −0.00180 [−0.00823, +0.00708] | −0.00209 [−0.00867, +0.00442] |
| Near starvation, sharing, percentage points | −0.584 [−0.794, −0.361] | −0.368 [−0.485, −0.248] |
| Known sites, recall, exploratory | +1.037 [+0.969, +1.109] | +3.653 [+3.556, +3.747] |

Estimates show changes with the switch on versus off. Brackets give pointwise 95% seed bootstrap intervals. Open the HTML files locally to see the other contrasts, condition means, deaths and events. The study has no external preregistration. The site count is a post hoc check that the memory intervention actually changed what residents knew.

## Design and measures

We ran 80 offline worlds, each with 100 resident slots. Each of seeds 108–119 ran for 120 seconds in four conditions. Seeds 300–307 used the same design for 400 seconds, one full yuga cycle. The second batch changes both duration and seeds. Comparing the two batches cannot isolate an effect of duration or era. We analyze them separately.

* **Recall** copies the preceding life’s list of known fruit tree indices at rebirth. It leaves explicit memories, teacher identity and relationships behind. The usual inheritance of temperament, genes and karma still operates. A newborn can recall sites only if its prior life knew some.
* **Sharing** enables the built-in action. A donor nearby spends one food unit, reduces recipient hunger by 0.5 if it is at least 0.52 and gains karma and generosity. Switching the action off also removes its effects on movement and future choices.
* **Sampling** uses ten 0.1-second steps per second and records the post-update population every second, excluding time zero. Each death immediately starts a new life in that slot. Across both batches the simulation recorded 10,155 rebirths. The 1,856,000 resident observations are correlated within worlds.
* **Primary outcome** is the mean hunger score on the 0–1 scale, averaged over all residents and seconds. The secondary outcome is the fraction of those observations with hunger ≥0.92. It measures exposure to high hunger. Mortality is a separate count.
* **Pairing** uses a fresh world for each combination of the two switches at the same starting seed. Later random draws can diverge. Each seed contributes one contrast per effect. For sharing we average the on-minus-off differences at both recall settings. Recall uses the analogous contrast. The interaction is the recall contrast with sharing minus that without sharing.
* **Uncertainty** uses the mean across seeds and 10,000 draws with replacement of whole seed blocks, Python random seed 3621, with linearly interpolated percentile endpoints. These small sets of consecutive seeds give limited information about other initial conditions. No correction was made for multiple comparisons.

## Replication

Use Godot 4.7.2 stable and Python 3.10+ with the standard library. Run from the project directory containing project.godot. The command-line runner never creates the Gemini client. Choose fresh output paths for each simulation. The runner refuses to overwrite existing panel or run files.

```sh
godot --headless --import
godot --headless -s research/run.gd -- ../repeat-pilot 108 12 120
godot --headless -s research/run.gd -- ../repeat-long 300 8 400
python -B research/audit.py ../repeat-pilot ../repeat-long
python -B research/analyze.py ../repeat-pilot/runs.csv ../repeat-pilot
python -B research/analyze.py ../repeat-long/runs.csv ../repeat-long
python -B research/check_recall.py ../repeat-pilot ../repeat-long
python -B -m unittest discover -s research
```

To check the included data without rerunning the simulation, run `python -B research/check_recall.py research/pilot research/long`. It audits both folders before reporting site knowledge. Seed 108 was rerun under all four settings on the same Linux runtime. The run summaries and 480 observations matched byte for byte. Floating-point behavior may differ across Godot versions or platforms.

### Data guide

| File | Unit | Contents |
|---|---|---|
| panel.csv | One world-second | Seed, flags, second, outcomes, cumulative events, wildlife, young residents, tale carriers and average known sites |
| runs.csv | One world | Duration, population, time-averaged outcomes and final counts |
| contrasts.csv | One seed, outcome and effect | Within-seed difference |
| estimates.csv | One outcome and effect | Mean difference and bootstrap limits in original units |
| report.html | One batch | Standalone charts, tables and assumptions |

In panel.csv and runs.csv, age, hunger, fire, flood and war are cumulative cause-of-death counts. Wars counts conflicts. Tales counts current residents with a named teacher. Immature counts residents below 30% of lifespan. Recalled births counts only transfers of a nonempty site list. In-game CSV exports use the panel columns and can cover partial sessions. The audit expects complete batch files.

## What these experiments can tell us

The world is a small authored island. Fixed replacement, stock levels, thresholds and planner priorities could all change the result. A direct food transfer has an immediate built-in benefit to its recipient. The experiment measures how that rule plays out across a social population, including costs to donors. It cannot establish consciousness, real rebirth or general laws of human behavior.

The life inspector also shows a separate observer model. It predicts whether hunger will reach 0.60 in any of the next ten one-second samples. Four groups based on hunger and stored food start with fixed prior probabilities weighted like four observations. Each life learns only from its own completed windows. Death discards an incomplete window, which can bias the score toward survivors. The Brier score is mean squared probability error, with lower values better. Persistence predicts the current threshold status. Scores aggregate completed windows across lives. Forecasts do not direct residents or enter the treatment comparisons.

A useful next study would randomly reassign recalled site lists while preserving their length, then compare time to first meal and travel distance after rebirth against accurate recall and no recall. This would help separate the value of personally learned locations from simply starting life with more locations.

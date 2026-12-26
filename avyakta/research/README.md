# Can memory across lives or food sharing reduce hunger?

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

# From an intended action to an observed outcome

The [protocol](../PROTOCOL.md) was committed as `27e6d2b` before collecting the two panels. The [baseline](baseline/README.md) records the independent scripted replay. A separate 18-second integration smoke test on seed 904 checked the runner and all arm interfaces. It is excluded from the panels. A qualitative hunger-relief label was added before data collection. The label does not affect behavior or any registered outcome.

## Decision boundary

The adaptive model has four functional analogues of the inner instrument. Each has a narrower testable role than its philosophical namesake.

1. **Manas** gathers line-of-sight observations within 10–16 m, depending on inherited perception. The sanctuary occludes vision. Nearby tree stock saturates at two. Residents can see a nearby person's hunger flag. They cannot read another resident's memory. Stationary estimates decay for at most 18 seconds. Moving objects and hazards must be observed again. The policy receives copied values.
2. **Citta** holds up to 12 episodes per life. Retrieval weights the same action by age, proximity and confidence. Episodes store expected and observed body state, position, context, source and both requested and issued action. Rebirth discards internal state. Observer histories stay separate.
3. **Buddhi** ranks feasible commands at one-second boundaries. Fleeing immediate perceived danger takes priority. Other candidates include rest, exploration, foraging, sharing, hunting and farming. A one-step model predicts position, hunger, risk of hunger ≥0.60 at the next observation, health and food. It updates residuals by action, target proximity and food possession. Scores combine these predictions, access to resources, confidence, past episodes and a penalty for uncertainty. These utilities and initial estimates are authored. The scripted planner can access stock at known remote sites and operates on a different schedule. C versus A therefore compares policy packages.
4. **Ahaṃkāra** uses a motor prediction to estimate whether observed displacement fits the issued command. It learns stride and estimated control per action. No execution labels enter the resident. An ambiguous stationary outcome can receive probability 0.5. A separate heuristic classifies hunger relief as likely eating, likely help or uncertain. That classification was not scored.

The inspector displays the active prediction and last completed attribution. Its lower observer display separately estimates any hunger threshold crossing during the next ten seconds. The ten-second model never supplies a resident decision.

## Interventions and measurements

The engine snapshots each plan before acting and resolves ten 0.1 s ticks. At a decision boundary a compulsory migration can supersede the intention. Those windows and windows interrupted by death do not contribute prediction or agency errors. Intervention labels are assigned independently of the policy by a keyed random stream. A block holds the body still, a delay holds it for five ticks and a replacement moves it sideways. The label describes actuator assignment. Even an executed action may fail to obtain fruit, be obstructed or be redundant. This makes motor attribution a limited proxy for causal understanding.

The Brier score averages squared probability error. MAE means mean absolute error, with Euclidean distance in metres for position. Agency summaries exclude delays from binary scores. The ambiguity fraction uses all completed nonmigration commands, including delays. False agency is the proportion of blocked and replaced commands assigned self probability above 0.5. B makes no confident claims by construction. F freezes prediction-error and motor updates while permitting episodic retrieval. U removes actuator interventions, changing the subsequent trajectory. An additional deterministic test holds one observation and command fixed and changes only its execution, checking the four resulting displacements and attribution responses.

The independent ignition stream isolates the first fire choice from action draws. Fires can still spread differently. At the held-out shift all tree x coordinates flip sign, standing fruit and regrowth capacity are capped at four, burning sites clear, and the hazard schedule advances eight seconds. These combined changes cannot identify an individual causal component. The change in hunger from the first ten to the final ten post-shift seconds is a coarse recovery measure. There is no explicit time-to-recovery estimate.

Every newborn through t=45 is eligible. Eating stored food or receiving a transfer counts as the first meal. Traveled distance sums movement until the meal, death or 15 s. Unfed newborns receive the full 15 s time score even on early death. S draws replacement site indices by an independent permutation without replacement, preserving list size at each transfer. These are real alternative tree locations, so S can accidentally retain useful knowledge. Matched populations can diverge across births.

## Reproduce offline

Use Godot 4.7.2 and Python 3.10+ from the directory with project.godot. The runner refuses to replace existing raw files. The shipped study uses two held-out folders because it ran in parallel. Combining all six into one produces the same seed grouping. Wall costs vary with hardware and competing jobs.

```sh
godot --headless --import
godot --headless -s research/study.gd -- ../rep/dev 41000 2 60 A,B,C,D,F,U,N,R,S 0
godot --headless -s research/study.gd -- ../rep/held 51000 6 60 A,B,C,D,F,U,N,R,S 30
python -B research/summarize.py ../rep ../rep/dev ../rep/held
python -B -m unittest discover -s research
```

Run `python -B research/summarize.py ../reanalysis research/study04/dev research/study04/held1 research/study04/held2` to regenerate tables from the shipped CSVs. The runner accepts subsets of arm letters, a starting seed, number of seeds, duration and shift second. Zero disables the shift. Scripted transfer controls always run without a shift. The original runner in research/run.gd remains the 0.3 compatibility path.

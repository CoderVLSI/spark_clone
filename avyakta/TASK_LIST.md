# Avyakta 0.4 — Antaḥkaraṇa / causal self-model research backlog

**Owner direction (26 Dec 2026):** Continue the Avyakta experiment as an offline, falsifiable simulation of functional faculties analogous to Advaita's inner instrument (antaḥkaraṇa). Do not conflate behavioral intelligence, self-modeling, or self-report with subjective consciousness (cidābhāsa). The original handoff is preserved below with the implemented 0.4 pilot tasks marked. See [results and limitations](research/README.md), the [locked protocol](research/PROTOCOL.md) and [replication steps](research/study04/METHODS.md).

**Branch:** `avyakta` in `CoderVLSI/spark_clone`. Project root is `avyakta/`, not the unrelated SproutSaga firmware on `main`. Reviewed baseline commit `f191aa43a489970d5ab2fdadea49be7a6b365491` (Avyakta 0.3). Preserve the existing Windows build, home save, 100-resident island, deterministic offline experiments, and prior research results.

## What exists already

- `sim/world.gd`: fixed 0.1 s steps, per-resident hunger/health/food, perception-dependent discovery of tree locations, a four-entry short-term memory, temperament, scripted `_plan` action priorities, movement and social effects; optional Gemini action/thought overrides are bounded and disabled in research trials.
- `sim/forecast.gd`: per-life ten-second hunger-risk estimates learned from completed observed windows; compares Brier error against persistence. **Observer-only; predictions do not affect residents' actions.**
- `sim/lineage.gd` and `sim/tradition.gd`: separate family and previous-life records, memory reset on rebirth, inherited tendencies, social learning, and observer-held highlights. The observer archive is not resident-accessible autobiography.
- `research/`: 80 offline worlds with 100 resident slots each, seeded 2×2 recall/sharing design, data audit, seed-block bootstrap, reproducibility checks. Do not overwrite these datasets or reinterpret their hunger outcomes as evidence of consciousness.

## Philosophy-to-engineering mapping (functional analogy only)

| Vedānta concept | Proposed software analogue | Not claimed |
|---|---|---|
| Manas (mind) | Integrate sensory evidence, attention and competing possible actions | Simulated perception is not proof of subjective feeling |
| Buddhi (intellect) | Compare action-conditioned predictions, estimate uncertainty, learn from prediction error | Computation is not necessarily awareness |
| Citta (memory) | Resident-owned episodic memory, learned associations and retrieval | Archive access or stored data alone is not experience |
| Ahaṃkāra (I-maker) | Learn a model of this resident's body, action effects and history, separating self from non-self | A self-model or use of “I” is not proof of a conscious self |
| Sākṣin / Cit | Conceptual distinction: the unchanging witness is not a simulated module | Don't equate engine, observer, electricity, LLM, or numerical state to Brahman/cidābhāsa |

Scriptural context: *Dṛg-Dṛśya Viveka* 6–7, 16 (reflection of consciousness in the inner instrument; empirical jīva); *Praśna Upaniṣad* 3.3 and Śaṅkara bhāṣya (prāṇa, mind, karma and embodiment); *Brahma Sūtra* 2.3.50 and 3.2.18–20 with Śaṅkara bhāṣya (reflection analogy). These motivate the conceptual distinction; they do not assert that digital agents can or cannot possess subjective experience.

## P0 — Protect the baseline and make an experiment harness

- [x] Run the existing offline suites and a fresh baseline simulation using Godot 4.7.2. Record exact commit, seed, duration, configuration, Godot version, and test results. Preserve all previous experiment outputs.
- [x] Leave `world._plan` original behavior available as an explicit `scripted` policy. Add a feature-switch architecture for `adaptive` and component ablations. Do not change old home saves silently; migrate schema reversibly, or use separate research saves.
- [x] Keep research fully offline; do not require Gemini, API quota or external services. No unsolicited calls or secret handling. A simulated resident has no external tools or real-world authority.

## P1 — Agent-local inner-instrument model

- [x] Add a small resident-owned observation interface (e.g. `sim/cognition/observation.gd`). Include perceived nearby landmarks, food estimates, dangers, other residents, own position/body signals and confidence. Limit perception by range and occlusion/available evidence. Do not pass hidden global facts (including remote fruit stock or future hazards) to the adaptive policy. The world may retain authoritative truth for evaluation only.
- [x] Implement `manas`: integrate noisy or incomplete observations, choose attention targets, maintain per-observation timestamp and confidence. Distinguish observed versus inferred state; age out stale evidence.
- [x] Implement `citta`: bounded structured episodic memory (time, place, observed context, attempted action, expected and actual outcome, source and confidence), plus learned summaries. Retrieve relevant events for decisions instead of merely showing narrative highlights. Maintain clear instance/life ownership and never leak observer-only records into cognition.
- [x] Implement `buddhi`: a compact learnable action-conditioned model of next hunger, hunger risk, position, food and health. Candidate actions include existing forage/rest/explore/flee/share (plus existing ecology actions where supported). Start with tabular/linear online dynamics or Bayesian counts; compare predictions with outcomes and update after observed transitions. Evaluate uncertainty and predicted utility for competing feasible actions. Use a bounded planning horizon and explicit safety constraints for the fictional world; do not hardcode philosophical conclusions into reward or dialogue.
- [x] Integrate forecast into *resident decisions* while preserving `sim/forecast.gd` as independent measurement. An observer-only probability estimate must not be called resident awareness. Record predictions before actions/outcomes; no leakage of future state or ground-truth probabilities.
- [x] Implement `ahaṃkāra`: an initial, learned self/world distinction (body state, action history, agency and causal expectation). Track which action the resident actually issued, not merely which was requested; distinguish self-caused consequences from external environment changes and other agents' actions. Do not use a hardcoded “I am conscious” flag, scripted self-recognition, or LLM roleplay as evidence.
- [x] Separate memories/tendencies retained across new lives from this life’s knowledge. Treat any recall/karma transfer rule as an experimentally manipulated simulation assumption, not evidence supporting literal rebirth. Preserve the current parent-versus-prior-life identity distinction.

## P2 — Falsifiable tests before more visuals

- [x] Write precommitted hypotheses, primary outcomes, stopping rules, seed count and effect-size analysis before collecting new results.
- [x] Compare (A) unchanged scripted baseline; (B) adaptive world predictor without causal self-model; (C) full adaptive model including causal self-model; (D) full model with episodic memory disabled/shuffled. Add targeted no-attention or no-prediction-error-learning ablations if useful. Hold sensors, resources, action set, outcome utility, and computation budget as comparable as feasible.
- [x] Use paired initial seeds and preferably separate random streams for exogenous weather/hazards vs agent actions so policy changes do not silently alter the comparison. Report independent world/seed as unit, not millions of correlated resident samples. Use held-out seeds and held-out environment changes; report uncertainty and negative outcomes.
- [x] Agency intervention: design trials where an intended action is executed, blocked, delayed, or unexpectedly replaced by a world event. Measure prediction error, self-vs-external attribution accuracy against independent world instrumentation, and whether the model updates correctly. Include ambiguous trials and calibrated uncertainty rather than forced claims.
- [x] Novelty/generalization: relocate fruit, change hazard timing and change resource availability after training. Compare adaptation speed, time to first meal, hunger, health, prediction Brier/MAE, false agency claims and computational overhead against baseline. Run counterfactual action/frozen-policy controls to isolate causality.
- [x] Memory intervention: compare correct prior-life location information, shuffled equal-length locations, and no recall; measure first-meal time and path distance (building on the documented 0.3 follow-up). Separate memory retrieval benefit from location-list size.
- [x] Distinguish self-model accuracy, behavioral autonomy, learning, and verbal self-report. An LLM that says "I feel hunger" is not evidence; validate only against independently recorded predictions and interventions. Do not claim to detect actual suffering, consciousness, sentience, cidābhāsa, or Brahman.

## Deliverables and acceptance gates

- [x] Modular, tested Godot source and versioned save migration; old scripted model remains selectable for replay.
- [x] Headless runner with configurable policy/ablation/seed/horizon, reproducible CSV or JSONL for each world and summarized results. Add tests for observation bounds, action attribution, no future leakage, per-life memory ownership, model update/persistence, deterministic seeded replay, and all prior suites.
- [x] Observatory UI showing resident-owned predictions, confidence, memories and action attribution separately from the external observer forecast; label these as simulated internal states.
- [x] Write research/README update with exact methods, seed-level results and limitations, including failures. Report which Windows/native rendering and physical-device tests were not run; don't present an unverified binary as tested.
- [x] Produce the next Windows release only after a working, tested implementation; preserve old releases and keep the project offline-capable.

**Pick up P0, then P1 (one small resident end-to-end), then scale to the 100 residents and P2.** The goal is to build testable functional analogues of the antaḥkaraṇa, not to engineer a metaphysical proof or manufacture claims of subjective awareness.

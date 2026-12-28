# Inquiry • four parallel islands

Open the **U** panel to compare four populations of 100 residents each. The game creates independent worlds with the home seed and pauses the home simulation. **U** or **Esc** returns home. Reopening the panel resumes the comparison. The comparison stays in memory until the game exits. Export before restarting.

| Key | Control |
| --- | --- |
| 1–4 | Inspect a population |
| Left, Right | Follow a resident slot across lives and worlds |
| Tab | Switch between attachment, fear, gifts, inquiries, rebirths and sleep |
| Space | Pause or resume |
| F | Cycle 1×, 2×, 4× and 8× requested speed |
| R | Restart with the same seed |
| N | Restart with the next seed |
| E | Export up to the latest 3,600 sampled seconds to `user://research/inquiry-*.csv` |

## What changes across populations

The first two groups draw on the story of Śambara's creations in the Yoga Vāsiṣṭha. Their names identify experimental conditions. Each group contains the same initial roster of ordinary residents.

| CSV arm | Population | Starting attachment | Update rule |
| --- | --- | --- | --- |
| 0 | Dāma, Vyāla, Kaṭa | 0 | Acquisition through encounters with needs, danger and others |
| 1 | Bhīma, Bhāsa, Dṛḍha | 0 | The same acquisition rule, plus regular self-inquiry |
| 2 | Ordinary residents | 0.22 | Acquisition and occasional reflection for one seventh of residents over twenty simulation seconds old |
| 3 | Associative learners | 0 | Salience weighted by pain, prediction surprise, receiving food or giving it away. No supplied inquiry questions or spiritual motifs in the decision model |

Arm 2 also runs on the home island, where teaching may invite additional reflection. All four comparison arms use the scripted ecology, a common fire schedule and identical initial draws. They do not receive player interventions, new geological events or Gemini plans. The ordinary cultural simulation still maintains story records in all arms. Those stories do not influence the associative controller. Once behavior diverges, locations, encounters and later draws can differ. A seed matches initial conditions and fire ignition draws, with no guarantee of identical experience.

## What the model does

Each resident tracks attachment to the body, possessions, bonds, standing and survival. Hunger, pain, carrying food, sharing, social contact and fleeing change those weights. A question during inquiry identifies the strongest attachment and reduces its weight and the current fear signal. Questions are authored. Responses to them are programmed. Reluctance to part with food can lead a resident to wait, while generosity and affiliation can motivate gifts. Fear and caution expand the distance at which a resident avoids hazardous pools.

Vāsanās are represented by decaying caution, kindness and gathering skill. Death transmits a fraction of these scalar values to the next life. Skill expands the range at which fruit trees can be discovered. No coordinates, dreams, explicit memories, relationship keys or questions pass through this mechanism. The island's pre-existing inheritance of generosity, boldness and cumulative karma also remains active.

The three modeled states draw on the Māṇḍūkya Upanishad. During each staggered 60-second cycle a resident can dream for six seconds and enter deep sleep for six more. Danger or hunger can interrupt rest. Dreams combine the latest salient danger or gift with a local image. The last dream stays available in the current life, including after waking. The same hunger predictor and bodily state continue through sleep. The panel shows the hunger difference between sleep onset and waking in percentage points. None of these mechanisms establishes subjective experience.

## Reading the data

Every island advances in 0.1-second steps. Rendering can slow the requested rate on a busy machine. CSV rows record the baseline at second zero and subsequent whole seconds. The chart shows up to 120 seconds. The CSV arm numbers start at zero. The selection keys start at one.

- **attachment** is the population mean of the five equal-weighted signals. **fear** is the mean of the residents' bounded fear signals. Both are fractions.
- **shares**, **reflections**, **rebirths**, **dreams** and **awakenings** are cumulative event counts. **asleep** counts current dreamers and deep sleepers.
- **predictions** counts completed one-second forecasts of a resident's own hunger. The predictor learns hunger changes for each combination of current action, food availability and whether hunger exceeds 0.45. It uses an exponential update with gain 0.23.
- **hunger_mae** is cumulative mean absolute prediction error. **persistence_mae** scores the same observations using unchanged hunger as the prediction. First observations and interrupted lives do not contribute. Empty fields mean there is no completed forecast yet.

Investigate indirect effects such as differences in sharing or survival across several seeds. The model explicitly reduces attachment during inquiry, so lower attachment alone cannot validate a philosophical claim. Use the seed as the unit of replication. Consecutive samples from one run are correlated.

Run `godot --headless -s tests/test_minds.gd` from the project root to check determinism, matched populations, sleep, inheritance, saving and CSV export.

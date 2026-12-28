# Avyakta 0.6 · The Living Bhūloka

[Windows x64 ZIP](https://github.com/CoderVLSI/spark_clone/raw/refs/heads/avyakta/windows/Avyakta-0.6-Windows-x64.zip) · [Regional map](references/bhuloka.png) · [Village](references/village.png) · [Opening](references/creation.png)

[Research methods and results](research/README.md) · [Life archive](references/kinship.png) · [Family](references/family.png)

![Entering the Mandakini valley at dawn](references/valley.png)

## Start on Windows

Extract the ZIP and run Avyakta.exe. The executable is unsigned and contains the game data, music and six English voice clips. It can run offline. The project uses Godot 4.7.2 with the OpenGL compatibility renderer. The Windows build was smoke-tested under Wine on Linux. Native Windows and RTX 5050 performance have not been measured.

In the opening, a seeker asks how one light can appear in many lives. This is an original artistic interpretation drawing on Narayana traditions and Chidabhasa. The settlement simulation is an experiment with programmed rules. It cannot establish subjective consciousness.

## Walk the Mandakini valley

After the opening, press **B** in your body. If you see the island from above, press **P**, then **B**. Follow the arrow on the lower left. It turns with the camera and points directly toward your objective. You may need to go around a wall or tree.

1. Use **WASD** and the mouse. Look for lotus flowers floating over piles of cedar. Stand within three metres and press **E** at three different piles.
2. Follow the arrow to the river between the pairs of lamps. Press **E** at either bank to build a bridge. You can also swim by walking into deep water.
3. Visit the temple, fort and cave in any order. Hold **Shift** to climb steep ground. Near the cave, send three pulses with **F** while the guardian is within six metres. If you lose all your strength, you return to the pass with your progress intact.
4. Use **E** to light each lamp. Each flame restores your strength and adds a higher note to the bell sequence.

![The completed bridge at the crossing](references/bridge.png)

Press **V** for first person, **C** to cycle four robe colours and **B** to return to the island. **F5** saves your journey. On relaunch you resume on the island and **B** brings you back to your saved valley position.

The valley is a separate 136 × 114 m walking area. Your island body rests while its 100 residents continue their lives. Soma’s discoveries add a hut, hall and tower outside the fort. The walkers and deer in the valley follow scenic routes and do not enter the research records. Residents on the island now use three animated human models, with changing head proportions and hair as they age.

The island and valley share a compressed sky clock. A day takes four simulation minutes, the moon cycles over eight days and the six seasons span 24 days. The first solar eclipse peaks at 532 simulation seconds. These cycles affect the lighting, clouds and mist. The simulation keeps its existing drought and flood rules.

## Try the Māyāsura experiment

After the opening, press **Y** from your avatar, witness view or the observatory. This pauses the island and opens a separate offline experiment inspired by the two generations in the Yoga Vāsiṣṭha. Two carriers attempt a delivery each round. Three models decide which route to take. Watch how quickly their estimates change when the safer route switches after round 12.

![The three models at round 19 in the in-game experiment](references/maya.png)

Press **V** to switch between charts and a 3D replay of the latest round. The replay reads the recorded deliveries and leaves the model decisions unchanged.

![A delivery round in the 3D replay](references/maya-stage.png)

Try seed 108. At round 19 pause with **Space**. Press **X** to replay the same events with cargo losses instead of deaths. Press **H** to let a different person finish the duty, then try **X** again. Check which route each model picks. The risk chart tracks delivery failures and the Keep rows track availability of the same carrier.

Use **← / →** to step, **R** to replay, **N** for a new seed, **F** for speed and **E** to export both decision rules into the local research folder. Press **Y** or **Escape** to resume the previous view. [Read the pilot results and limitations](research/maya05/README.md).

## Manifest at the sanctuary

A new game begins with the creation sequence. Press Space to skip it. You appear in a separate body at the sanctuary. A world resumed from 0.3 opens in witness view. Press **P** to enter your body or leave it. The avatar is a fictional expression of the Source. The simulation tracks its position, health, hunger, fruit, lives and gifts independently of the 100 resident slots.

| In your body | Effect |
|---|---|
| WASD / Shift / Mouse | Walk, run and look around |
| B / C | Enter the valley or return to the island / change robes |
| V | Switch between first and third person |
| E / Q | Pick fruit within 3 m of a tree and eat from your inventory |
| T | Hear the nearest resident's written creation story within 4 m |
| F | Give one fruit to a nearby hungry resident who can remember the gift |
| G | Fly over the 16 × 16 km region in subtle form. E and Q change altitude. G returns to the island |
| Space / H / F5 | Pause, hide the interface and save |
| P or Escape | Return to witness view and release the mouse |
| L | Leave your body and open the observatory |

Gold dots mark trees with fruit. Fire, deep water, floods and starvation damage the body. When it dies you reappear by the sanctuary, keeping the gift count and losing carried fruit. Witness view and flight suspend your body's needs while island life continues. Flight is a survey of regional terrain. Walking and interactions take place on the home island and in the valley.

## Inspect simulated cognition

Press **L**, then **C** to start a fresh offline trial. Use the left and right arrows to visit residents. **J** switches between the cognition screen and charts, **L** shows the island, and **B** in the lab returns home. Press **Space** to freeze a decision for inspection. The home world keeps its scripted rules. You cannot enter trials as a player.

The adaptive resident predicts one second ahead and estimates how well movement matches its command. The external observer below it predicts a different outcome over ten seconds. Accuracy can be checked against the simulator's independently assigned interventions. See the [study design](research/PROTOCOL.md) and [results](research/study04/summary.md).

![One resident's simulated attention, motor attribution, episodes and external forecast](references/cognition.png)

## Run a scripted experiment

Press **L**. The observatory tracks hunger, food transfers, causes of death and cultural transmission. Choose a condition with **1–4** or click it. Press **Enter** to save and freeze home, then start an offline trial with 100 residents. The default seed is 108. Trials use the same local decision rules as the command-line experiment.

| Arm | Pass known tree locations to the next life | Allow food sharing |
|---|---|---|
| 1 · Home rules | No | Yes |
| 2 | Yes | Yes |
| 3 | No | No |
| 4 | Yes | No |

Use **L** to switch between the charts and the island. In the observatory, **N** increments the pending seed. **Enter** replaces any active trial. **B** returns to the frozen home world. **E** exports the last 3,600 one-second observations of the current session to the research folder inside the save directory. Trial worlds are temporary. Closing during a trial leaves the home save intact. The graph covers the last 180 seconds.

To trace a story, select a resident with Tab and press **K**. Follow the storyteller back to an older life, then compare that path with the resident’s parents and previous incarnation. Click to follow a link. Backspace retraces your path. Tab switches residents. K or Escape resumes viewing the island.

![The life archive shows the parents, previous life and storyteller of one resident](references/kinship.png)

## Witness controls

| Key | Effect |
|---|---|
| P | Manifest or return to witness view |
| Space or Escape in the opening | Skip |
| R | Replay creation without advancing the simulation |
| Mouse wheel / right drag / WASD | Zoom, orbit and pan |
| 1 / 2 / 3 | Reset to island, overhead, sanctuary |
| Click a resident or Tab | Follow a life, inspect hunger, health, family and stories |
| I | Toggle life records and ten-second hunger forecasts |
| K | Open the life archive and freeze time |
| L | Open the observatory and trial controls |
| [ / ] | Browse earlier lives and return to the current one |
| M | View settlement territories, migration, language and wars |
| G | Switch between the regional terrain and the home island |
| Space / F / H | Pause, change simulation speed, hide interface |
| F5 | Save to disk in desktop play |

## Persistence

A saved world resumes on launch. Autosave runs every 60 simulation seconds and on normal window close. Saves include random generator state, memories, family records, crops, wildlife, territories and the simulation clock. The previous snapshot serves as a fallback when the primary file is damaged. Version 0.6 writes bhuloka-v4.save and bhuloka-v4.save.bak in %APPDATA%\Godot\app_userdata\Avyakta. If neither exists, the app reads a legacy bhuloka-v2.save or its backup from 0.2 or 0.3. The legacy files remain untouched. To start over, close the app and move all four files to a backup folder. Saves made in flight resume at the body.

## What the simulation does

- **Land.** Press G to survey a procedural 16 × 16 km terrain mesh with mountains, coasts and inland channels. The gold marker indicates home. Colored expedition markers illustrate routes for established countries. They are schematic and do not transport residents or goods. The detailed simulation runs on the central 96 m island. Additional lokas and full planetary terrain are outside this build.
- **Survival.** The island has 16 fruit trees, 24 moving deer slots, eight plots, fire, droughts and floods. Hunters track deer, and a refuge protects the last four. Foragers collect seeds. Residents plant and harvest grain. Drought slows growth. Use F to observe several generations.
- **Families.** The population is held at 100. When a life ends, a new one begins. An eligible nearby adult pair can become parents. Contact builds bonds, and close kin are excluded. Offspring inherit a blend of vigor and perception with variation. If no couple qualifies, a new founder fills the slot. Biological inheritance is separate from a resident's rebirth tendencies and karma. The observer retains selected highlights, while the new resident starts without the past life's explicit memories.
- **Culture.** Three original origin tales vary with life stage and the four yugas. An older resident can teach a younger listener. The four eras last 160, 120, 80 and 40 simulated seconds. The in-world stories are written, separate from the voiced opening.
- **Settlements.** A community needs enough residents and discoveries from gathering, sowing and harvesting to unlock its hut, hall and watchtower. Migration and food pressure can lead to conflict and treaties. Customs, four-word dialect changes, discovery prerequisites and war rules are authored. Buildings have no collision interiors.

## Optional Gemini

Gemini is the only language model. Offline action selection works through local algorithms. If GEMINI_API_KEY is set when launching, simulated observations including memories and creation stories are sent to Google. Keep the key outside the project and use a private desktop environment. The game never needs an ElevenLabs key for playback.

GEMINI_MODEL defaults to gemini-3.5-flash-lite. Override it with a compatible model available to your account. AVYAKTA_DAILY_LIMIT defaults to 15 attempted batches per rolling 24 hours, with up to 10 residents each, a one-minute minimum interval and backoff. Set it to 0 to disable calls. [Check provider quotas](https://aistudio.google.com/rate-limit). The local ledger cannot guarantee free usage.

## Development

Open project.godot with Godot 4.7.2. The assets are already included. To rebuild from source, run the following in this directory with matching Godot export templates installed.

```sh
godot --headless --import
godot --headless --export-release "Windows Desktop" ../Avyakta.exe
for test in tests/test_*.gd; do godot --headless -s "$test"; done
```

The opt-in command below measures one live batch of ten agents using the same rate limiter and may consume API quota. The offline tests mock Google responses. No live request was sent during this build.

```sh
godot --headless -s tests/benchmark_gemini.gd
```

## Assets

[Environment concept](references/island.png) · [Prop concept](references/props.png) · [Original Blender kit](art/kit.jpg)

Regenerate models from Blender 4.3.2 using each script in art. The living script makes rigged people and deer. Idle and walk animations are selected at runtime.

```sh
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/build.py
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/settlement.py
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/living.py
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/valley.py
```

Run `python art/soundscape.py` with NumPy to regenerate the river loop and bell.

The English opening uses ElevenLabs v4 with Sudha - Warm, Clear. Running python cinema/narrate.py with the elevenlabs or ELEVENLABS_API_KEY environment variable and ffprobe installed regenerates only missing clips and consumes credits. Rebuild the original ambient music using python cinema/score.py with NumPy, then encode dawn.wav as dawn.ogg with FFmpeg.

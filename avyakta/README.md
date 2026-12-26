# Avyakta 0.3 · The island observatory

[Windows x64 ZIP](https://github.com/CoderVLSI/spark_clone/raw/refs/heads/avyakta/windows/Avyakta-Windows-x64.zip) · [Regional map](references/bhuloka.png) · [Village](references/village.png) · [Opening](references/creation.png)

[Research methods and results](research/README.md) · [Life archive](references/kinship.png) · [Family](references/family.png)

![The island observatory at 96 seconds in a baseline run](references/observatory.png)

## Start on Windows

Extract the ZIP and run Avyakta.exe. The executable is unsigned and contains the game data, music and six English voice clips. It can run offline. The project uses Godot 4.7.2 with the OpenGL compatibility renderer. The Windows build was smoke-tested under Wine on Linux. Native Windows and RTX 5050 performance have not been measured.

In the opening, a seeker asks how one light can appear in many lives. This is an original artistic interpretation drawing on Narayana traditions and Chidabhasa. The settlement simulation is an experiment with programmed rules. It cannot establish subjective consciousness.

## Run an experiment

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

## Controls

| Key | Effect |
|---|---|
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

A saved world resumes on launch. Autosave runs every 60 simulation seconds and on normal window close. Saves include random generator state, memories, family records, crops, wildlife, territories and the simulation clock. The previous snapshot serves as a fallback when the primary file is damaged. To start over, close the game and move both bhuloka-v2.save and bhuloka-v2.save.bak from %APPDATA%\\Godot\\app_userdata\\Avyakta to another location. Version 0.3 reads 0.2 snapshots and resumes the world with fresh forecast histories. A legacy record may lack a storyteller link. Back up both files before upgrading if you want to return to the older version.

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
```

The English opening uses ElevenLabs v4 with Sudha - Warm, Clear. Running python cinema/narrate.py with the elevenlabs or ELEVENLABS_API_KEY environment variable and ffprobe installed regenerates only missing clips and consumes credits. Rebuild the original ambient music using python cinema/score.py with NumPy, then encode dawn.wav as dawn.ogg with FFmpeg.

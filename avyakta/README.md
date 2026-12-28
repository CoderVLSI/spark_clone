# Avyakta 1.0 · The four islands

[Windows x64 ZIP](https://github.com/CoderVLSI/spark_clone/raw/refs/heads/avyakta/windows/Avyakta-1.0-Windows-x64.zip) · [Regional map](references/travel-chart.png) · [Story journal](references/regional-journal.png) · [Village](references/village.png) · [Opening](references/creation.png)

[Research methods and results](research/README.md) · [Life archive](references/kinship.png) · [Family](references/family.png)

![A local conversation about the visitor](references/voice-chat.png)

## Start on Windows

Extract the ZIP and run Avyakta.exe. The executable is unsigned and contains the game data, music and six English voice clips. It can run offline. The project uses Godot 4.7.2 with the OpenGL compatibility renderer. The Windows build was smoke-tested under Wine on Linux. Native Windows and RTX 5050 performance have not been measured.

In the opening, a seeker asks how one light can appear in many lives. This is an original artistic interpretation drawing on Narayana traditions and Chidabhasa. The settlement simulation is an experiment with programmed rules. It cannot establish subjective consciousness.

## Talk to a resident

On the island, walk within four metres of a resident and press **Enter**. In witness view, click someone or press **Tab**, then **Enter**. Type a message and press **Enter** to send. Each suggestion fills the input so you can edit it first. **Esc** closes the conversation and cancels a pending reply. The world pauses while you chat.

Ask “How did the world begin?” or “What do you remember about the earthquake?” The resident can draw on their life stage, creation story, recent memories, region, language, needs and nearby hazards. You can read responses as text or start a microphone session. You can keep talking with the same resident during that life. The game keeps up to eight exchanges per resident in memory for this session. A new life starts a fresh thread. Dialogue cannot execute commands or change the simulation.

**Gemini** identifies a model response. **Local** identifies scripted dialogue. Check **Local replies only** to keep questions on the device. The game also uses local replies if Gemini is unavailable or a request fails. For live chat, see [Optional Gemini](#optional-gemini) below.

### Speak with Gemini Live

1. Set **GEMINI_API_KEY** as a user environment variable on your own Windows PC. Use a key from [Google AI Studio](https://aistudio.google.com/apikey). Restart the game after changing it. Never distribute your key.
2. Allow desktop microphone access in Windows Privacy settings. Use headphones to prevent feedback. Open a resident conversation with **Enter** and click **Start voice**. Wait for **Mic on**, speak, then pause to hear the answer. You can interrupt a spoken response.
3. **Stop voice**, **Esc** or switching away from the app ends audio capture. A session closes after three minutes. Closing a session discards queued audio. You can continue using text.

Starting voice sends microphone audio and the selected resident’s simulated background to Google. Only the microphone is streamed. The game requests input and output captions, plays the returned audio and keeps completed captions in its session history. It does not write recordings or transcripts into world saves. A new voice connection begins with current resident facts. Previous text conversations are excluded from the voice setup.

The default voice model is **gemini-live-1**. Six preset voices rotate across residents and lives. Voice instructions reflect fear, generosity and life stage. Each connection attempt uses one local request allowance. The provider meters actual usage separately. Google lists free and paid access, subject to availability and account quotas. See [Live models](https://ai.google.dev/gemini-api/docs/live), [WebSocket protocol](https://ai.google.dev/gemini-api/docs/live-api/get-started-websocket) and [pricing](https://ai.google.dev/gemini-api/docs/pricing#gemini-live-1). **GEMINI_LIVE_MODEL** can select another compatible BidiGenerateContent model such as **gemini-4-live**. Duplex 1 requires the different Live Interactions protocol. This build uses turn-taking with interruption.

### Try one life

On the home island, follow a person with **Tab** in witness view or approach them as your avatar. Press **O** to open the Source panel. It pauses the island. In witness view the arrow keys change the selected person. **O** or **Esc** closes it.

| Key | Intervention |
| --- | --- |
| **1** | Restore health, remove hunger and clear a pending war wound. |
| **2** | Ask a self-inquiry question. The resident revisits it during the next 30 simulation seconds. A deeply sleeping resident must wake first. |
| **3** | Bless this life once. On the next death the resident returns at the shrine before rebirth, retaining relationships and memories. |
| **4** | Place a floating lotus with four fruit. Each second one hungry resident within five metres can eat. Up to eight offerings can coexist. |
| **5** | Teach the resident where every island fruit tree grows. |
| **6** | Appear as a traveller or reveal yourself. While disguised, interventions do not directly spread beliefs about the Source. |

![The Source panel](references/source.png)

The home population models attachment to bodily safety, possessions, relationships, reputation and survival. Experience changes fear and the likelihood of sharing. During waking, dreaming and deep sleep, needs can still interrupt rest. Dreams combine personal experiences with creation tales. Rebirth carries decayed inclinations toward caution, kindness and gathering skill. The new resident starts without the old dream, relationships or remembered locations.

### Compare four populations

Press **U** on the island. Four independent populations of 100 begin from the same seed. Choose **1–4** to inspect a population. **Tab** changes charts, **F** changes speed and **E** exports CSV samples. **U** or **Esc** returns to the saved world. See [Inquiry methods and assumptions](research/INQUIRY.md).

![Four independent worlds](references/inquiry.png)

The metrics describe programmed behavior. For example, self-inquiry directly reduces an attachment variable. The comparison can reveal consequences for sharing or survival. It cannot demonstrate subjective awareness or liberation.

### Watch settlements change

Residents build homes, farms, roads and temples according to local needs and available labour. Roads increase travel speed. Crops fill granaries. Cities can form councils or kingdoms with different succession rules. Encounters, loss, dreams and the visitor influence how residents weigh competing explanations of the world. Individuals exchange these authored ideas. Ask two people what they believe and compare their answers.

![Island districts, roads and rivers](references/civilization.png)

## Earthquakes, lightning and eruptions

The home island issues a warning every 42 simulation seconds. The events rotate through three hazards. A ring marks the danger area in the world and on the avatar compass. Get outside it before impact. Residents can flee, remember the event, suffer injury or die and be reborn. Lightning and eruptions can burn fruit trees while the island is dry. A flood puts out the fires.

In avatar or witness view on the home island, use these keys to start an event early. In witness view the camera frames the affected site. Each trigger advances the cycle and schedules the next warning 42 simulation seconds later. Let the current event finish before starting another.

| Key | Hazard | Warning | Impact | Radius |
| --- | --- | --- | --- | --- |
| **7** | [Earthquake](references/earthquake.png) | 4 s | 6 s | 18 m |
| **8** | [Lightning](references/lightning.png) | 3 s | Three strikes over 3 s | 12 m |
| **9** | [Volcanic eruption](references/volcano.png) | 6 s | 12 s | 16 m |

![A volcanic eruption near a settlement](references/volcano.png)

The effects include thunder, ground rumble, a volcanic plume and a small camera shake. The eruptions leave volcanic cones and earthquakes leave dangerous fissures. Floods redirect streams and can initiate migration. The [island terrain](references/geology.png) and displacement counts persist in saves. The terrain and flow rules are simplified and limited to the home island. **F5** saves an ongoing disaster. Earlier saves load with the new systems initialized. Scripted trials, adaptive trials and the Māyāsura study exclude chat and these new hazards. The life archive records the new causes of death. Historical research CSV columns remain unchanged.

## Set sail

![Returning to the home island by sail](references/harbour.png)

After the opening, press **Z** on the island to launch just off its south beach. You can also walk through the surf, swim out past the rocks and press **Z** in open water. Use **W** to drive forward, **A/D** to turn, **S** to brake or reverse and the mouse to orbit. **Z** puts you back in the water. Swim toward the temple to come ashore. **G** takes off into flight.

![Sailing across Bhūloka](references/sailing.png)

The wind readout shows the direction the wind travels, clockwise from north. You move faster with a following wind. Oars allow progress into a headwind. Shallows stop the hull, so reverse and turn or swim to shore. The sail, oars and wake are procedural animations. The helm uses a simplified speed and heading model. The boat is portable and can be relaunched in deep water. **F5** saves its position, course and speed.

## Carry fruit and stories

1. Open the chart with **M**, choose a station with **2–5**, then press **X**. Walk to the central lamp.
2. Press **E** when a delivery is available. Each parcel removes one fruit from the fullest eligible tree in the station’s region and leaves at least one fruit on the tree. Only one parcel can be carried at a time.
3. The destination is selected for you. Press **X** to fly there, then **E** by its lamp to deliver. The hungriest eligible resident without stored food receives the fruit. If nobody there needs food anymore, you may receive a new destination or keep the parcel for later.
4. Press **T** to collect a local creation story. On the island press **R** within four metres of a resident to retell a collected story. The selected regional entry has priority. A listener remembers the retelling once per region per life, preserving their original teacher.

![Fruit ready to deliver at the lamp](references/parcel.png)

These interventions affect the saved home world. The offline experiments keep their original rules and exclude player actions.

## Travel through Bhūloka

After the opening press **M**, **2**, then **X**. If you are in witness view, press **P** first. The chart plots a course to Amara. You fly over the regional terrain and land beside its grove. Walk onto the round platform and press **T** to read a creation story. A lotus blooms above the lamp when the journal records the story.

![A route from the island to Amara on the regional chart](references/travel-chart.png)

| While travelling | What happens |
|---|---|
| M | Open or close the regional chart. From the island or valley, this also begins flight. |
| 1–6 / Tab | Select the island, Amara, Tirava, Soma, Vela or Mandakini. Tab cycles through them. |
| X | Fly to the selected destination and land automatically. Press again to cancel in midair. |
| WASD / mouse / Shift | Travel, look around, fly faster or run. Hold Shift to climb steep ground. |
| E / Q / Enter | Rise, descend or land at the current location. Landing at sea starts a swim. |
| G | Take off from land or water. In flight, return to the island body. |
| V / C / H | On foot, change perspective, change robes or hide the display. |
| T | Record or reread the story at a station lamp. |
| M then J | Open the story journal. Use 2–5 to browse entries and J to return to waypoints. |
| Space / F5 | Pause or save. Opening the chart alone leaves the island clock running. |

The four stations reflect the four island societies. Amara has a spreading tree, Tirava a watchtower, Soma a meeting hall and Vela a shrine. Each station samples the first current resident of that region when you first ask for a story. The journal keeps their name, life number, regional language and the text you encountered. The figure at the lamp represents the region. It does not count as a new resident. Two regions can tell versions of the same traditional tale.

![A story from Tirava at the watchtower](references/story-station.png)

The full 16 × 16 km regional surface supports walking, climbing and swimming. Walking follows the same triangles drawn in flight. Forest, rock and meadow patches load near the traveller and can appear abruptly at the edge of the loaded area. The terrain is stylized and steep in places. The detailed island and Mandakini now occupy the regional world. Walk across their boundaries or land directly from flight. The controls and local interaction rules switch as you cross. Close to shore, the water depth uses an approximation of the beach profile. You may notice a short pause when a detailed area first loads.

## Walk the Mandakini valley

![Mandakini from the air](references/valley-air.png)

![Entering the Mandakini valley at dawn](references/valley.png)

After the opening, press **B** in your body. If you see the island from above, press **P**, then **B**. Follow the arrow on the lower left. It turns with the camera and points directly toward your objective. You may need to go around a wall or tree.

1. Use **WASD** and the mouse. Look for lotus flowers floating over piles of cedar. Stand within three metres and press **E** at three different piles.
2. Follow the arrow to the river between the pairs of lamps. Press **E** at either bank to build a bridge. You can also swim by walking into deep water.
3. Visit the temple, fort and cave in any order. Hold **Shift** to climb steep ground. Near the cave, send three pulses with **F** while the guardian is within six metres. If you lose all your strength, you return to the pass with your progress intact.
4. Use **E** to light each lamp. Each flame restores your strength and adds a higher note to the bell sequence.

![The completed bridge at the crossing](references/bridge.png)

Press **V** for first person, **C** to cycle four robe colours and **B** to return to the island. **F5** saves your journey. A save made in the valley reopens there. **G** takes you into flight above your current position.

The valley sits on a northern plateau at 1,420 m. You can climb out to the surrounding terrain. Your island body rests while its 100 residents continue their lives. Soma’s discoveries add a hut, hall and tower outside the fort. The walkers and deer in the valley follow scenic routes and do not enter the research records. Residents on the island now use three animated human models, with changing head proportions and hair as they age.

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

Gold dots mark trees with fruit. Fire, deep water, floods and starvation damage the body. When it dies you reappear by the sanctuary, keeping the gift count and losing carried fruit. Your island body rests during witness view, regional travel and the valley pilgrimage. The island population keeps living while you travel.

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

A saved world resumes on launch. Autosave runs every 60 simulation seconds and on normal window close. Saves include random generator state, memories, family records, crops, wildlife, territories and the simulation clock. The previous snapshot serves as a fallback when the primary file is damaged. Version 1.0 writes bhuloka-v4.save and bhuloka-v4.save.bak in %APPDATA%\Godot\app_userdata\Avyakta. If neither exists, the app reads a legacy bhuloka-v2.save or its backup from 0.2 or 0.3. The legacy files remain untouched. To start over, close the app and move all four files to a backup folder. Saves made in flight resume in manual flight at the saved position. Press X to continue to the selected destination. Previous saves without regional data start on the island.

## What the simulation does

- **Land.** Press G to survey a procedural 16 × 16 km terrain mesh with mountains, coasts and inland channels. The gold marker indicates home. Colored expedition markers illustrate routes for established countries. They are schematic and do not transport residents or goods. The detailed simulation runs on the central 96 m island. Additional lokas and full planetary terrain are outside this build.
- **Survival.** The island has 16 fruit trees, 24 moving deer slots, eight plots, fire, droughts and floods. Hunters track deer, and a refuge protects the last four. Foragers collect seeds. Residents plant and harvest grain. Drought slows growth. Use F to observe several generations.
- **Families.** The population is held at 100. When a life ends, a new one begins. An eligible nearby adult pair can become parents. Contact builds bonds, and close kin are excluded. Offspring inherit a blend of vigor and perception with variation. If no couple qualifies, a new founder fills the slot. Biological inheritance is separate from a resident's rebirth tendencies and karma. The observer retains selected highlights, while the new resident starts without the past life's explicit memories.
- **Culture.** Three original origin tales vary with life stage and the four yugas. An older resident can teach a younger listener. The four eras last 160, 120, 80 and 40 simulated seconds. The in-world stories are written, separate from the voiced opening.
- **Settlements.** A community needs enough residents and discoveries from gathering, sowing and harvesting to unlock its hut, hall and watchtower. Migration and food pressure can lead to conflict and treaties. Customs, four-word dialect changes, discovery prerequisites and war rules are authored. Buildings have no collision interiors.

## Optional Gemini

Gemini is the only language model. Offline action selection works through local algorithms. If GEMINI_API_KEY is set when launching, simulated observations including memories and creation stories are sent to Google. Keep the key outside the project and use a private desktop environment. The game never needs an ElevenLabs key for playback.

GEMINI_MODEL defaults to gemini-3.5-flash-lite. Override it with a compatible model available to your account. For live text chat, set the GEMINI_API_KEY environment variable and relaunch the game. Each online message sends Google your prompt, the selected resident’s simulated context and up to three recent Gemini exchanges with that resident in this life. Avoid entering sensitive details. Local dialogue stays on the device. The local chat switch only affects conversation. Background planning has a separate role and may still run.

AVYAKTA_DAILY_LIMIT defaults to 15 attempts per rolling 24 hours shared by text chat, Live connections and background planning. The last fifth of the budget, rounded down, is reserved for conversation. At the default cap, background planning can use at most 12 requests. Each planner request covers up to ten residents. The planner waits a minute after a request. You can send follow-ups as replies arrive. Failed and cancelled attempts count. Text and planning requests back off after service errors. Voice sessions never reconnect automatically. Set it to 0 to disable calls. [Check provider quotas](https://aistudio.google.com/rate-limit). The local ledger cannot guarantee free usage.

## Development

Open project.godot with Godot 4.7.2. The assets are already included. To rebuild from source, run the following in this directory with matching Godot export templates installed.

```sh
godot --headless --import
godot --headless --export-release "Windows Desktop" ../Avyakta.exe
for test in tests/test_*.gd; do godot --headless -s "$test"; done
```

The opt-in command below measures one live batch of ten agents using the same rate limiter and may consume API quota. Offline tests use mock Google responses and a local WebSocket with synthetic audio. Live Google access, real microphone capture and the actual sound of a Gemini voice were not tested in this build.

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

Run `python art/soundscape.py` with NumPy to regenerate the river loop, bell, sailing ambience and three disaster sounds. Both water loops use forward looping in Godot.

The English opening uses ElevenLabs v4 with Sudha - Warm, Clear. Running python cinema/narrate.py with the elevenlabs or ELEVENLABS_API_KEY environment variable and ffprobe installed regenerates only missing clips and consumes credits. Rebuild the original ambient music using python cinema/score.py with NumPy, then encode dawn.wav as dawn.ogg with FFmpeg.

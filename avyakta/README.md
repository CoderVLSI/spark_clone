# Avyakta · The first island

![Godot island render](references/godot.png)

One hundred simulated lives share a small island. Follow a resident through hunger, wildfire, floods, ageing and rebirth. The opening dialogue is an original meditation inspired by the Upanishads and Narayana traditions. Its image of one moon reflected in many ripples evokes Chidabhasa. It is an artistic interpretation. Simulated behavior does not demonstrate subjective experience.

## Play on desktop

Import this folder's project.godot into Godot 4.7.2, wait for asset import and press F5. The GLBs, music and all six English dialogue clips are included. No account, Blender install or local language model is needed to play. This project runs independently of SproutSaga.

| Control | Action |
| --- | --- |
| Space or Escape during the opening | Skip to the island |
| R | Replay the opening without resetting the population |
| 1 / 2 / 3 | Home, island overview, sanctuary |
| Right drag, wheel, WASD | Orbit, zoom, pan |
| Click an inhabitant or press Tab | Follow a life, inspect health, hunger, karma and recent memories |
| Space in the world | Pause |
| F | Cycle 1×, 4× and 16× |
| M | Open or close the live territory map |
| H | Toggle the overlay |

Try **2**, then **F**. The first fire starts at simulation second 15. Orange rings mark its reach. Flooding begins at second 32. Press Tab to follow a resident across lives.

## Watch societies form

![Atlas](references/atlas.png)

Press M and F to watch four regions develop. Rings mark influence rather than hard borders. A migrant changes home on arrival. The map reports population, speech, drought, wars and treaties. Press M again, then Tab to read a resident’s account of creation.

- Initially the island shares a four-word vocabulary. Communities with at least five residents begin building at 10 seconds. At 24 seconds, they develop regional customs and vowel shifts. At 40 seconds, they can form countries and change consonants. The invented languages are small rule-based lexicons, with names and changes defined in sim/society.gd.
- Drought, fire and hunger can prompt migration. Scarcity can also spark a 12-second conflict between neighboring countries. Encounters can cause up to two deaths per war, followed by a treaty and a 20-second truce. Wars are simulated through rules and the map, without combat animations.
- The population starts at different ages. Child, youth, adult and elder versions of three original tales use seed, clay and ocean imagery. A nearby older storyteller can pass on a tale. Each teller adapts the ending to the current yuga. The yugas repeat in 160, 120, 80 and 40 seconds for Satya, Treta, Dvapara and Kali respectively. These are accelerated artistic periods. The six spoken lines in the opening are separate from these written stories.
- The island is a prototype for one Bhuloka. The other lokas and a full planet are outside this build. The settlements are scenery with no building collisions.

## What runs

- A fixed 0.1 s step, 100 agents, 16 fruit trees, three dangerous pools and recurring fires. Wildfires spread every three seconds until the surge extinguishes them. A tree loses its available food when it burns. Agents can remember injury, flee, forage, rest, share food and explore.
- Hunger and damage reduce health. Lifespans range from 120 to 260 simulated seconds. Death creates a new life with the same ID, inherited generosity and boldness with variation, and a persistent sharing score called karma. Explicit memories clear. These rules are experimental design choices.
- The playable area is about 96 m across. Mountains, sea and floating islands are scenery. The opening planet is a shader. Earth-scale streaming, additional lokas, save files, character rigs and invented tools are future work. The current agent bodies move as rigid meshes.
- The CPU simulation works offline. Gemini is the only optional language model. Its output is constrained to five actions and a short line of dialogue. Survival reflexes can override a plan. This prototype does not test independent philosophical discovery.

## Optional Gemini

For personal desktop use, set GEMINI_API_KEY in the environment before launching Godot. Keep the key outside the project. When enabled, the app sends batches of up to ten simulated observations including memories to Google's Gemini API. Leave the variable unset to stay offline. Never distribute a client with embedded credentials.

- GEMINI_MODEL defaults to gemini-3.5-flash-lite. Override it with a compatible model available to your project.
- AVYAKTA_DAILY_LIMIT defaults to 15 attempts per rolling 24 hours. Set 0 to disable. The local ledger is user://gemini_requests.json. The cap applies to one local installation and does not guarantee free usage. Check [your actual quotas](https://aistudio.google.com/rate-limit).
- One attempt per minute at most, with backoff. Late replies from a previous life are ignored. No live Gemini call is required by the tests.

## Art and sound

[Landscape concept](references/island.png) · [Prop concept](references/props.png) · [Blender model sheet](art/kit.jpg) · [Agent view](references/follow.png) · [Overview](references/overview.png)

Rebuild the five original models with Blender 4.3.2 from this directory. Add the optional suffix `-- --kit` to render the model sheet.

```sh
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/build.py
blender -b -t 2 --factory-startup --python-exit-code 1 -P art/settlement.py
```

The procedural opening uses cinema/creation.gdshader and transitions into a live camera approach. English dialogue uses ElevenLabs v4, Sudha - Warm, Clear. Playback is local. To regenerate missing clips only, run `python cinema/narrate.py` with ffprobe installed and the elevenlabs or ELEVENLABS_API_KEY environment variable set. This sends the dialogue to ElevenLabs and consumes credits. The original drone score can be rebuilt with NumPy and FFmpeg.

```sh
python cinema/score.py
ffmpeg -i cinema/dawn.wav -c:a libvorbis -q:a 4 cinema/dawn.ogg
```

## Verify

```sh
godot --headless --import
godot --headless -s tests/test_world.gd
godot --headless -s tests/test_fire.gd
godot --headless -s tests/test_gemini.gd
godot --headless -s tests/test_integrated.gd
godot --headless -s tests/test_opening.gd
godot --headless -s tests/test_atlas.gd
godot --headless -s tests/test_society.gd
godot --headless -s tests/test_tradition.gd
```

To save four stills to the Godot user data directory on a graphical desktop, run `godot -- --capture`. This bypasses the intro and Gemini.

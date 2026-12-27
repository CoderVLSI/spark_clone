# Compatibility record

The reference checkout was `888bca23dd7b8779e3b9832d21f7ee32c414f993`, the task-list update on top of 0.3 (`f191aa43a489970d5ab2fdadea49be7a6b365491`). The Linux binary reported `4.7.2.stable.official.ed1daf0bf`. Gemini was disabled. No network services were used in these runs.

From the unmodified project, we imported the project headlessly and ran all 17 existing Godot test scripts individually. [Test messages](tests.txt) include 17 passes. We generated a new four-world baseline with this command.

```sh
godot --headless -s research/run.gd -- /path/to/fresh-folder 108 1 120
```

Each world used the original scripted rules with 100 residents, 0.1 s steps and one end-of-second observation. The four conditions in order were sharing only, sharing with recall, neither and recall only. The new runs.csv and panel.csv (480 observations) matched the seed-108 prefix of the published 0.3 pilot byte for byte. The same command on the updated default engine reproduced both new files byte for byte.

A 0.3 save made at 9.5 s with seed 108 was read by the new archive and run for four more seconds. After matching the time increments, its snapshot equaled a fresh 0.4 scripted world advanced by the same increments. An initial comparison with a single 13.5 s advance failed exact snapshot equality. Use the same input increments for exact comparisons, since the snapshot includes fractional time left in the fixed-step accumulator.

# Rooklight

A Garmin Connect IQ watch app, built and checked with mj (monkeyjump), a headless watch simulator. Before changing it, read the monkeyjump skill: `skills/monkeyjump/SKILL.md` in the folder `mj version` prints.

- Debug build: `mj build .`. Release build: `mj build . --release` (uses `release.jungle`, writes `bin/release/Rooklight.prg`).
- Run and look: `mj run . "wait 3s; tap 233 384; wait 400ms; tap 233 131; wait 2s; press enter; wait 4s; tap 104 309; tap 233 233; tap 233 158; wait 2s; shot out/after.png; expect view.pose == 0"`.
- Time it: `mj perf bin/release/Rooklight.prg "wait 1s; tap 233 384; wait 400ms; tap 233 131; wait 2s; press enter; wait 4s; tap 104 309; tap 233 233; tap 233 158; wait 1s" --budget 33.3`. Keep a gain with `mj perf-suite perf.json --write`.
- Diagnostics (`println`, counters) go inside `if (DIAGNOSTICS)`, which the release build compiles out.

# Differential physics tests

Run a round from the r-engine checkout with a release executable that supports `--physics on`. Choose an output directory outside the tracked source tree. The first command below tests seeds 0 through 199. The other two commands reduce divergent seeds and capture the resulting regression scenarios.

```sh
node tools/physics/fuzz/run.mjs round --out ../round-0 --r-engine ./target/release/r-engine --seed 0 --count 200
node tools/physics/fuzz/run.mjs minimize --out ../round-0 --r-engine ./target/release/r-engine
node tools/physics/fuzz/run.mjs promote --out ../round-0 --r-engine ./target/release/r-engine --limit 20
```

`round.json` records the seeds, mechanism weights and source hashes. The Luau lives under `inputs/`. Each file in `fixtures/` contains the paired observations or identifies their full archive object by SHA-256. To move a round between machines, copy the referenced objects and set `R_ENGINE_PHYSICS_ARCHIVE` to their archive root. Look up a seed in `ranked.json` for its status and measurements. The `scores/` directory retains reports by executable hash and harness version. Repeat a command with the same output directory to reuse completed work. Pass `--allow-legacy` to exercise a build that predates the solver.

Each round covers the mechanism list in order, then repeats mechanisms according to the supplied weights. The seed determines shapes, material properties, poses, controls and interacting bodies. Truss dimensions follow the two-stud grid. The largest initial scenes contain 56 loose bodies plus a floor and optional ballast. The longest observation window is 54 frames.

The runner submits one shared Studio capture at a time with two takes. New captures request the per-frame free-body witness and creation timestamps. A recorded pair remains available for replay on later executables. The physics runner checks frame coverage and timing before accepting a pair. The scratch batch moves back under `.cache/` after measurement. Use `--raw <directory>` to share a raw take cache across rounds.

Use `round --recorded-only` with the original round arguments to score its archived fixtures on another r-engine build while Studio is busy. The ranking lists missing or stale fixtures, and the command exits nonzero while any are unresolved.

To print the exact Luau from a recorded round, run `node tools/physics/fuzz/run.mjs generate --seed 42 --out ../round-0`. This uses the recorded generator version and weights. Omit `--out` for a new unweighted seed.

## Ranking and reduction

The physics harness compares each traced part's position, linear velocity and angular velocity on each frame of an ordinary scene. FUZZ reads the largest signed excursion for each component beyond that frame's Roblox interval after float rounding. Event counts use the same interval across takes. If Roblox fires once and three times, an r-engine count of zero contributes one missing event. `missingOrExtra` orders the seeds by firings outside that interval.

The numerical ranking divides each excess by the larger of the observed spread and one unit of the quantity. Each finding gives its original units and both Roblox values. For a rotation at the first differing frame, `referenceTake` identifies the native pose used as the zero-angle reference for all three measurements. A trajectory lower bound subtracts the largest Roblox spread from r-engine's largest distance to take 1 for the same part and quantity. These maxima can occur at different frames. For chaotic scenes and scenes whose Roblox trajectories separate, FUZZ uses the harness's measured endings. If the harness identifies distinct outcome classes, each finding retains the ordered native values and the take numbers used for the class comparison.

`minimize` removes parts and their constraints, tries simpler shapes and values, drops inputs and shortens the run. Each accepted edit must reproduce the same role, observable and direction. For a numerical witness, the minimum retained excess is one tenth of the original, bounded above by one measurement unit and below by the smaller of one millionth of a unit and the original excess. Errors leave the candidate unverified. A completed reduction has no remaining edit in that search that preserves its witness. With `--limit N`, the runner gives each mechanism a turn and starts with its shortest failing scenes. Use `--first 108 --limit 1` to reduce seed 108 on its own, or increase the limit to share the capture batch with other failing seeds.

When both original takes establish the same creation residue on the role that showed the difference, `minimize` compares every edit at that residue. It reuses matching recorded pairs and keeps separate scores and fixtures for the same script measured at other residues. For example, an edit of seed 294 matched at residue one and diverged at residue two. Use `minimize --recorded-only` to repeat the search from retained pairs. Edits without a matching pair remain pending.

`promote` captures two fresh takes for each selected minimum and checks its witness again. When all search takes share a verified creation residue, the new Studio session requests that residue and the scorer checks it on the role that showed the difference. Other minima use the ordinary capture clock. Named Luau files go in `tools/physics/scenarios/fuzz/`, with truth in the corresponding `expected/fuzz/` directory. If several seeds reduce to the same scene at the same measured phase, `regressions.json` records each originating seed, its owner and whether its own witness reproduced against those two takes.

If the fresh pair falls below a seed's signed cutoff, the checkpoint retains that measurement. Run `minimize` again to search from the original scene. It skips the rejected edit for that seed. If the original itself also fails its independent check, the checkpoint records the variation across native captures.

Run `audit` on a later executable with the original round directory and `--revision <source-commit>`. It scores the named cases using their checked-in fixtures. A passing case records a fixing commit when the immediate parent reproduced the same witness using the same fixture and harness. A first passing observation after a gap records the tested revision.

When replaying a measured startup phase, the runner includes `R_ENGINE_PHYSICS_BIRTH_TICKS` and `R_ENGINE_PHYSICS_WORLD_PHASE` in the score cache key. The ranking records the supplied variables in `clockInputs`. Rankings, confirmed cases and audit histories for a selected clock are also kept under `<round>/clock/<settings hash>/`.

Use a new seed range and the previous ranking for the next round.

```sh
node tools/physics/fuzz/run.mjs round --out ../round-1 --r-engine ./target/release/r-engine --seed 200 --count 200 --weights ../round-0/ranked.json
```

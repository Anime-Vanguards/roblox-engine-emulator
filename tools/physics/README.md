Run `node tools/physics/run.mjs` from the ree checkout to score the physics scenarios.

Each scenario builds the same scene in ree and in a playing Roblox client or server. A *take* is one Roblox recording. The runner compares ree’s poses, velocities and events with at least two takes per captured scenario. The scoreboard tells you which recordings came from the checkout and which came from the shared archive.

The motion witness records full-precision DistributedGameTime at scene creation, PH0 and PH1, then at every PostSimulation. It timestamps each scripted PH.part or Instance.new body and records Workspace entry separately, including cloned descendants. Each raw role retains 17-digit position, velocity, gravity and callback dt through the final PH. The X displacement and gravity impulse measure fine-equivalent elapsed time. With stable zero gravity, a free witness moving at 15 studs/s travels 1/16 stud per fine tick. The scoreboard labels those frames `horizontal displacement` and leaves the integration stride unknown. For older fixtures, set `REE_PHYSICS_TRUTH_CACHE` to the original raw cache. An ordinary run verifies the original sample digest and role clock before using the horizontal channel. `restore group/name` saves the qualified series for replay elsewhere. Vertical displacement distinguishes one 1/60 integration from four 1/240 integrations when its precision permits. Held and unresolved frames are explicit. The extra live part can affect whole-world awake counts. Use ordinary capture for uninstrumented counts and exclusive timing.

Since December 2, 2026, an exact trajectory can differ by up to eight binary32 ULPs at the larger magnitude. Absolute floors are 1e-6 stud for position, 1e-6 stud/s for linear velocity, 1e-6 rad/s for spin and 1e-5° for orientation. The report counts bit-exact results separately and gives maximum ULP differences by quantity. Chaotic scenarios use their observed outcomes.

When a take records the scene’s DistributedGameTime, `run` and `explain` use its creation residue and full callback schedule on a phase-aware ree release. Each result identifies the native takes, effective ree clock, and first differing quantity. Earlier captures with a measured birth count can use `--birth-ticks 4` through `7` on a count-aware release.

## Commands

| Command | Result |
| --- | --- |
| `node tools/physics/run.mjs` | Scores the corpus and prints the totals and worst case. |
| `node tools/physics/run.mjs capture` | Captures each new or changed scenario twice in one playing Studio session. |
| `node tools/physics/run.mjs capture seed/ball-drop --takes 3` | Replaces that scenario’s truth with three new takes. |
| `node tools/physics/run.mjs explain seed/ball-drop` | Shows ree and each Roblox take side by side at the first difference. |
| `node tools/physics/run.mjs perf` | Scores the corpus, measures tagged scenarios and obtains any missing Roblox timings in one exclusive session. |
| `node tools/physics/run.mjs perf vehicles measure-contact/tower-mass` | Times named scenes or groups regardless of tags. It reuses exclusive Studio timings from fixtures or the local cache and queues one exclusive session for the missing measurements. |
| `node tools/physics/run.mjs perf --ree-only group/name --json local.json` | Measures three one-worker ree runs locally. The JSON includes each role’s PH frame, wall time in nanoseconds, simulated delta and host conditions. This command uses only the ree executable and scenario source. |
| `node tools/physics/run.mjs capture --perf seed/ball-drop` | Refreshes the exclusive Roblox timing measurements for that scenario. |
| `node tools/physics/run.mjs capture --independent-clock group/name` | Adds a second free body with a different initial vertical speed. The score keeps the primary body’s measured time, records both advances when their strides differ, and identifies each ambiguous frame that the second body helps resolve. |
| `node tools/physics/run.mjs bodies take.json --body name --out body.ndjson` | Exports every PH for the named part from a witnessed raw take, including its position, rotation matrix and velocities. Omit `--body` to select all parts. |
| `node tools/physics/run.mjs capture --birth-witness group/name` | Records an unforced cube through every PH, including its creation time, pose, velocity, gravity, callback dt and measured physics steps. |
| `node tools/physics/run.mjs capture --birth-witness --creation-residue 0,1,2,3 group` | Records each scene created at every listed residue, one shared session per residue, and stores all residues' takes in one fixture. A rerun records only the residues the local truth cache still lacks. All selected scenes need the same playing role. |
| `node tools/physics/run.mjs compact` | Verifies the complete references, archives them by SHA-256, and repacks the repository’s CI selection. |
| `node tools/physics/run.mjs restore group/name` | Rebuilds a fixture from its original raw cache. Existing takes must match every observation, event and cadence value. This can recover signed zeros from older fixtures without starting Studio. |

Build the default executable with `cargo build --release --locked`. The runner looks in `target/release/`. Use `--ree <path>` for another build. Scenario arguments accept a group, a full name or a unique basename. A full run writes `tools/physics/scoreboard.md` and `tools/physics/scoreboard.json`. A selection prints its result. Use `--json <file>` or `--out <directory>` to save a selection.

## Next Generation Physics Solver

Add `--solver nextgen` to `capture`, `clock`, `run`, `explain` or `perf` to work with Roblox's Next Generation Physics Solver (`Workspace.NextGenerationPhysicsSolver = Enabled`) instead of the solver every other fixture records. Its truth lives under `tools/physics/expected/nextgen/` and its raw takes under their own cache key, so the two never mix. A nextgen run writes a scoreboard only with `--out`, and CI still checks the legacy truth only.

A nextgen capture runs Studio 0.749.0.7491426, the build the beta ships in. The new solver's results differ between 0.747 and 0.749 from the first contact frame, while legacy truth stays on 0.747. The capture writes the property into the capture place and checks the binary place before launch. It also sets the beta and rollout-property flags for every role. Studio switches solvers only with the rollout-property flag on. With the flag set, `Disabled` and `Default` stay on the legacy solver bit for bit. Before the first scene, each role reads the property back and runs a light ball on a stiff spring. The ball holds at the spring's free length under nextgen and leaves the world within a frame under legacy. A failed witness stops the capture.

Roblox updates the Studio flag cache, and flags outside the solver family can change nextgen results. A nextgen capture therefore reads one pinned flag file in place of the shared cache, through the simulator's `ROBLOX_SIM_FLAG_FILE`. The file is a complete copy of `StudioAppSettings.json`, named by its SHA-256 under `<truth cache>/flag-files/`, or set `REE_PHYSICS_FLAG_FILE`. The capture checks the file's hash against the pin in `solver.mjs` before launch. After the session, it checks that every role's log reports reading that file with that hash. A fixture's `studio` field holds the build, the solver and the start of the file's hash, and its `solver`, `build` and `flagFile` fields repeat them. Every take also records the witness and provenance hashes of the solver and simulation flags. Legacy captures keep reading the shared cache and record the hash each role read.

## Write a scenario

Put a Luau file under `tools/physics/scenarios/<group>/`. The runner supplies `PH` to both engines. In the first comment, give the frame count and context. Optional tags are comma-separated. The optional Studio version accepts `0.747` or the full pinned build. Create the scene in code. The run starts at a Heartbeat, samples the initial state at frame 0, and samples each subsequent frame at PostSimulation.

```luau
-- physics: frames=90 context=server tags=flight studio-version=0.747
local brick = PH.part({ Name = "Brick", Position = Vector3.new(0, 40, 0), CanCollide = false })
PH.trace(brick)
PH.at(10, function() brick.AssemblyLinearVelocity = Vector3.new(12, 0, 0) end)
PH.run()
PH.note("end-height", brick.Position.Y)
```

- `PH.part(properties, parent?)` creates a Part, or the supplied `ClassName`, and sets its parent last. The default parent is Workspace.
- `PH.trace(part, label?)` records position, quaternion, linear velocity and angular velocity. `PH.traceModel` follows a model’s PrimaryPart or HumanoidRootPart. `PH.traceHumanoid` records state, floor material, movement direction and Jump. Give each traced item a unique label.
- `PH.at(frame, fn)` runs an action before that frame’s physics. `PH.watch(signal, label, formatter?)` records each firing and returns its connection. `PH.note(label, value)` records a value at the current frame. The runner flushes final notes when the scenario returns.
- `PH.frame()` gives the frame number. `PH.rng` is a fresh Random seeded with 1 for each run. Call `PH.run()` once. If you pass a count to `PH.run(frames)`, use the header’s count.
- `context=client` runs in a playing client. `server` runs in a playing server with character autoload disabled. `loopback` runs both sides. Use `--- server` and `--- client` on separate lines after any shared setup. Each side calls `PH.run()`. Use a replicated instance or a remote in the scenario to coordinate the two sides when its outcome depends on replication.
- The capture session reuses its worlds. The runner disconnects PH watches, removes the scene’s new roots, and restores gravity, the fallen-parts height and Workspace attributes. A scenario that changes other persistent service settings or creates its own tasks restores them before returning.

## Capture and compare

The reference build is Studio 0.747.0.7471481. The runner checks its executable version before launch and verifies the native session result after shutdown. On another machine, set `REE_PHYSICS_QUEUE`, `REE_PHYSICS_SIM` and `REE_PHYSICS_STUDIO` to the queue script, session CLI and Studio executable.

Motion captures use a shared session on the acknowledged 60 Hz frame clock. A server-only batch starts without clients. In a mixed session the first client leads and the server acknowledges every tick. A moving test part checks 13 fixed physics intervals on each role before the first scene runs. A rejected request or failed displacement check stops the capture and writes the reason to `clock.json`. The runner checks the leader’s frame log and the following server’s acknowledgment at shutdown. If the leader records `lockstep_late` or `clock_overrun` during capture, the worker stops its simulator, keeps the failed session under `lost-sessions/`, and relaunches in the same queue slot. It reuses takes already attested by healthy sessions and stops after three launches without progress.

Exclusive performance captures use the normal clock and retain the full timing window. Historical motion fixtures identify their original clock and cadence. To compare the spinning cube on both clocks in an exclusive session, use `node tools/physics/run.mjs clock --json clock.json`.

If Studio stops partway through a batch, use `capture --resume <diagnostics-directory>` with the path printed after `Capture diagnostics`. The runner checks the source, clock and native session result before it imports a completed take. It can recover takes recorded before job timeout 623 when a companion ended with native status 64 and exit code 0. If the cache supplies both takes, recovery finishes locally. Any missing takes go back to Studio. Each pair uses the same clock, and each loopback take keeps its server and client together.

Capture sessions disable working-set trimming. Normal-clock clients use the simulator?s default idle-parking clock during startup. Shared jobs get 300 wall-clock seconds per request. If a job exceeds that deadline (native 623), the runner verifies the Studio build, retains completed takes, and relaunches in the same reservation. Each new take records why its role used the selected clock. The diagnostics directory keeps the earlier native reports under `lost-sessions/`.

The shared workstation has these tools installed. A package can identify its captures in the queue, for example with `REE_PHYSICS_QUEUE_WHO=phys-scenarios-games`. The runner builds the binary place from the empty XML source before opening Studio.

The runner validates every take before replacing `tools/physics/expected/<group>/<name>.json`. A missing page, incomplete frame sequence or script error invalidates that take. Native failures other than an isolated job timeout invalidate the session. Each fixture identifies the Studio build, scenario and prelude. Changing either Luau file makes the fixture stale. Run `capture` to refresh it.

Format 3 stores the float32 words of each column with an XOR, first-difference or second-difference predictor and Brotli quality 11. Decimal residuals preserve values originally calculated in Luau at higher precision. A string table keeps labels and textual observations visible. The packed records retain the original frame, order, multiplicity and spelling of numerical observations.

The checkout includes complete references for every protected match, the five seeds and a selection of other scenarios. Larger references use a format 4 manifest that identifies the complete local object by SHA-256 and byte count. Both sources supply all frames and all takes for a scored scenario. Each score identifies its source. With the local archive missing, a clean checkout runs the scenario, reports its unavailable reference and checks the full bundled regression set. An unavailable reference can never earn a match. A new match is bundled before it enters the protected list. Use `--out <directory>` to save a report for an incomplete checkout.

Set `REE_PHYSICS_ARCHIVE` to a shared archive root when moving between machines. The runner verifies files under `objects/<first two digest characters>/<sha256>.json`. Set `REE_PHYSICS_TRUTH_CACHE` for the separate raw take cache. `capture --pending` writes the current fixture format and `capture --resume <directory>` accepts held takes. `compact` aims below 5 MB for the repository selection while the 20 MB ceiling remains in force. Exclusive timings stay available to the named performance command.

Use `compact --decimal group/name` when a fixture needs human-readable numbers in the repository. Later captures preserve that choice.

The scoreboard lists errors and divergences first. Position and velocity errors are Euclidean distances from take 1. Linear velocity is in studs/s and angular velocity in rad/s. Rotation error is the shortest angle between orientations. The JSON includes each label’s first frame past tolerance, maximum and final errors, Roblox’s spread, and matched event offsets in frames. A positive offset means ree fired later. The row’s `missing` array lists the engine members ree reported as missing. You can read it even before the first capture.

The **Error distribution** table gives cumulative counts below 0.001, 0.01, 0.1 and 1 stud, the median peak, the median first divergent PH and the share first diverging after PH60. Each change uses matched source and fixture hashes on the same measurement grid as the previous diagnostic. The ten largest observed peaks carry the package scopes responsible for reviewing those cases. A frozen diagnostic points `diagnostics/latest.json` at its report.

With `capture --independent-clock`, two unforced, noncolliding cubes start with the same horizontal speed and different vertical speeds. In the measured 196.2-gravity cases, the first cube’s integration rate changed near speeds of 40 and 140 studs/s. On those transitions, horizontal travel and the published gravity impulse could differ by one or two 1/240-second ticks. The second cube crosses the bands on different frames and can confirm the interval. Each take retains both readings.

The **Time alignment** column gives the clock used for each role. A verified 60 Hz frame clock uses the original samples. On the normal clock, each take starts at PH0 and accumulates its own recorded PostSimulation deltas. The scorer samples these trajectories at ree’s 1/60 s times. It interpolates position and velocity linearly, interpolates rotation along the shortest quaternion arc, and holds humanoid states and inputs until the next sample. A gap containing a change between present and gone remains uncertain. Final errors and between-take spreads use the last common grid frame. A curved path, impact or sudden input between two observations can affect the interpolated result. `explain` shows the bracketing native frames and the interpolation weight.

Authored notes compare by PH checkpoint and order when all runs’ PH intervals overlap. JSON keeps differences at other checkpoints as observations and lists their PH indices. For a spontaneous event, the original PH identifies an interval in which the callback fired. JSON gives both source PH indices and the range of possible time offsets in seconds. A boundary event or an unobserved tail remains visible in the coverage metadata. A difference in the covered interval can establish divergence. A matching prefix requires full coverage before it can enter CI’s protected list. A legacy motion reference without an identifiable clock can verify PH0. Run `capture group/name --takes 2` to replace it with a timed pair.

| Status | Test |
| --- | --- |
| Exact | Every scored component agrees with every take to one float32 unit in the last place. Quaternion angle uses a rounding allowance of 0.0000137°. |
| Within spread | Each value lies inside its observed range plus rounding. The rotation’s distance from every take fits the largest angle between takes. Categorical values must occur in a take. |
| Diverged | At least one value, event or outcome falls outside those limits. |
| Error | The run failed, the trace was incomplete, or current truth was unavailable. |

Add `chaotic` to the scenario’s header tags to compare each part’s final position, movement and settling. Movement means travel over 0.01 studs or rotation over 0.1°. Settling is the start of the final five or more consecutive frames at or below 0.01 studs/s and 0.01 rad/s. Four quarter-run means of squared linear speed describe how motion changed over time. The score also checks notes, event counts and payloads. The JSON retains trajectory errors and event offsets for diagnosis.

Each part’s `componentExcess` records the largest excursion for each position, linear velocity and angular velocity component. A negative excess is below every Roblox take at that frame. Each entry gives the PH frame, the component, ree’s value and the ordered Roblox values. An empty object means all comparable samples fit the observed intervals to float32 rounding.

The runner also compares outcomes when untagged Roblox takes disagree. It switches when a part disappears in some takes, the spread in its resting rotation exceeds 45°, or its position spread exceeds both 2 studs and 10% of its measured travel. Distinct groups of final values become outcome classes. Ree must reproduce a combination seen together in Roblox, including that class’s final positions, movement and observations. If paths separate and meet again, the runner compares the measured range of endings. The JSON keeps the trajectory errors in both cases.

The scoreboard shows how many takes produced each outcome. For example, one of three ten-cube stacks toppled. Each class has a 95% Wilson interval in JSON. The suggested `capture … --takes 21` gives a worst-case margin of about 20 percentage points for a single class frequency across independent takes. It cannot rule out rarer outcomes.

Add `perf` to the header tags to include the scene in the default performance suite. The window starts at frame 1. For a scene with 600 frames of setup, add `perf-from=601` to the header to exclude them. Roblox timing begins after PreSimulation actions and ends before PostSimulation sampling. The raw capture retains each frame’s duration and available physics counters. The fixture records the minimum and maximum moving primitive count across that window.

Use `perf-cohorts=idle@1-70,walking@101-170` to report separate timing windows. The bounds are inclusive PH frame numbers. The JSON timing series contains `[PH frame, wall nanoseconds, simulated delta in seconds]`. Studio nanoseconds come from the recorded phase seconds. Ree releases with the host timer provide native nanoseconds. Each cohort uses its own elapsed and simulated time in each take before the runner compares medians.

The fixture can store timing triples with Brotli compression. The score JSON expands every triple. An older timing fixture can recover its frame series from the local raw cache when its scenario, prelude, frame window and recorded totals agree.

`perf measure-humanoid/walking-cost` reads two archived server takes and two archived client takes. Each contains nine 70-frame windows with workload and movement observations. Its timing fixture records the measured program’s source and prelude hashes separately from the scenario used for ree. The report compares those same 630 PH frames and retains the movement witness for each population. A pose scoreboard still needs its own full trace pair.

The runner enables `--physics on` when the executable supports it. For `perf`, it sums the host time spent inside the solver across the declared frames. A skipped step contributes its measured entry cost. On older builds, ree repeats fresh scenes and reads wall milliseconds from the sampled physics zone. The ratio divides the median ree time by the median Roblox time. A ratio of 0.25 means four times as fast. Timing a diverged scene describes the work that build performed.

Timed ree processes use one Rayon worker. Each sample records whole-machine CPU use during that run and the host scheduler mode and interaction state at each end. A scheduler can supply a live JSON file through `REE_PHYSICS_HOST_STATUS`, with a string `mode` and an optional boolean `interacting`. A timing lane runs each timed ree process alone on one core and reports whether that core stayed quiet: `<launcher> lane --quiet --report <file> -- <command>` writes JSON with `reserved` (the core was kept clear of other work for the whole run), `quiet` (no burst of interrupts on the core and nothing else on its other hardware thread; it does not judge other threads on the core itself), `runInterruptPct` and `siblingBusyPct`. Name the launcher in `REE_PHYSICS_LANE`, or set it to `off`; `REE_PHYSICS_LANE_ARGS` adds options of the launcher's own. `perf` says in its first line whether it has one. The report also carries `coreGhz.run`, the clock the core held during the run. A core slows as the rest of the machine gets busier. Times and ratios are the measured ones. Beside them `reeAtClockMs` and the `perf` output give the time restated at one clock (5 GHz, or `REE_PHYSICS_CLOCK_GHZ`) when every run has a clock reading, and each sample keeps `host.clock` with the measured clock and the scale. Restating narrows the run-to-run spread of a CPU-bound scene and does nothing for a memory-bound one, so compare restated times only for scenes known to be CPU-bound. On a reserved core a run counts when the core was quiet, at any host load, and a run that was not quiet is timed again up to twice before the scoreboard shows **Reserved core not quiet**. Without a lane, if any measured run reaches 75% host CPU use, the scoreboard shows **High host load**. Missing host observations also withhold the ratio. JSON keeps the measured times and `observedRatio` for diagnosis. The published `ratio` is set only for comparable measurements.

Run `node tools/physics/run.mjs --ci` to check saved matches or `node --test tools/physics/test.mjs` to check the harness itself. A full run that writes the project scoreboard also updates `known.json`. It records new gaps and keeps every scenario that has scored exact or within spread in the protected list. A later divergence on a protected scenario fails CI. Use `--out <directory>` for a candidate scoreboard in a separate directory. Commit each new scenario with its two measured takes.

`cargo test --release --test physics` runs both checks with the release executable that Cargo built.
